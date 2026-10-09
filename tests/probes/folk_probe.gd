extends Node

var _fails: int = 0

# Runs the title, new-game and sound checks: the new game makes a Dreamer who starts, for this
# developmental phase, with every companion on the roster and three of them marching. A run
# begins with no save (its files are its own, UserData), which is how the title is first opened
# (the star falls for the authored Dreamer); one is then written for Continue and the title's
# constellation to stand on.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(4)
	var title: Title = get_tree().current_scene as Title
	_check_title_set(title)
	_check_title_dunes(title)
	await _check_title_rows(title)
	await _check_title_fall(title)
	if SaveManager.latest() == null:
		SaveManager.save(GameState.new_run(), SaveEntry.Kind.AUTO, "The Tower")
	title.open_menu()
	await _frames(2)
	_check_title_view(title)
	_check_title_chart(title)
	await _check_title_focus(title)
	await _check_title_flow(title)
	title._on_new()
	await _frames(2)
	await _check_new_game(title.new_game)
	title.new_game.begin.pressed.emit()
	await _frames(240)
	await _settle_scene()
	var world: Overworld = get_tree().current_scene as Overworld
	_expect(world != null, "starting reaches the world")
	var run: SaveData = GameState.save_data
	var line: PackedStringArray = []
	for one: Character in run.roster:
		line.append("%s/%s/%s" % [one.display_name, one.calling(),
				one.portrait.resource_path.get_file() if one.portrait != null else "-"])
	print("roster ", line)
	var marching: PackedStringArray = []
	for one: Character in run.party():
		marching.append(String(one.id))
	_expect(run.roster.size() == 25 and run.leader().display_name == "Roberto",
			"the Dreamer starts with every companion on the roster: %d" % run.roster.size())
	_expect(run.roster[0].vocation.display_name == "Wizard"
			and run.roster[0].archetype().display_name == "Knight",
			"the chosen class stuck, and an archetype of another class with it: %s"
			% run.roster[0].calling())
	_expect(marching.size() == 4 and marching.slice(1) == PackedStringArray(["aeron", "elinor",
			"idris"]), "marching beside three Humans, a wizard, a warrior and a rogue: %s"
			% [marching])
	_expect(run.difficulty == SaveData.Difficulty.DUSK, "the chosen difficulty stuck")
	var journey: String = run.journey
	var first: SaveEntry = SaveManager.latest(journey)
	_expect(not journey.is_empty() and first != null and first.kind == SaveEntry.Kind.AUTO,
			"the new journey was saved at once, so it is listed from the start")
	var back: SaveData = SaveManager.load_save(first.path) if first != null else run
	_expect(back.roster[0].display_name == "Roberto" and back.roster[0].portrait != null
			and back.roster[0].portrait.resource_path.contains("player_female"),
			"name and portrait round-trip")
	_expect(back.roster.size() == 25 and back.party().size() == 4 and back.inventory.holds(load(
			"res://items/library/life_potion.tres") as Article) == 2,
			"the roster and the party round-trip, and two potions are in the bag")
	SaveManager.delete_journey(journey)
	await _check_sound()
	print("FOLK done fails=%d" % _fails)
	get_tree().quit()
	pass

# That the new-game page asks little at a time and shows what the answers make: a name already
# suggested, two bodies, four classes, an archetype shown six at a time under a line saying any
# class can follow any archetype, and three difficulties, with the Dreamer they make beside them
# as the Party page shows a Character; that only a press chooses, the keys and the pointer
# walking the options with the pane describing them and changing nothing; that every
# archetype is offered whatever the class, a key away, a class chosen keeping the archetype; and
# that a long name and a long account both keep to their room. It leaves a Wizard Knight named
# Roberto on Dusk, in the second body, ready to begin.
func _check_new_game(page: NewGamePanel) -> void:
	var suggested: String = Character.template(NewGamePanel.SUGGESTED).display_name
	var classes: Array[Vocation] = GameState.vocations()
	_expect(page.visible and page.called.text == suggested and suggested == "Hero"
			and page.called.has_focus() and page.called.get_selected_text() == suggested
			and not page.begin.disabled,
			"new game opens on the name Hero, chosen whole so typing replaces it, and could "
			+ "begin at once: %s" % page.called.text)
	var own: bool = page.paths.get_child_count() == 6
	for pip: Node in page.paths.get_children():
		own = own and GameState.archetypes(classes[0]).any(func(path: Archetype) -> bool:
				return path.display_name == (pip as Button).text)
	var tabs: PackedStringArray = []
	var open_tab: String = ""
	for tab: Node in page.families.get_children():
		if tab is Button:
			tabs.append((tab as Button).text)
			if (tab as Button).theme_type_variation == &"PocketOn":
				open_tab = (tab as Button).text
	_expect(page.faces.get_child_count() == 2 and page.kinds.get_child_count() == 4
			and page.modes.get_child_count() == 3 and own and tabs.size() == 4
			and open_tab == classes[0].display_name
			and page.free_note.is_visible_in_tree()
			and page.free_note.text == "Any class can follow any archetype."
			and page.mode.text == SaveData.MODE_LINES[SaveData.Difficulty.TWILIGHT],
			"it asks little: two bodies, four classes, six archetypes at a time under a tab "
			+ "to each class they come from and a line saying any class can follow any of "
			+ "them, and three difficulties, Twilight first with what it costs: %s"
			% ", ".join(tabs))
	await _check_new_game_keys(page, suggested, classes)
	var shown: CharacterProfile = page.profile
	await _frames(2)
	_expect(shown.shown() != null and shown.signature.words == suggested
			and shown.figure.sitting == shown.shown() and shown.tags.get_child_count() == 3
			and shown.scores.get_child_count() == 4 and not shown.level.visible
			and not shown.record.visible
			and shown.chart.sign_key() == shown.shown().id
			and shown.chart.stars().size() >= SkyChart.STARS_FEWEST,
			"the Dreamer the answers make stands beside them as the Party page shows a "
			+ "Character: model, name, tags, every attribute over its pool, and the "
			+ "Dreamer's constellation: %s" % shown.chart.sign_key())
	var cast: PackedVector2Array = shown.chart.stars().duplicate()
	page.called.grab_focus()
	await _frames(1)
	_expect(page.told_name.text == GameState.dreamer().display_name
			and page.told_words.text.contains("Lone Light") and not page.told_hint.visible,
			"the name in focus, the pane under the figures writes out what the Dreamer is: %s"
			% page.told_name.text)
	page.called.text = ""
	page.called.text_changed.emit("")
	await _frames(2)
	_expect(page.begin.disabled and page.begin.focus_mode == Control.FOCUS_NONE,
			"no name, no start")
	page.called.text = "Roberto"
	page.called.text_changed.emit("Roberto")
	await _frames(2)
	_expect(shown.chart.stars() == cast and not cast.is_empty(),
			"and the Dreamer's constellation is the one sign whatever they are named: %d stars"
			% cast.size())
	var knight: Archetype = load("res://characters/archetypes/knight.tres") as Archetype
	page.show_family(knight.vocation)
	for pip: Node in page.paths.get_children():
		if (pip as Button).text == knight.display_name:
			(pip as Button).grab_focus()
	await _frames(2)
	var looked: bool = page.made().archetype() != knight and page.told_name.text == "Knight" \
			and page.told_words.text.contains("Charge") and page.told_hint.visible
	for pip: Node in page.paths.get_children():
		if (pip as Button).text == knight.display_name:
			(pip as Button).pressed.emit()
	await _frames(2)
	_expect(looked and page.made().vocation == classes[2] and page.made().archetype() == knight
			and not page.told_hint.visible and shown.signature.words == "Roberto",
			"an archetype of another class looked at is only described, the key that chooses "
			+ "it beside its name, and pressed it is taken with the class kept: %s"
			% page.made().calling())
	var class_on: Button = page.kinds.get_child(2) as Button
	var under: Control = class_on.get_node(class_on.focus_neighbor_bottom) as Control
	var over: Control = class_on.get_node(class_on.focus_neighbor_top) as Control
	_expect(under != null and page.picked(under) and under.get_parent() == page.paths
			and (under as Button).text == knight.display_name
			and over != null and page.picked(over) and over.get_parent() == page.faces,
			"up and down from a row land on what is already chosen in the next")
	var offered: Dictionary[String, bool] = {}
	var families: PackedStringArray = []
	for turn: int in range(classes.size()):
		page.turn_family(1)
		families.append(page.family_shown().display_name)
		for pip: Node in page.paths.get_children():
			offered[(pip as Button).text] = true
	_expect(offered.size() == GameState.archetypes(null).size() and offered.size() == 24
			and page.family_shown() == knight.vocation and page.made().archetype() == knight,
			"every archetype is offered whatever the class, a key away, and turning through "
			+ "them chooses none: %d over %s" % [offered.size(), ", ".join(families)])
	(page.modes.get_child(2) as Button).pressed.emit()
	await _frames(1)
	_expect(page.mode.text.contains("save is lost"), "Dusk explains what it costs")
	page.called.text = "Roberto of the Longest Name"
	page.called.text_changed.emit(page.called.text)
	(page.paths.get_child(2) as Button).grab_focus()
	await _frames(2)
	var name_top: float = shown.signature.get_global_rect().position.y
	var name_room: float = shown.content.size.x * shown.naming.anchor_right
	var told_foot: float = page.told_words.get_global_rect().position.y \
			+ page.told_words.get_content_height()
	_expect(shown.signature.points() < shown.signature.most
			and shown.signature.drawn_wide() <= name_room + 1.0 and told_foot <= name_top,
			"a long name is set smaller to keep to its room, and a long account ends before "
			+ "it: the name at %d points, %.0f wide in %.0f, the account down to %.0f over %.0f"
			% [shown.signature.points(), shown.signature.drawn_wide(), name_room, told_foot,
			name_top])
	page.called.text = "Roberto"
	page.called.text_changed.emit("Roberto")
	await _frames(1)
	_expect(not page.begin.disabled and page.begin.focus_mode == Control.FOCUS_ALL
			and page.made().gender == Character.Gender.FEMALE,
			"named, classed and bodied: ready to begin")
	pass

# That the keys work the new-game page as it says, as real presses: in the name field the key
# that turns the archetypes is a letter like any other; down from the name lands on the body
# chosen; right walks to the other and changes nothing, the accept key choosing it; down again
# lands on the class chosen; right walks to the third, the pane describing it with the key that
# chooses it, until the accept key chooses it and keeps the archetype; and the turning keys lay
# out another class's archetypes and bring the first back, choosing none. It leaves the second
# body, the third class and the first archetype chosen, the name as it was suggested.
func _check_new_game_keys(page: NewGamePanel, suggested: String,
		classes: Array[Vocation]) -> void:
	var letter: InputEventKey = _key_of(&"focus_right")
	if letter != null:
		Input.parse_input_event(letter)
		await _frames(2)
		_expect(page.called.text.length() == 1 and page.family_shown() == classes[0],
				"in the name field the key that turns the archetypes is a letter like any "
				+ "other, and replaces the name suggested: '%s'" % page.called.text)
		page.called.text = suggested
		page.called.text_changed.emit(suggested)
	_press(&"ui_down")
	await _frames(2)
	var on: Control = get_viewport().gui_get_focus_owner()
	var first_body: bool = on == page.faces.get_child(0) and page.picked(on)
	_press(&"ui_right")
	await _frames(2)
	on = get_viewport().gui_get_focus_owner()
	var walked: bool = on == page.faces.get_child(1) and not page.picked(on) \
			and page.made().gender == Character.Gender.MALE
	_press(&"ui_accept")
	await _frames(2)
	_expect(first_body and walked and page.made().gender == Character.Gender.FEMALE
			and page.picked(page.faces.get_child(1)) and not page.picked(page.faces.get_child(0))
			and page.profile.figure.sitting.gender == Character.Gender.FEMALE,
			"down from the name lands on the body chosen; right walks to the other and "
			+ "changes nothing, and the accept key chooses it, the model following")
	_press(&"ui_down")
	await _frames(2)
	on = get_viewport().gui_get_focus_owner()
	var on_class: bool = on == page.kinds.get_child(0) and page.picked(on)
	_press(&"ui_right")
	_press(&"ui_right")
	await _frames(2)
	on = get_viewport().gui_get_focus_owner()
	var told: bool = on == page.kinds.get_child(2) and page.made().vocation == classes[0] \
			and page.told_name.text == classes[2].display_name and page.told_hint.visible \
			and page.told_words.text.contains(classes[2].skills[0].display_name)
	var archetype: Archetype = page.made().archetype()
	_press(&"ui_accept")
	await _frames(2)
	_expect(on_class and told and page.made().vocation == classes[2]
			and page.made().archetype() == archetype and not page.told_hint.visible,
			"down again lands on the class chosen; walking to the third only describes it, "
			+ "the key that chooses it beside its name, and the accept key chooses it, the "
			+ "archetype kept: %s" % page.made().calling())
	_press(&"focus_right")
	await _frames(2)
	var turned: bool = page.family_shown() == classes[1] and page.made().archetype() == archetype
	_press(&"focus_left")
	await _frames(2)
	_expect(turned and page.family_shown() == classes[0] and page.made().archetype() == archetype,
			"the turning keys lay out another class's archetypes and bring the first back, "
			+ "choosing none")
	page.called.grab_focus()
	pass

# A press of the key an action is bound to on the keyboard, as a keyboard sends it, with the
# letter it types; null when the action has no key.
func _key_of(action: StringName) -> InputEventKey:
	for bound: InputEvent in InputMap.action_get_events(action):
		var key: InputEventKey = bound as InputEventKey
		if key == null:
			continue
		var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		var made: InputEventKey = InputEventKey.new()
		made.physical_keycode = code
		made.keycode = code
		made.unicode = OS.get_keycode_string(code).to_lower().unicode_at(0)
		made.pressed = true
		return made
	return null

# Presses and lets go of an action.
func _press(action: StringName) -> void:
	var push: InputEventAction = InputEventAction.new()
	push.action = action
	push.pressed = true
	Input.parse_input_event(push)
	var lift: InputEventAction = InputEventAction.new()
	lift.action = action
	Input.parse_input_event(lift)
	pass

# That nothing falls and no constellation is drawn over the title until a button is pressed,
# while the sky already holds a star of its own where each star of the constellation but the
# first will stand; that the press sends one star down to where the Dreamer's own star stands,
# in its colour, the constellation held back until it lands and then unravelling from it (the
# authored Dreamer's with no save to read one from), every star but that first turning in as
# the line reaches it and all of them standing still in the end; that the menu opened again
# shows the sign whole with nothing falling; and that a star sent while the interface is held
# still lands at once.
func _check_title_fall(title: Title) -> void:
	var chart: SkyChart = title.sky_sign
	var star: FallingStar = title.falling
	var newest: SaveEntry = SaveManager.latest()
	var dreamer: Character = SaveManager.load_save(newest.path).leader() if newest != null \
			else Character.template(NewGamePanel.SUGGESTED)
	_expect(chart.withheld() and not chart.stars().is_empty() and not star.falling(),
			"before a button is pressed, the constellation is cast and held back, and nothing "
			+ "is falling")
	var night: ShaderMaterial = title.stage.sky.environment.sky.sky_material as ShaderMaterial
	var named: PackedVector4Array = night.get_shader_parameter(&"named_stars")
	var count: int = night.get_shader_parameter(&"named_count")
	var astray: float = 0.0
	var lit: bool = count == chart.stars().size() - 1 and count <= TitleStage.NAMED_MOST
	for index: int in range(count):
		var way: Vector3 = Vector3(named[index].x, named[index].y, named[index].z)
		astray = maxf(astray, title.stage.camera.unproject_position(title.stage.camera
				.global_position + way * 100.0).distance_to(chart.global_position
				+ chart.star_at(index + 1)))
		lit = lit and named[index].w >= Title.STAR_LEAST and named[index].w <= 1.0
	_expect(lit and astray < 0.5, "and the sky itself holds a star where each star of it but "
			+ "the first will stand: %d of them, %.2f px astray at most" % [count, astray])
	title.open_menu()
	await _frames(2)
	var aim: Vector2 = chart.global_position + chart.lead_at()
	var off: float = (star.global_position + star._to).distance_to(aim)
	_expect(chart.visible and chart.withheld() and star.falling() and off < 1.0
			and chart.sign_key() == dreamer.sign_key() and star._tint == dreamer.star_tint(),
			"the press sends one star falling to where the Dreamer's own star stands, in its "
			+ "colour, the constellation held back meanwhile (%s): %.1f px off"
			% ["the Dreamer of the newest save" if newest != null else "no save, the authored "
			+ "Dreamer", off])
	await _frames(ceili(FallingStar.FALL_TIME * 60.0) + 2)
	var landed: bool = not star.falling() and not chart.withheld() and chart.drawn() < 1.0
	var first_stands: bool = chart._since[0] >= SkyChart.SPIN_TIME and not chart.settled()
	await _frames(ceili(Title.UNRAVEL_TIME * 30.0))
	var turning: int = 0
	for since: float in chart._since:
		turning += 1 if since >= 0.0 and since < SkyChart.SPIN_TIME else 0
	await _frames(ceili((Title.UNRAVEL_TIME * 0.5 + SkyChart.SPIN_TIME) * 60.0) + 6)
	_expect(landed and is_equal_approx(chart.drawn(), 1.0), "landed, it is the "
			+ "constellation's first star, and the rest unravels from it: drawn %.2f"
			% chart.drawn())
	_expect(first_stands and turning > 0 and chart.settled() and not chart.is_processing(),
			"the first star stands as it landed, the others turn in as the line reaches them "
			+ "(%d turning halfway) and all stand still in the end" % turning)
	title.open_menu()
	await _frames(2)
	_expect(not star.falling() and not chart.withheld() and is_equal_approx(chart.drawn(), 1.0),
			"the menu opened again shows the constellation whole, and nothing falls a second time")
	var was_still: bool = Widgets.still
	var seen: Array[bool] = [false]
	var held: FallingStar = FallingStar.new()
	add_child(held)
	held.landed.connect(func() -> void: seen[0] = true)
	Widgets.still = true
	held.fall_to(Vector2(96.0, 96.0), Color.WHITE)
	Widgets.still = was_still
	_expect(seen[0] and not held.falling(),
			"while the interface is held still the star does not fall, and has landed at once")
	held.free()
	var page: SkyChart = SkyChart.new()
	add_child(page)
	page.show_sign(dreamer.sign_key(), dreamer.star_tint(), dreamer.star_shines())
	await _frames(3)
	var arriving: bool = not page.settled() and page._since[0] >= 0.0 \
			and page._since[0] < SkyChart.SPIN_TIME
	await _frames(ceili((SkyChart.DRAW_TIME + SkyChart.SPIN_TIME) * 60.0) + 6)
	var stood: bool = page.settled() and not page.is_processing()
	Widgets.still = true
	page.show_sign(&"probe_sign")
	var at_once: bool = page.settled()
	Widgets.still = was_still
	_expect(arriving and stood and at_once, "a sign shown on a page turns its first star in "
			+ "too, every star standing still half a second after the line has reached it, "
			+ "and at once while the interface is held still")
	page.free()
	pass

# That once the menu is up the constellation of the Dreamer Continue would load stands in the
# sky over the title, clear of its words and of the moons, cast and coloured just as their Party
# page shows it (the same key, the same stars, the same colour of star), and turned so that the
# Dreamer's own star is the one furthest left, on the title and on that page alike.
func _check_title_sign(title: Title, moon: Vector2) -> void:
	var newest: SaveEntry = SaveManager.latest()
	var chart: SkyChart = title.sky_sign
	var dreamer: Character = SaveManager.load_save(newest.path).leader() if newest != null \
			else Character.template(NewGamePanel.SUGGESTED)
	var page: CharacterProfile = (load("res://interface/widgets/character_profile.tscn")
			as PackedScene).instantiate() as CharacterProfile
	add_child(page)
	page.show_character(dreamer)
	var same: bool = page.chart.sign_key() == chart.sign_key() \
			and page.chart.stars() == chart.stars() and page.chart.lead_tint() == chart.lead_tint()
	page.free()
	var middle: Vector2 = chart.size * chart.anchor
	var words: float = title.upper.get_global_rect().end.y - title.upper.size.y * 0.5
	var clear: bool = not chart.stars().is_empty()
	for star: Vector2 in chart.stars():
		var spot: Vector2 = chart.global_position + middle + star
		clear = clear and spot.y < words and spot.y > 0.0 and spot.distance_to(moon) > 160.0
	_expect(chart.visible and chart.sign_key() == dreamer.sign_key()
			and not chart.orbit and not chart.moons and same and clear,
			"the constellation of %s, whom Continue would bring back, stands in the sky over the "
			% dreamer.display_name + "title, clear of its words and its moons, cast and coloured "
			+ "as their Party page shows it: %d stars" % chart.stars().size())
	var drawn: Rect2 = chart.sign_extent()
	var aside: float = chart.global_position.x + middle.x + drawn.get_center().x \
			- chart.get_viewport_rect().size.x * 0.5
	_expect(absf(aside) < 1.0 and drawn.size.x > 0.0, "and what is drawn of it is centred "
			+ "across the screen, whichever way its stars fell: %.1f px aside, %d wide"
			% [aside, roundi(drawn.size.x)])
	var leads: bool = dreamer.sign_leads_left() and not chart.stars().is_empty()
	for star: Vector2 in chart.stars():
		leads = leads and star.x >= chart.stars()[0].x
	_expect(leads and chart.stars()[0].x < 0.0, "and it is turned so that the Dreamer's own "
			+ "star is the one furthest left, away from the moons: %d px left of the chart's "
			% roundi(-chart.stars()[0].x) + "middle")
	pass

# That every sound, music and ambience key the game asks for actually loads.
func _check_sound() -> void:
	var missing: PackedStringArray = []
	for key: StringName in AudioManager.PLACEHOLDER_STINGS:
		if AudioManager.stings.get(key, null) == null:
			missing.append(String(key))
	_expect(missing.is_empty(), "every sting has a placeholder sound: missing %s" % missing)
	var missing_music: PackedStringArray = []
	for key: StringName in AudioManager.PLACEHOLDER_TRACKS:
		if AudioManager.tracks.get(key, null) == null:
			missing_music.append(String(key))
	_expect(missing_music.is_empty(),
			"the title, the sands and a battle each have their own track: missing %s" %
			missing_music)
	var tune: AudioStream = AudioManager.tracks.get(&"battle", null)
	_expect(tune != null and tune.get_length() > 30.0,
			"and they are real pieces, not a looping note: %.0f s" %
			(tune.get_length() if tune != null else 0.0))
	var missing_beds: PackedStringArray = []
	for key: StringName in AudioManager.PLACEHOLDER_BEDS:
		if AudioManager.beds.get(key, null) == null:
			missing_beds.append(String(key))
	_expect(missing_beds.is_empty(), "every place has an ambience bed: missing %s" % missing_beds)
	var quiet: AudioStreamWAV = AudioManager.beds.get(&"sands", null) as AudioStreamWAV
	_expect(quiet != null and quiet.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and quiet.loop_end > 0, "and a bed loops end to end")
	for kind: StringName in AudioManager.GROUNDS:
		var treads: int = 0
		for index: int in range(AudioManager.TREADS):
			if AudioManager.get_footstep(kind, index) != null:
				treads += 1
		_expect(treads == AudioManager.TREADS, "%s ground has %d footfalls" % [kind, treads])
	AudioManager.play_sound(&"hit")
	AudioManager.play_music(&"title")
	await _frames(4)
	_expect(AudioManager._music.playing, "which plays when asked")
	AudioManager.play_music(&"battle")
	await _frames(6)
	_expect(AudioManager._music.playing and AudioManager._spare.playing,
			"a change of place crossfades rather than cuts")
	await _frames(140)
	_expect(AudioManager._music.playing and not AudioManager._spare.playing,
			"and the track it left behind is gone when the fade ends")
	AudioManager.play_ambience(&"sands")
	await _frames(6)
	_expect(AudioManager._bed.playing, "the sands keep a bed under the music")
	AudioManager.play_ambience(&"")
	await _frames(200)
	_expect(not AudioManager._bed.playing, "which fades away where there is none")
	AudioManager.fade_music(0.1)
	await _frames(20)
	_expect(not AudioManager._music.playing, "the music can be faded out for a beat of its own")
	AudioManager.stop_music()
	pass

# Waits for a scene change under way to finish, however long its files take to load, for at most
# half a minute of wall time: headless frames are too cheap to count a load by.
func _settle_scene() -> void:
	var until: int = Time.get_ticks_msec() + 30000
	while SceneManager.busy() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	pass

# That the title stands before a set of its own and nothing else (the sky, the moons' light, the
# key light, the sand and the eye; no Character, no Tower), the dunes near the eye and the sand
# flat from where they end out to the horizon, whose line falls at its share of the screen; the
# moons' light kept to the sky and the key light to the scene, neither casting a shadow; and the
# drawing held at its finest whatever the player chose, which itself stays as they chose it.
func _check_title_set(title: Title) -> void:
	var stage: TitleStage = title.stage
	var kept: PackedStringArray = []
	for part: Node in stage.get_children():
		kept.append(part.name)
	kept.sort()
	_expect(kept == PackedStringArray(["Camera", "Ground", "Key", "Moon", "Orbit", "Sky"]),
			"the title stands before a set of its own, nothing standing in it and nothing drawn "
			+ "on its sand, the chart's circles round its moons: %s" % [kept])
	var flat: bool = true
	for reach: float in [TitleStage.DUNES_GONE, 2000.0, TitleStage.FAR_REACH * 0.5]:
		for turn: float in [-0.9, 0.0, 0.9]:
			flat = flat and is_zero_approx(stage.ground_at(sin(turn) * reach, -cos(turn) * reach))
	var risen: float = 0.0
	for step: int in range(64):
		risen = maxf(risen, stage.ground_at(float(step) * 3.0 - 96.0, -60.0 - float(step) * 2.0))
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var line_y: float = stage.horizon_y()
	_expect(flat and risen > TitleStage.DUNE_HIGH * 0.3 and risen <= TitleStage.DUNE_HIGH
			and absf(line_y / screen.y - stage.horizon_share) < 0.005,
			"dunes near the eye (up to %.1f m), the sand flat from where they end out to a " % risen
			+ "horizon at %.3f of the screen" % (line_y / screen.y))
	_expect(stage.moon.sky_mode == DirectionalLight3D.SKY_MODE_SKY_ONLY
			and stage.key.sky_mode == DirectionalLight3D.SKY_MODE_LIGHT_ONLY
			and not stage.key.shadow_enabled and not stage.moon.shadow_enabled,
			"the moons' light kept to the sky, the key light to the scene, and no shadow cast")
	var theirs: int = Settings.option(&"resolution")
	var held: bool = Graphics.LINES[Settings._option_now(&"resolution")] == 0
	for key: StringName in Settings.FINEST:
		held = held and Settings._option_now(key) == Graphics.offered(key).size() - 1
	Settings.fit_render_scale()
	_expect(held and is_equal_approx(get_viewport().scaling_3d_scale, 1.0)
			and Settings.option(&"resolution") == theirs,
			"the title drawn at the screen's own lines, smoothed and filtered the finest, "
			+ "whatever the player chose (theirs left at choice %d of Render Resolution)" % theirs)
	pass

# That the dunes do not stop where the ground goes flat: counted the same as far as they keep
# one width and wider and wider from there, never folding back, each still seen over its share
# of the eye's height however far it lies; raised near the eye and painted beyond, the painted
# ones beginning where the raised have nearly sunk, whole where they are gone and none at the
# horizon; and the ground handing the sand's shader every point's place among them, with the
# sky's own light and the exposure it needs to tell white from shade.
func _check_title_dunes(title: Title) -> void:
	var stage: TitleStage = title.stage
	var near: float = stage._dunes_to(TitleStage.DUNES_WIDEN) \
			- stage._dunes_to(TitleStage.DUNES_WIDEN - TitleStage.DUNE_APART)
	var joined: float = stage._dunes_to(TitleStage.DUNES_WIDEN + 0.01) \
			- stage._dunes_to(TitleStage.DUNES_WIDEN - 0.01)
	var climbing: bool = true
	var narrowest: float = INF
	var last: float = stage._dunes_to(TitleStage.DUNES_WIDEN)
	var reach: float = TitleStage.DUNES_WIDEN
	while reach < 20000.0:
		var next: float = reach * 1.05
		var count: float = stage._dunes_to(next)
		climbing = climbing and count > last
		var across: float = (next - reach) / maxf(count - last, 0.000001)
		narrowest = minf(narrowest, across * stage.eye_high / (next * next))
		last = count
		reach = next
	_expect(is_equal_approx(near, 1.0) and absf(joined - 0.02 / TitleStage.DUNE_APART) < 0.0001
			and climbing and narrowest > TitleStage.FAR_BAND * 0.9,
			"the dunes are counted evenly near the eye and wider and wider from %d m on, never "
			% roundi(TitleStage.DUNES_WIDEN) + "folding back, each seen over at least %.4f of "
			% narrowest + "the eye's height (%.3f asked)" % TitleStage.FAR_BAND)
	var raised: float = stage._painted(0.0, -TitleStage.PAINTED_FROM + 8.0, 0.0)
	var sunk: float = stage._painted(0.0, -TitleStage.DUNES_GONE - 8.0, 0.0)
	var far: float = stage._painted(0.0, -stage.eye_high / TitleStage.FAR_GONE - 64.0, 0.0)
	_expect(is_zero_approx(raised) and sunk > 0.4 and is_zero_approx(far),
			"painted where they are too far to raise: none where they stand, %.2f of one where "
			% sunk + "they have sunk, none at the horizon")
	var laid: Array = stage.ground.mesh.surface_get_arrays(0)
	var places: PackedVector2Array = laid[Mesh.ARRAY_TEX_UV]
	var paint: ShaderMaterial = stage.ground.material_override as ShaderMaterial
	var glow: Color = stage.sky.environment.ambient_light_color.srgb_to_linear() \
			* stage.sky.environment.ambient_light_energy
	var told: Vector3 = paint.get_shader_parameter(&"ambient")
	_expect(places.size() == TitleStage.ROWS * TitleStage.COLUMNS and paint != null
			and told.is_equal_approx(Vector3(glow.r, glow.g, glow.b))
			and is_equal_approx(float(paint.get_shader_parameter(&"exposure")),
			stage.sky.environment.tonemap_exposure)
			and is_equal_approx(float(paint.get_shader_parameter(&"brink")),
			1.0 - TitleStage.SLIP_SHARE),
			"the ground hands the sand's shader every point's place among the dunes, with the "
			+ "sky's own light and the exposure of the set: %d points" % places.size())
	pass

# That the sand's far edge, which is the horizon, falls exactly between two rows of the window's
# pixels whatever the window's size, at the row nearest its share of the height, and that the
# flair is given that very row: an edge inside a row shows as a hairline through the meld.
func _check_title_rows(title: Title) -> void:
	var said: PackedStringArray = []
	var whole: bool = true
	for size: Vector2i in [Vector2i(1600, 900), Vector2i(2550, 1438), Vector2i(1366, 768),
			Vector2i(1920, 1080)]:
		get_window().size = size
		await _frames(3)
		var rows: float = float(get_window().size.y)
		var screen: Vector2 = get_viewport().get_visible_rect().size
		var edge: float = title.stage.horizon_y() / screen.y * rows
		var given: float = float((title.flair.material as ShaderMaterial).get_shader_parameter(
				&"horizon")) * rows
		whole = whole and absf(edge - roundf(edge)) < 0.02 and absf(given - roundf(edge)) < 0.02 \
				and absf(roundf(edge) - title.stage.horizon_share * rows) <= 0.5
		said.append("%d of %d" % [roundi(edge), roundi(rows)])
	_expect(whole, "the horizon falls between two rows of pixels at every window size, and the "
			+ "flair is given that row: %s" % ", ".join(said))
	pass

# That the title is laid out as Roberto asked: "BLACK SKIES" over the horizon and "WHITE SANDS"
# under it, both in capitals, each as far from the line as the other and both one width;
# the moons in the upper right; the constellation over the words; the menu one centred choice
# under the other, down the middle; and the horizon melding at its ends, the flair set to its
# line.
func _check_title_view(title: Title) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var line_y: float = title._horizon_y()
	var size: int = title.upper.get_theme_font_size(&"font_size")
	var rise: float = Title.FACE.get_ascent(size)
	var cap: float = title._glyph_height(size, Title.CAP_GLYPH)
	var over: float = line_y - title.upper.get_global_rect().position.y - rise
	var under: float = title.lower.get_global_rect().position.y + rise - cap - line_y
	var wides: Array[float] = []
	for word: Label in [title.upper, title.lower]:
		wides.append(word.get_theme_font(&"font").get_string_size(word.text.to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x)
	_expect(title.upper.uppercase and title.lower.uppercase and under > 0.0
			and absf(over - under) < 1.0 and absf(wides[0] - wides[1]) <= 12.0,
			"BLACK SKIES and WHITE SANDS in capitals, %.1f px over the horizon and %.1f px "
			% [over, under] + "under it, and one width: %d and %d px"
			% [roundi(wides[0]), roundi(wides[1])])
	var moon: Vector2 = title.stage.moons_middle()
	_expect(moon.x > screen.x * 0.6 and moon.y < screen.y * 0.3,
			"the moons in the upper right: %s" % (moon / screen))
	_check_title_sign(title, moon)
	var choices: Array[Button] = title._choices()
	var stacked: bool = choices.size() >= 3
	for index: int in range(choices.size()):
		var pip: Button = choices[index]
		stacked = stacked and pip.theme_type_variation == &"ChoiceCentred" \
				and absf(pip.get_global_rect().get_center().x - screen.x * 0.5) < 1.0
		if index > 0:
			stacked = stacked and pip.global_position.y > choices[index - 1].global_position.y
	_expect(stacked, "the menu one centred choice under the other, down the middle")
	var paint: ShaderMaterial = title.flair.material as ShaderMaterial
	_expect(title.flair.visible and absf(float(paint.get_shader_parameter(&"horizon"))
			- line_y / screen.y) < 0.001 and float(paint.get_shader_parameter(&"reach")) > 0.0,
			"the horizon melding at its ends, the flair set to the very row the sand is drawn to")
	pass

# That the night's chart stands in the set and not over the picture: a plate facing the eye from
# far off the way the moons lie, level with them, its first circle through the four tips of the
# two as the sky itself draws them (each tip on its moon's rim and on the rim of what is bitten
# out of it) and its second wider and whole on the screen; in the sky's own ink, weakened for a
# picture mixed in linear light, its lines as thick as the interface draws its own.
func _check_title_chart(title: Title) -> void:
	var stage: TitleStage = title.stage
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var night: ShaderMaterial = stage.sky.environment.sky.sky_material as ShaderMaterial
	var size: float = float(night.get_shader_parameter(&"moon_size"))
	var apart: float = float(night.get_shader_parameter(&"moon_apart"))
	var shade: float = float(night.get_shader_parameter(&"crescent"))
	var hollow: float = float(night.get_shader_parameter(&"hollow"))
	var toward: Vector3 = stage.moon.global_basis.z
	var across: Vector3 = toward.cross(Vector3.UP).normalized()
	var upward: Vector3 = across.cross(toward)
	var over: ShaderMaterial = stage.orbit.material_override as ShaderMaterial
	var half: float = stage.orbit.global_basis.x.length() * 0.5 / TitleStage.ORBIT_FAR
	var first: float = float(over.get_shader_parameter(&"inner")) * half
	var second: float = float(over.get_shader_parameter(&"outer")) * half
	var tip: Vector2 = Widgets.crescent_tip()
	var worst: float = 0.0
	for way: float in [-1.0, 1.0]:
		var moon: Vector3 = (toward + across * apart * 0.5 * way).normalized()
		var bitten: Vector3 = (moon + across * shade * size * way).normalized()
		for rise: float in [-1.0, 1.0]:
			var at: Vector2 = Vector2(way * (apart * 0.5 + tip.x * size), rise * tip.y * size)
			var seen: Vector3 = (toward + across * at.x + upward * at.y).normalized()
			worst = maxf(worst, absf(seen.angle_to(moon) - size) / size)
			worst = maxf(worst, absf(seen.angle_to(bitten) - size * hollow) / size)
			worst = maxf(worst, absf(at.length() - first) / size)
	var facing: bool = stage.orbit.global_basis.z.normalized().is_equal_approx(-toward) \
			and absf(stage.orbit.global_basis.x.y) < 0.001 and stage.orbit.global_position \
			.is_equal_approx(stage.camera.global_position + toward * TitleStage.ORBIT_FAR)
	var crown: float = stage.camera.unproject_position(stage.camera.global_position
			+ (toward + upward * second) * TitleStage.ORBIT_FAR).y
	_expect(facing and worst < 0.02 and is_equal_approx(second / first, TitleStage.ORBIT_OUTER)
			and crown > 0.0, "the chart's circles stand in the set round the moons, facing the "
			+ "eye: the first through the four tips as the sky draws them (%.3f of a moon off "
			% worst + "at worst), the second %.2f as wide, its top %d px inside the screen"
			% [second / first, roundi(crown)])
	var pale: Color = title.sky_sign.get_theme_color(&"line", &"SkyChart")
	var faint: float = float(over.get_shader_parameter(&"strength"))
	var thick: float = SkyChart.LINE * float(get_window().size.y) / screen.y
	var inked: Color = over.get_shader_parameter(&"ink")
	var dark: Color = Color(Palette.INK, pale.a)
	_expect(inked.is_equal_approx(Color(pale, 1.0)) and faint > 0.0 and faint < pale.a
			and TitleStage.linear_share(dark, Color.WHITE) > dark.a
			and is_equal_approx(float(over.get_shader_parameter(&"thick")), thick),
			"in the sky's ink, as strong as the interface would show it there: %.3f of it for "
			% faint + "the theme's %.2f (a dark ink on white would take %.3f)"
			% [pale.a, TitleStage.linear_share(dark, Color.WHITE)])
	pass

# That the title's menu keeps the keeper of its focus when it is built anew (a plain clearing
# freed it with the buttons), and that a focus lost over the menu is given back to the choice
# that had it.
func _check_title_focus(title: Title) -> void:
	var keepers: int = 0
	for child: Node in title.menu.get_children():
		keepers += 1 if child is FocusKeeper else 0
	var choices: Array[Button] = title._choices()
	choices[1].grab_focus()
	await _frames(2)
	title.get_viewport().gui_release_focus()
	var lost: bool = title.get_viewport().gui_get_focus_owner() == null
	await _frames(3)
	_expect(keepers == 1 and lost and choices[1].has_focus(),
			"the menu built anew keeps the keeper of its focus, which gives a lost focus back "
			+ "to the choice that had it: %s" % choices[1].text)
	choices[0].grab_focus()
	await _frames(2)
	var lit: int = 0
	var behind: bool = true
	for pip: Button in choices:
		var glow: WordGlow = pip.get_node_or_null(^"Glow") as WordGlow
		behind = behind and glow != null and glow.z_index < 0 \
				and glow.size.is_equal_approx(pip.size) and glow.glowing() != pip.has_focus() \
				and glow.words_box().get_center().is_equal_approx(pip.size * 0.5)
		lit += 1 if glow != null and glow.glowing() else 0
	var ink: Color = choices[1].get_node(^"Glow").get_theme_color(&"glow", &"WordGlow")
	_expect(behind and lit == choices.size() - 1 and ink.a > 0.5 and ink.r > 0.99,
			"every choice at rest has a soft light about the middle of its words, a layer under "
			+ "every plate, in the sand's own light, and the one in focus has none: %d of %d"
			% [lit, choices.size()])
	pass

# That the smoke at the horizon's ends runs on the title's own clock: carried along while the
# title stands, held as it is while the interface is held still, and handed on to the shader.
func _check_title_flow(title: Title) -> void:
	var paint: ShaderMaterial = title.flair.material as ShaderMaterial
	var was_still: bool = Widgets.still
	Widgets.still = false
	var before: float = title._flair_clock
	await _frames(6)
	var flowed: bool = title._flair_clock > before
	Widgets.still = true
	await _frames(2)
	var held: float = title._flair_clock
	await _frames(6)
	var stood: bool = is_equal_approx(title._flair_clock, held)
	Widgets.still = was_still
	_expect(flowed and stood
			and is_equal_approx(float(paint.get_shader_parameter(&"phase")), title._flair_clock),
			"the horizon's smoke flows on the title's own clock, and holds as it is while the "
			+ "interface is held still")
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
