extends Node

var _fails: int = 0

# Runs the title, new-game and sound checks: the new game makes a Dreamer who starts, for this
# developmental phase, with every companion on the roster and three of them marching.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(4)
	var title: Title = get_tree().current_scene as Title
	_check_title_land(title)
	title.open_menu()
	await _frames(2)
	_check_title_view(title)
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
# suggested, two bodies, four classes, the six archetypes of the class chosen and three
# difficulties, with the Dreamer they make beside them as the Party page shows a Character; that
# whatever holds the focus is the answer, the keys walking from question to question without
# changing one; that every archetype is still offered whatever the class, a key away; and that a
# long name and a long account both keep to their room. It leaves a Wizard Knight named Roberto
# on Dusk, in the second body, ready to begin.
func _check_new_game(page: NewGamePanel) -> void:
	var suggested: String = Character.template(NewGamePanel.SUGGESTED).display_name
	var classes: Array[Vocation] = GameState.vocations()
	_expect(page.visible and page.called.text == suggested and not suggested.is_empty()
			and page.called.has_focus() and page.called.get_selected_text() == suggested
			and not page.begin.disabled,
			"new game opens on a name already suggested, chosen whole so typing replaces it, "
			+ "and could begin at once: %s" % page.called.text)
	var own: bool = page.paths.get_child_count() == 6
	for pip: Node in page.paths.get_children():
		own = own and GameState.archetypes(classes[0]).any(func(path: Archetype) -> bool:
				return path.display_name == (pip as Button).text)
	_expect(page.faces.get_child_count() == 2 and page.kinds.get_child_count() == 4
			and page.modes.get_child_count() == 3 and own
			and page.mode.text == SaveData.MODE_LINES[SaveData.Difficulty.TWILIGHT],
			"it asks little: two bodies, four classes, the six archetypes of the class chosen "
			+ "and not all 24, and three difficulties, Twilight first with what it costs")
	await _check_new_game_keys(page, suggested, classes)
	var shown: CharacterProfile = page.profile
	await get_tree().create_timer(shown.sign_delay + 0.25).timeout
	_expect(shown.shown() != null and shown.signature.words == suggested
			and shown.figure.sitting == shown.shown() and shown.tags.get_child_count() == 3
			and shown.scores.get_child_count() == 4 and not shown.level.visible
			and not shown.record.visible
			and shown.chart.sign_key() == Character.dreamer_sign(suggested)
			and shown.chart.stars().size() >= SkyChart.STARS_FEWEST,
			"the Dreamer the answers make stands beside them as the Party page shows a "
			+ "Character: model, name, tags, every attribute over its pool, and a "
			+ "constellation of the name's own: %s" % shown.chart.sign_key())
	_expect(page.told_name.text == GameState.dreamer().display_name
			and page.told_words.text.contains("Lone Light"),
			"under the figures the pane writes out what the Dreamer is: %s"
			% page.told_name.text)
	page.called.text = ""
	page.called.text_changed.emit("")
	await get_tree().create_timer(shown.sign_delay + 0.25).timeout
	_expect(page.begin.disabled and page.begin.focus_mode == Control.FOCUS_NONE
			and shown.chart.stars().is_empty(),
			"no name, no start, and no constellation in the sky")
	page.called.text = "Roberto"
	page.called.text_changed.emit("Roberto")
	(page.kinds.get_child(2) as Button).grab_focus()
	await _frames(2)
	var wizard: Character = page.made()
	var wizards: bool = page.paths.get_child_count() == 6
	for pip: Node in page.paths.get_children():
		wizards = wizards and GameState.archetypes(classes[2]).any(func(path: Archetype) -> bool:
				return path.display_name == (pip as Button).text)
	_expect(wizard.vocation == classes[2] and wizards
			and wizard.archetype() == GameState.archetypes(classes[2])[0]
			and shown.signature.words == "Roberto" and page.told_name.text == "Wizard"
			and page.told_words.text.contains(classes[2].skills[0].display_name),
			"whatever holds the focus is the answer: the third class taken by walking onto "
			+ "it, its own archetypes laid out and the first of them taken, and what the "
			+ "class gives written out: %s" % wizard.calling())
	var class_on: Button = page.kinds.get_child(2) as Button
	var under: Button = class_on.get_node(class_on.focus_neighbor_bottom) as Button
	var over: Button = class_on.get_node(class_on.focus_neighbor_top) as Button
	_expect(under != null and under.button_pressed and under.get_parent() == page.paths
			and over != null and over.button_pressed and over.get_parent() == page.faces,
			"up and down from a row land on what is already chosen in the next, so walking "
			+ "the page changes nothing")
	var offered: Dictionary[String, bool] = {}
	var families: PackedStringArray = []
	for turn: int in range(classes.size()):
		page.turn_family(1)
		families.append(page.family_shown().display_name)
		for pip: Node in page.paths.get_children():
			offered[(pip as Button).text] = true
	_expect(offered.size() == GameState.archetypes(null).size() and offered.size() == 24
			and page.family_shown() == classes[2],
			"every archetype is still offered whatever the class, a key away: %d over %s"
			% [offered.size(), ", ".join(families)])
	var knight: Archetype = load("res://characters/archetypes/knight.tres") as Archetype
	while page.family_shown() != knight.vocation:
		page.turn_family(1)
	for pip: Node in page.paths.get_children():
		if (pip as Button).text == knight.display_name:
			(pip as Button).grab_focus()
	await _frames(2)
	_expect(page.made().vocation == classes[2] and page.made().archetype() == knight
			and page.path_head.text == "Archetype of the Warrior"
			and page.told_name.text == "Knight" and page.told_words.text.contains("Charge"),
			"an archetype of another class taken with the class kept, the heading saying "
			+ "whose it is: %s under '%s'" % [page.made().calling(), page.path_head.text])
	(page.faces.get_child(1) as Button).grab_focus()
	await _frames(1)
	_expect(page.made().gender == Character.Gender.FEMALE
			and page.made().portrait.resource_path.contains("player_female")
			and shown.figure.sitting.gender == Character.Gender.FEMALE,
			"the other body taken, and the model on the right is of it")
	page.pick_mode(SaveData.Difficulty.DUSK)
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
	_expect(not page.begin.disabled and page.begin.focus_mode == Control.FOCUS_ALL,
			"named, classed and bodied: ready to begin")
	pass

# That the keys work the new-game page as it says: in the name field the key that turns the
# archetypes is a letter like any other; down from the name lands on the body chosen, and right
# takes the other; down again lands on the class chosen; and from there the turning keys lay
# out another class's archetypes and bring the first back. It leaves the page as it opened.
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
	var first_body: bool = on == page.faces.get_child(0)
	_press(&"ui_right")
	await _frames(2)
	on = get_viewport().gui_get_focus_owner()
	_expect(first_body and on == page.faces.get_child(1)
			and page.made().gender == Character.Gender.FEMALE,
			"down from the name lands on the body chosen, and right takes the other")
	_press(&"ui_left")
	await _frames(2)
	_press(&"ui_down")
	await _frames(2)
	on = get_viewport().gui_get_focus_owner()
	var on_class: bool = on == page.kinds.get_child(0)
	_press(&"focus_right")
	await _frames(2)
	var turned: bool = page.family_shown() == classes[1] and page.made().vocation == classes[0]
	_press(&"focus_left")
	await _frames(2)
	_expect(on_class and turned and page.family_shown() == classes[0]
			and page.made().gender == Character.Gender.MALE,
			"down again lands on the class chosen, and the turning keys lay out another "
			+ "class's archetypes and bring the first back, the class kept")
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

# That once the menu is up the constellation of the Dreamer Continue would load stands in the
# sky over the title, clear of its words and of the moons, in the very shape their Party page
# casts for them; and that with no save there is none.
func _check_title_sign(title: Title, moon: Vector2) -> void:
	var newest: SaveEntry = SaveManager.latest()
	var chart: SkyChart = title.sky_sign
	if newest == null:
		_expect(not chart.visible, "with no save, no constellation over the title")
		return
	var page: Node = (load("res://interface/pause/tabs/sheet.tscn") as PackedScene).instantiate()
	var party_chart: SkyChart = page.find_child("Chart", true, false) as SkyChart
	party_chart.show_sign(Character.dreamer_sign(newest.leader))
	var same: bool = party_chart.stars() == chart.stars()
	page.free()
	var middle: Vector2 = chart.size * chart.anchor
	var words: float = title.upper.get_global_rect().end.y - title.upper.size.y * 0.5
	var clear: bool = not chart.stars().is_empty()
	for star: Vector2 in chart.stars():
		var spot: Vector2 = chart.global_position + middle + star
		clear = clear and spot.y < words and spot.y > 0.0 and spot.distance_to(moon) > 160.0
	_expect(chart.visible and chart.sign_key() == Character.dreamer_sign(newest.leader)
			and not chart.orbit and not chart.moons and same and clear,
			"the constellation of %s, whom Continue would bring back, stands in the sky over the "
			% newest.leader + "title, clear of its words and its moons, as their Party page "
			+ "casts it: %d stars" % chart.stars().size())
	var drawn: Rect2 = chart.sign_extent()
	var aside: float = chart.global_position.x + middle.x + drawn.get_center().x \
			- chart.get_viewport_rect().size.x * 0.5
	_expect(absf(aside) < 1.0 and drawn.size.x > 0.0, "and what is drawn of it is centred "
			+ "across the screen, whichever way its stars fell: %.1f px aside, %d wide"
			% [aside, roundi(drawn.size.x)])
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

# That the title's land and water are the world's own: the same heightmap, ground map and place
# for the terrain, the same rock layout, and every pool and river where the world has it, so the
# view from the overlook is never of a world that has since changed.
func _check_title_land(title: Title) -> void:
	var world: Node = (load("res://world/overworld.tscn") as PackedScene).instantiate()
	var theirs: Terrain = world.get_node(^"Terrain") as Terrain
	var ours: Terrain = title.get_node(^"Terrain") as Terrain
	var same: bool = theirs.heightmap == ours.heightmap and theirs.ground_map == ours.ground_map \
			and is_equal_approx(theirs.pixel_size, ours.pixel_size) \
			and theirs.transform.is_equal_approx(ours.transform)
	same = same and (world.get_node(^"Outcrops") as Outcrops).layout \
			== (title.get_node(^"Outcrops") as Outcrops).layout
	var waters: PackedStringArray = []
	for water: Node in world.get_node(^"Inland").get_children():
		var copy: Node = title.get_node(^"Inland").get_node_or_null(NodePath(water.name))
		var node: Node3D = water as Node3D
		var held: bool = copy != null and node.transform.is_equal_approx((copy as Node3D).transform)
		for field: StringName in [&"level", &"size", &"course"]:
			if field in water:
				held = held and copy.get(field) == water.get(field)
		if not held:
			waters.append(water.name)
	world.free()
	_expect(same and waters.is_empty() and title.get_node(^"Inland").get_child_count() > 0,
			"the title stands on the world's own land and water: %s" % ", ".join(waters))
	pass

# That the title is laid out as Roberto asked: the horizon at its share of the screen with
# "Black Skies" above it and "White Sands" below, the moon in the upper right, the party of the
# run last played small in the bottom left, and the menu one choice under the other.
func _check_title_view(title: Title) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var line_y: float = title._horizon_y()
	_expect(absf(line_y / screen.y - title.horizon_share) < 0.02
			and title.upper.get_global_rect().get_center().y < line_y
			and title.lower.get_global_rect().get_center().y > line_y,
			"the horizon at %.2f of the screen, Black Skies over it and White Sands under it"
			% (line_y / screen.y))
	var moon: Vector2 = title.camera.unproject_position(title.camera.global_position
			+ title.moon.global_basis.z * 1000.0)
	_expect(moon.x > screen.x * 0.6 and moon.y < screen.y * 0.3,
			"the moon in the upper right: %s" % (moon / screen))
	_check_title_sign(title, moon)
	var small: bool = title.party.get_child_count() > 0
	for body: Node in title.party.get_children():
		var foot: Vector2 = title.camera.unproject_position((body as Node3D).global_position)
		small = small and foot.x < screen.x * 0.4 and foot.y > screen.y * 0.6
	_expect(small, "the party, %d of them, small in the bottom left"
			% title.party.get_child_count())
	var gaze: Vector3 = Walker.flat(-title.camera.global_basis.z).normalized()
	var away: bool = true
	var bodies: Array[Node] = title.party.get_children()
	var lead_ahead: float = -INF
	var most_ahead: float = -INF
	for index: int in range(bodies.size()):
		var body: Node3D = bodies[index] as Node3D
		away = away and Walker.flat(-body.global_basis.z).normalized().dot(gaze) > 0.7
		var reach: float = body.global_position.dot(gaze)
		if index == 0:
			lead_ahead = reach
		else:
			most_ahead = maxf(most_ahead, reach)
	_expect(away and (bodies.size() < 2 or lead_ahead > most_ahead),
			"all of them looking out, away from the camera, the Dreamer at the edge ahead of "
			+ "the rest")
	var lead: Node3D = bodies[0] as Node3D
	var brink: Vector3 = lead.global_position + gaze * Title.TIP_LOOK
	var fall: float = lead.global_position.y - title.terrain.height_at(brink.x, brink.z)
	var highest: float = -INF
	for along: int in range(-16, 17):
		for across: int in range(-16, 17):
			var near: Vector3 = lead.global_position + Vector3(along, 0.0, across) * 0.5
			highest = maxf(highest, title.terrain.height_at(near.x, near.z))
	_expect(fall > Title.TIP_DROP * 0.75 and highest - lead.global_position.y < 1.0,
			"the Dreamer at the very tip of the ledge: the ground falling %.1f m just ahead, " % fall
			+ "and nothing within 8 m standing more than %.1f m higher"
			% (highest - lead.global_position.y))
	var back: Vector3 = Vector3(sin(lead.rotation.y), 0.0, cos(lead.rotation.y))
	var diamond: bool = true
	var level: bool = true
	var clear: bool = true
	var seen: bool = _seen_from(title, lead)
	var kept: int = 0
	var chest: Vector2 = title.camera.unproject_position(lead.global_position + Vector3.UP * 1.2)
	for index: int in range(1, bodies.size()):
		var body: Node3D = bodies[index] as Node3D
		var slot: Vector3 = PlayerBody.slot_behind(lead.global_position, lead.rotation.y, index)
		var off: Vector3 = Walker.flat(body.global_position - lead.global_position)
		var due: Vector3 = Walker.flat(slot - lead.global_position)
		var aside: Vector3 = off - back * off.dot(back)
		var due_aside: Vector3 = due - back * due.dot(back)
		diamond = diamond and absf(off.dot(back) - due.dot(back)) < 0.05 \
				and aside.length() < due_aside.length() + 0.05 and aside.dot(due_aside) > -0.01
		kept += 1 if (off - due).length() < 0.05 else 0
		level = level and absf(body.global_position.y - lead.global_position.y) <= Title.TIP_LEVEL
		seen = seen and _seen_from(title, body)
		var across: Vector3 = title.camera.global_basis.x * 0.3
		var shape: Rect2 = Rect2(title.camera.unproject_position(body.global_position),
				Vector2.ZERO)
		for point: Vector3 in [body.global_position - across, body.global_position + across,
				body.global_position + Vector3.UP * 1.8 - across,
				body.global_position + Vector3.UP * 1.8 + across]:
			shape = shape.expand(title.camera.unproject_position(point))
		clear = clear and not shape.has_point(chest)
	_expect(diamond and level and kept >= maxi(bodies.size() - 2, 0),
			"the rest behind in the diamond they march in, %d of %d in their own place and the "
			% [kept, bodies.size() - 1] + "others stepped in from it, all on the ledge")
	_expect(clear and seen, "none of them covering the Dreamer, and the land hiding nobody "
			+ "from the camera")
	var stacked: bool = title.menu.get_child_count() >= 3
	for index: int in range(1, title.menu.get_child_count()):
		var above: Control = title.menu.get_child(index - 1) as Control
		var below: Control = title.menu.get_child(index) as Control
		stacked = stacked and below.global_position.y > above.global_position.y \
				and is_equal_approx(below.get_global_rect().get_center().x,
				above.get_global_rect().get_center().x)
	_expect(stacked, "the menu one choice under the other, down the middle")
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Whether the land leaves a body in the title camera's sight: no ground along the line from the
# camera to its chest standing higher than the line.
func _seen_from(title: Title, body: Node3D) -> bool:
	var eye: Vector3 = title.camera.global_position
	var chest: Vector3 = body.global_position + Vector3.UP * 1.2
	for step: int in range(1, 128):
		var point: Vector3 = eye.lerp(chest, float(step) / 128.0)
		if title.terrain.height_at(point.x, point.z) > point.y:
			return false
	return true

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
