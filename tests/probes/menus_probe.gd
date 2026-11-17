extends Node

# The interface: the pause menu's pages — the overlay the party walks under, the Party grid and
# sheet, the Map's pins and its key, the System page with its saves, tab row and Accessibility,
# quitting under System, the quick save, and an Inventory in GAME.md's pockets with rings put on
# and a Tonic of Rebirth drunk.

const RING: Article = preload("res://items/library/ring_of_might.tres")
const TONIC: Article = preload("res://items/library/rebirth_tonic.tres")
const POTION: Article = preload("res://items/library/life_potion.tres")

var _fails: int = 0

# Runs the pause menu's checks.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(2)
	_check_skin()
	await _check_pages()
	print("MENUS done fails=%d" % _fails)
	get_tree().quit()
	pass

# That the two saved themes are what SkinMaker builds from today's palette, so a palette changed
# without running the maker again fails here rather than on screen; and that no scene or script
# styles a control by hand.
func _check_skin() -> void:
	var drift: PackedStringArray = []
	for ground: SkinMaker.Ground in [SkinMaker.Ground.SKY, SkinMaker.Ground.SAND]:
		var saved: Theme = Widgets.SKY if ground == SkinMaker.Ground.SKY else Widgets.SAND
		drift.append_array(_theme_drift(SkinMaker.build(ground), saved))
	_expect(drift.is_empty() and ProjectSettings.get_setting("gui/theme/custom")
			== Widgets.SKY.resource_path, "the saved themes match what the maker builds: %s"
			% ", ".join(drift.slice(0, 6)))
	var styled: PackedStringArray = []
	for folder: String in ["res://interface", "res://characters", "res://world", "res://core"]:
		_find_styling(folder, styled)
	_expect(styled.is_empty(), "no scene or script overrides a colour, font, size or style box "
			+ "by hand, beyond data colours and the title lettering: %s" % ", ".join(styled))
	pass

# Every item where one theme differs from another, by type, kind and name.
func _theme_drift(built: Theme, saved: Theme) -> PackedStringArray:
	var differ: PackedStringArray = []
	for kind: int in range(Theme.DATA_TYPE_MAX):
		for type_name: StringName in built.get_type_list():
			for item: StringName in built.get_theme_item_list(kind, type_name):
				var want: Variant = built.get_theme_item(kind, item, type_name)
				if not saved.has_theme_item(kind, item, type_name) \
						or not _same(want, saved.get_theme_item(kind, item, type_name)):
					differ.append("%s.%s" % [type_name, item])
	return differ

# Whether two theme values are alike: equal plain values, the same file, or resources whose
# stored properties are alike.
func _same(first: Variant, second: Variant) -> bool:
	if not (first is Resource and second is Resource):
		return first == second
	var one: Resource = first as Resource
	var other: Resource = second as Resource
	if one.get_class() != other.get_class():
		return false
	if not one.resource_path.is_empty() and not one.resource_path.contains("::"):
		return one.resource_path == other.resource_path
	for property: Dictionary in one.get_property_list():
		var named: StringName = property["name"]
		if not (int(property["usage"]) & PROPERTY_USAGE_STORAGE) \
				or named.begins_with("resource_") or named == &"script":
			continue
		if not _same(one.get(named), other.get(named)):
			return false
	return true

# Adds every file under a folder that styles a control by hand, beyond the title lettering and
# Widgets' data colours.
func _find_styling(folder: String, found: PackedStringArray) -> void:
	var pattern: RegEx = RegEx.create_from_string(
			"theme_override_(colors|font_sizes|styles|fonts)/|add_theme_(color|font|font_size|"
			+ "stylebox)_override|StyleBox(Flat|Texture|Line)\\.new|type=\"StyleBox")
	for file: String in ResourceLoader.list_directory(folder):
		var path: String = folder.path_join(file)
		if file.ends_with("/"):
			_find_styling(path.trim_suffix("/"), found)
		elif (file.ends_with(".gd") or file.ends_with(".tscn")) and not path.ends_with(
				"skin_maker.gd") and not path.ends_with("title.gd") \
				and not path.ends_with("widgets.gd"):
			if pattern.search(FileAccess.get_file_as_string(path)) != null:
				found.append(path)
	pass

# That every pause page opens and does its work on a journey with a few recruits.
func _check_pages() -> void:
	GameState.start_run(GameState.new_run(true))
	var run: SaveData = GameState.save_data
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(8)
	var music: AudioStreamPlayer = AudioManager.get_node("Music") as AudioStreamPlayer
	var tune: AudioStreamPlayer = music if music.playing \
			else AudioManager.get_node("Music2") as AudioStreamPlayer
	var world: Overworld = get_tree().current_scene as Overworld
	PauseMenu.open()
	await _frames(2)
	var listed: PackedStringArray = []
	for pick: Node in PauseMenu.choices.get_children():
		listed.append((pick as Button).text)
	_expect(PauseMenu.active and not PauseMenu.paging() and PauseMenu.overlay.visible
			and not PauseMenu.page.visible and not get_tree().paused
			and listed == PackedStringArray(["Party", "Inventory", "Journal", "Map", "System",
			"Quit to Title", "Quit to Desktop"])
			and PauseMenu.choices.get_child(0).has_focus(),
			"pause opens the overlay, the pages listed down the left and quitting under System, "
			+ "the Grimoire and the tree of skills not among them: %s"
			% ", ".join(listed))
	var purse: SoraCounter = PauseMenu.summary.get_node_or_null(^"Purse") as SoraCounter
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var on_overlay: Vector2 = purse.figure.get_global_rect().get_center() if purse != null \
			else Vector2.ZERO
	var on_hud: Vector2 = world.hud.sora.figure.get_global_rect().get_center()
	_expect(purse != null and PauseMenu.summary.get_child_count() == 1
			and PauseMenu.summary.find_children("*", "ProgressBar", true, false).is_empty(),
			"the overlay carries no vitals: the party's are on the world's own interface")
	_expect(purse != null and purse.reading() == run.inventory.currency
			and purse.is_visible_in_tree() and on_overlay.x > screen.x * 0.8
			and on_overlay.y > screen.y * 0.85 and on_overlay.distance_to(on_hud) < 24.0
			and not world.hud.sora.is_visible_in_tree()
			and world.hud.find_child("Map", true, false) == null,
			"the Sora stands at the overlay's bottom right, where the world's interface keeps "
			+ "it (hidden under the overlay), and there is no corner map: %s against %s"
			% [on_overlay, on_hud])
	var ticks: int = world.get_tree().get_frame()
	var clock: float = world.sea.tide
	await _frames(12)
	_expect(world.player.holds().has(PlayerBody.Hold.MENU) and not world.player.touchable()
			and not is_equal_approx(world.sea.tide, clock) and not AudioManager.muffled(),
			"the world runs on beneath it, the party held still and out of any pack's reach: "
			+ "the tide from %.2f to %.2f over %d frames" % [clock, world.sea.tide,
			world.get_tree().get_frame() - ticks])
	await _check_menu_keys(world)
	PauseMenu.open_page(&"system")
	await _frames(2)
	_expect(PauseMenu.paging() and PauseMenu.page.visible and get_tree().paused
			and PauseMenu._current != null and PauseMenu._current.key == &"system"
			and not PauseMenu.summary.is_visible_in_tree(),
			"choosing System opens its page whole, pausing the game, the party and its Sora out "
			+ "of its way")
	await get_tree().create_timer(0.5, true).timeout
	var low: AudioEffectLowPassFilter = AudioServer.get_bus_effect(AudioServer.get_bus_index(
			AudioManager.MUSIC_BUS), AudioServer.get_bus_effect_count(AudioServer.get_bus_index(
			AudioManager.MUSIC_BUS)) - 3) as AudioEffectLowPassFilter
	_expect(tune.playing and not tune.stream_paused and AudioManager.muffled() and low != null
			and low.cutoff_hz < 1000.0, "behind the pause menu the music plays on, muffled: %.0f Hz"
			% (low.cutoff_hz if low != null else -1.0))
	await _check_map(run)
	PauseMenu._show_tab(&"party")
	await _frames(1)
	var sheet: SheetTab = PauseMenu._find(&"party") as SheetTab
	PauseMenu.back()
	await _frames(1)
	_expect(not PauseMenu.paging() and PauseMenu.overlay.visible and not get_tree().paused
			and PauseMenu.choices.get_child(0).has_focus(),
			"going back from the Party page returns to the overlay, on Party, and unpauses")
	PauseMenu.open_page(&"party")
	await _frames(2)
	var first_row: Control = sheet.rows.get_child(0) as Control
	_expect(is_equal_approx(PauseMenu.dock_rule.size.x, sheet.roster.size.x)
			and is_equal_approx(sheet.roster.size.x, first_row.get_combined_minimum_size().x),
			"the rule under the Party page's name is as wide as the four portraits under it: "
			+ "%.0f over %.0f" % [PauseMenu.dock_rule.size.x,
			first_row.get_combined_minimum_size().x])
	_expect(PauseMenu.docking() and not PauseMenu.paging() and not get_tree().paused
			and not PauseMenu.choices.visible and PauseMenu.dock_heading.text == "Party"
			and not sheet.panel_shown() and sheet.profile.visible and not sheet.panel.visible
			and not PauseMenu.summary.visible
			and sheet.profile.pane.theme_type_variation == &"Pane",
			"Party opens on the overlay's left in place of the list, the world running on, the "
			+ "profile on the right all the while, on a pane the world shows through")
	var widest: int = 0
	var cells: int = 0
	var kin_rows: bool = true
	var greyed: bool = true
	for row: Node in sheet.rows.get_children():
		var faces: Node = row.get_child(1)
		widest = maxi(widest, faces.get_child_count())
		cells += faces.get_child_count()
		var races: Array[Race] = []
		for cell: Node in faces.get_children():
			var shown: Character = sheet.cells(run)[cells - faces.get_child_count()
					+ cell.get_index()]
			if not races.has(shown.race):
				races.append(shown.race)
			var portrait: Face = cell.get_child(0).get_child(0) as Face
			greyed = greyed and portrait != null and portrait.who == shown \
					and ((portrait.material != null) != shown.in_party)
		kin_rows = kin_rows and races.size() == 2 and row.get_child(0).get_child_count() == 2
	_expect(sheet != null and cells == run.roster.size() - 1 and widest == 4 and kin_rows,
			"the Party page rows everyone but the Dreamer two races a row, each named over its "
			+ "two, four across: %d in %d rows" % [cells, sheet.rows.get_child_count()])
	_expect(greyed, "those marching in colour, those at the tower in greys")
	var chief: Character = run.leader()
	sheet.take_focus()
	await _frames(2)
	var first_card: FlipCard = sheet.cards.get_child(0) as FlipCard
	_expect(sheet.cards.get_child_count() == 1 and first_card != null
			and first_card.kind == "Race Card" and not sheet.inspecting()
			and first_card.focus_mode == Control.FOCUS_NONE and not first_card.turned(),
			"the sheet opens on its card, the race's, face up, the keys left on the "
			+ "portraits: %d cards" % sheet.cards.get_child_count())
	_press(&"ui_down")
	await _frames(2)
	var on: Control = get_viewport().gui_get_focus_owner()
	_expect(on != null and sheet.rows.is_ancestor_of(on) and sheet.shown() != chief,
			"moving the focus to another portrait shows their sheet: %s"
			% (sheet.shown().display_name if sheet.shown() != null else "nobody"))
	var opened: Character = sheet.shown()
	_expect(not sheet.panel_shown() and not get_tree().paused and sheet.profile.visible
			and sheet.profile.signature.words == opened.display_name
			and sheet.profile.figure.sitting == opened
			and sheet.profile.figure.avatar.resting() == opened.linger()
			and sheet.profile.tags.get_child_count() >= 2,
			"and the profile follows the focus, the world running: their figure in its own pose, "
			+ "their name and their tags")
	_press(&"ui_accept")
	await _frames(2)
	var card_on: FlipCard = get_viewport().gui_get_focus_owner() as FlipCard
	_expect(sheet.panel_shown() and sheet.inspecting() and PauseMenu.paging()
			and get_tree().paused and card_on != null and sheet.deck.visible
			and not sheet.profile.visible and sheet.shown() == opened,
			"pressing their portrait steps into the panel, on their deck, pausing the game")
	await _frames(20)
	_expect(card_on != null and card_on.turned() and card_on.back_text.contains("Starts on the tree"),
			"whose first card turns over to show what it gives: %s" % (card_on.back_text.left(60)
			if card_on != null else ""))
	_press(&"cancel")
	await _frames(2)
	on = get_viewport().gui_get_focus_owner()
	_expect(not sheet.inspecting() and not sheet.panel_shown() and sheet.profile.visible
			and not sheet.panel.visible and PauseMenu.docking() and not get_tree().paused
			and card_on != null and not card_on.turned() and is_equal_approx(card_on.scale.x, 1.0)
			and on != null and sheet.rows.is_ancestor_of(on),
			"back steps out to the profile and the portraits, the world running again, the card "
			+ "face up and whole")
	_press(&"feature")
	await _frames(2)
	var by_key: bool = sheet.inspecting() and get_tree().paused
	_press(&"feature")
	await _frames(2)
	_expect(by_key and not sheet.inspecting() and not get_tree().paused,
			"the card key steps into the deck and back out of it too")
	sheet.show_member(chief)
	await _frames(1)
	var figures: PackedStringArray = []
	var strokes: Array[Color] = []
	for column: Node in sheet.profile.scores.get_children():
		for part: Node in column.get_children():
			if part is Label:
				figures.append((part as Label).text)
			elif part is ColorRect:
				strokes.append((part as ColorRect).color)
	var whole: Vitals = chief.vitals()
	_expect(sheet.profile.grade.text == str(chief.level)
			and sheet.profile.grade.theme_type_variation == &"Numeral",
			"the Dreamer's profile shows the level as its one large figure: level %s"
			% sheet.profile.grade.text)
	var named: Rect2 = sheet.profile.signature.get_global_rect()
	var named_wide: float = sheet.profile.signature.drawn_wide()
	var under: Label = sheet.profile.epithet
	var titled: Rect2 = under.get_global_rect()
	var cognomen_size: int = under.get_theme_font_size(&"font_size")
	_expect(under.text == "Vanquisher of the Night" and titled.position.y
			>= named.position.y + named.size.y * 0.5 and titled.position.y <= named.end.y + 8.0
			and is_equal_approx(titled.position.x, named.position.x)
			and cognomen_size < sheet.profile.signature.points()
			and titled.end.y <= sheet.profile.horizon.get_global_rect().get_center().y,
			"their cognomen stands right under their name, smaller and at its own width, the "
			+ "two on the horizon: %s at %d points under a name at %d, %.0f wide"
			% [under.text, cognomen_size, sheet.profile.signature.points(), named_wide])
	var foot: Rect2 = sheet.profile.content.get_global_rect()
	_expect(sheet.profile.foot.get_child_count() > 0
			and absf(sheet.profile.foot.get_global_rect().end.y - foot.end.y) <= 1.0
			and sheet.profile.foot.get_global_rect().position.y
			> sheet.profile.tags.get_global_rect().end.y + 64.0,
			"and the key that opens their deck is named at the foot of the panel, not under "
			+ "the tags: %.0f of %.0f" % [sheet.profile.foot.get_global_rect().end.y, foot.end.y])
	_expect(figures.size() == 16 and figures[0] == "Strength" and figures[3] == "Life"
			and figures[7] == "Energy" and figures[11] == "Cooldown"
			and figures[15] == "Potency"
			and figures[1] == str(chief.attributes().strength)
			and figures[2] == str(whole.life) and figures[6] == str(whole.energy)
			and figures[10] == "%+d%%" % -roundi(SpellCompiler.haste(
			chief.attributes().intellect) * 100.0)
			and figures[14] == "%+d%%" % roundi((SpellCompiler.potency(
			chief.attributes().psyche) - 1.0) * 100.0)
			and not figures.has("Power") and not figures.has("Essence")
			and strokes.size() == 4
			and strokes[0] == Attributes.TINTS[Attributes.Kind.STRENGTH]
			and strokes[3] == Attributes.TINTS[Attributes.Kind.PSYCHE],
			"each column an attribute's name and score, a stroke of its colour, and what it "
			+ "feeds: Life and Energy at their whole, Intellect a spell's cooldown and Psyche "
			+ "what it does, with no Power or Essence: %s" % ", ".join(figures))
	var heads: PackedStringArray = []
	for part: Node in sheet.abilities.get_children():
		if part is SectionHead:
			heads.append((part as SectionHead).shown())
	chief.taken.append(&"creation/n_centre")
	sheet.call(&"_paint")
	var with_trait: PackedStringArray = []
	for part: Node in sheet.abilities.get_children():
		if part is SectionHead:
			with_trait.append((part as SectionHead).shown())
	var written: int = sheet.abilities.get_child_count()
	chief.taken.erase(&"creation/n_centre")
	sheet.call(&"_paint")
	_expect(not figures.has("Actions") and not figures.has("Passives") and heads.is_empty()
			and with_trait == PackedStringArray(["Skills"]) and written == 2
			and sheet.abilities.get_index() == 0
			and sheet.story.get_index() > sheet.cards.get_index(),
			"the deck lists no Actions or Passives: only a skill taken on the tree is written "
			+ "out, ahead of the card, the story after it")
	_expect(sheet.profile.figure.get_parent() == sheet.profile
			and not sheet.profile.pane.is_ancestor_of(sheet.profile.figure)
			and sheet.profile.figure.visible and sheet.profile.figure.distance < 3.0,
			"the model stands out of the panel's frame, closer, beside the profile")
	_expect(sheet.slots.get_child_count() == 3, "the outfit, the ring, and where to change it")
	_check_signs(sheet, run)
	await _check_stores(run)
	await _check_journal(run)
	await _check_grimoire(run)
	await _check_skills(run)
	await _check_system()
	await _check_quit_and_map()
	await _check_beacons(world, run)
	await _check_panels()
	_check_flat_scenes()
	PauseMenu.open_page(&"party")
	await _frames(1)
	PauseMenu.close()
	await _frames(2)
	_expect(not world.player.holds().has(PlayerBody.Hold.MENU),
			"closing the menu lets the party walk again")
	await get_tree().create_timer(0.5, true).timeout
	_expect(not AudioManager.muffled() and low.cutoff_hz > 20000.0,
			"and clears again once the menu closes: %.0f Hz" % low.cutoff_hz)
	for index: int in range(4):
		AudioManager.play_sound(&"hit")
	var hits: int = 0
	for voice: Node in AudioManager.get_children():
		var player: AudioStreamPlayer = voice as AudioStreamPlayer
		if player != null and player.playing and player.stream == AudioManager.get_sound(&"hit"):
			hits += 1
	_expect(hits == 1, "a sound asked for four times in one frame plays once: %d" % hits)
	await _check_presses()
	Input.joy_connection_changed.emit(0, false)
	await _frames(1)
	_expect(PauseMenu.active and get_tree().paused, "a controller coming loose pauses the game")
	PauseMenu.close()
	Input.joy_connection_changed.emit(0, true)
	await _frames(1)
	_expect(not PauseMenu.active, "and one plugged in again leaves it be")
	pass

# That every Character's constellation stands where it is seen (Roberto, October 2026): each
# star inside the chart's circle and clear of its line, within the sky the page leaves open
# over the figure's shoulders and out from behind its head, apart from the others; that it
# reaches as far to one side of the figure as to the other, unless the circle or the field stops
# the stars on its short side; and that the first star is the Character's own, in their race's
# colour tinted by the attribute they lead with, the Dreamer's shining.
func _check_signs(sheet: SheetTab, run: SaveData) -> void:
	var chart: SkyChart = sheet.profile.chart
	var reach: float = chart.orbit_round - SkyChart.STAR_CLEAR
	var astray: PackedStringArray = []
	var lopsided: PackedStringArray = []
	var miscoloured: PackedStringArray = []
	var fewest: int = SkyChart.STARS_MOST
	var everyone: Array[Character] = [run.leader()]
	everyone.append_array(sheet.cells(run))
	for one: Character in everyone:
		sheet.show_member(one)
		var stars: PackedVector2Array = chart.stars()
		fewest = mini(fewest, stars.size())
		for index: int in range(stars.size()):
			var seen: bool = stars[index].length() <= reach \
					and chart.field().has_point(stars[index]) \
					and not chart.cover().has_point(stars[index])
			for other: int in range(index):
				seen = seen and stars[other].distance_to(stars[index]) >= SkyChart.STAR_APART
			if not seen and not astray.has(one.display_name):
				astray.append(one.display_name)
		if not _stands_evenly(chart, reach):
			lopsided.append(one.display_name)
		if chart.sign_key() != one.sign_key() or chart.lead_tint() != one.star_tint():
			miscoloured.append(one.display_name)
	_expect(everyone.size() == 21 and astray.is_empty() and fewest >= SkyChart.STARS_FEWEST,
			("every constellation stands where it is seen, inside the circle, clear of its line, "
			+ "of the figure's head and of its other stars: %d Characters, astray %s, fewest "
			+ "%s stars") % [everyone.size(), ", ".join(astray), fewest])
	_expect(lopsided.is_empty(), "and reaches as far to one side of the figure as to the other, "
			+ "unless the circle stops the stars on its short side: lopsided %s"
			% ", ".join(lopsided))
	var chief: Character = run.leader()
	var human: Character = run.member(&"aeron")
	_expect(miscoloured.is_empty() and chief.star_shines() and not human.star_shines()
			and human.star_tint() == human.race.tint.lerp(human.tint(),
			Character.STAR_LEAD_SHARE) and human.star_tint() != human.race.tint,
			"its first star is the Character's own: their race's colour with a tint of the "
			+ "attribute they lead with, and the Dreamer's shines: miscoloured %s"
			% ", ".join(miscoloured))
	sheet.show_member(chief)
	pass

# Whether the chart's sign reaches as far to the right of its middle as to the left, or has a
# star on its short side that the circle's clear line or the field's edge stops from moving out.
func _stands_evenly(chart: SkyChart, reach: float) -> bool:
	var left: float = 0.0
	var right: float = 0.0
	for star: Vector2 in chart.stars():
		left = maxf(left, -star.x)
		right = maxf(right, star.x)
	if left <= 0.0 or right <= 0.0 or absf(left - right) <= 1.0:
		return true
	var way: float = 1.0 if right < left else -1.0
	var edge: float = chart.field().end.x if way > 0.0 else -chart.field().position.x
	for star: Vector2 in chart.stars():
		if star.x * way > 0.0 and (star.length() >= reach - 1.0 or absf(star.x) >= edge - 1.0):
			return true
	return false

# That the Journal, waiting on quests, says so in a line and a quieter one, and sets the
# journey's standing at its foot as figures under small words, under a rule as wide as its column.
func _check_journal(run: SaveData) -> void:
	PauseMenu.open_page(&"journal")
	await _frames(2)
	var journal: JournalTab = PauseMenu.current() as JournalTab
	var read: PackedStringArray = []
	for column: Node in journal.standing.get_children():
		read.append("%s %s" % [column.name, (column.get_node(^"Figure") as Label).text])
	var first: Label = journal.rows.get_child(0) as Label
	_expect(read == PackedStringArray(["Beaten %d" % run.encounters_cleared.size(),
			"Found %d" % run.relics_found.size(), "Done 0"])
			and first.text == "No quests yet." and first.theme_type_variation == &"Name"
			and is_equal_approx(PauseMenu.dock_rule.size.x, journal.frame.size.x),
			"the Journal says it has no quests yet, and sets the journey's standing as figures "
			+ "at its foot: %s" % ", ".join(read))
	pass

# That the Grimoire is opened by itself from a place in the world, never from the overlay
# (Roberto, November 2026); lists the written spells as rows with their pictures, their marks
# and the key of the slot each is set in; makes a spell from its base up (a shape, an element,
# a name typed with real keys, Principia applied and moved, the keys walking its cells) with
# what it does shown as it is compiled; writes it for its price, refused while the purse is
# short; sets it in a slot from the D-pad of plates and takes it out; rewrites its page in
# place, keeping its slot; and tears it out again.
func _check_grimoire(run: SaveData) -> void:
	var before: int = run.spells.size()
	var purse: int = run.inventory.currency
	run.inventory.currency = 0
	PauseMenu.open_station_page(&"grimoire")
	await _frames(2)
	var book: GrimoireTab = PauseMenu.current() as GrimoireTab
	var cells: PackedStringArray = []
	var marked: bool = true
	for cell: Node in book.principia.get_children():
		cells.append((cell as Button).text)
	for row: Container in [book.shapes, book.elements, book.principia]:
		for cell: Node in row.get_children():
			marked = marked and (cell as Button).icon != null
	var barred: int = 0
	for pip: Node in book.natures.get_children():
		barred += 1 if (pip as Button).disabled else 0
	_expect(book != null and PauseMenu.stationed() and get_tree().paused
			and PauseMenu.heading.text == "Grimoire"
			and book.written.get_child_count() == before + 1 and before == 4
			and cells == PackedStringArray(["Creation", "Calamity", "Regression",
			"Perpetuity", "Change", "Equilibrium", "Revocation", "Domination", "Divergence",
			"Convergence"])
			and (book.principia.get_node("Revocation/Step") as Label).text == "1"
			and (book.principia.get_node("Revocation") as Button).disabled
			and (book.principia.get_node("Creation/Step") as Label).text.is_empty()
			and book.shapes.get_child_count() == 5 and book.elements.get_child_count() == 11
			and marked and book.natures.get_child_count() == 4 and barred == 3
			and (book.natures.get_child(0) as Button).theme_type_variation
			== GrimoireTab.CELL_ON
			and (book.shapes.get_node("Bolt") as Button).theme_type_variation
			== GrimoireTab.CELL_ON
			and (book.elements.get_node("Regular") as Button).theme_type_variation
			== GrimoireTab.CELL_ON
			and book.draft.same_as(run.spells[0])
			and (book.written.get_child(1) as Button).has_focus(),
			"the Grimoire opens by itself from a place in the world: the journey's four spells "
			+ "under New Spell; the natures a row of cells, Offensive alone to write in; five "
			+ "shapes, eleven elements and the ten Principia in their order, a mark each; the "
			+ "spell in hand's own shape and element underlined and its step numbered: %s" % cells)
	var second: Button = book.written.get_child(2) as Button
	var key: KeyCap = second.get_node_or_null("Line/Key") as KeyCap
	_expect((second.get_node("Line/Words/Title") as Label).text == "Circle"
			and second.get_node("Line/Words/Marks").get_child_count() == 2
			and second.get_node("Line/Words/Marks").get_child(0) is MarkGlyph
			and key != null and key.action == String(MotionInput.SPELLS[1])
			and second.get_node("Line").get_child(0) is SpellIcon
			and (second.get_node("Line").get_child(0) as SpellIcon).plan.signature()
			== run.leader().plan_of(run.spells[1]).signature()
			and second.size.y >= GrimoireTab.ROW_SIZE.y,
			"a written spell's row shows its picture, the name made for it, the marks of its "
			+ "shape and its step, and the key of the slot it is set in, on its pill")
	(book.written.get_child(0) as Button).pressed.emit()
	await _frames(1)
	_expect(book.draft.steps.is_empty() and book.slots.get_child_count() == 9
			and (book.does.get_child(0) as Label).text == SpellShape.find(book.draft.shape).line
			and book.named.words == "Bolt" and book.picture.plan != null
			and book.take_off.disabled and book.earlier.disabled and book.later.disabled
			and (book.slots.get_node("Up") as Button).disabled
			and book.slot_note.text == GrimoireTab.UNSET and book.write.disabled
			and book.write_note.text == GrimoireTab.SHORT % [0, book.draft.price()]
			and (book.price.get_node("Price/Figure") as Label).text
			== str(book.draft.price()),
			"New Spell clears the desk to its shape alone, a draft: it is set in no slot before "
			+ "it is written, and an empty purse cannot write it at %d Sora" % book.draft.price())
	(book.shapes.get_node("Circle") as Button).pressed.emit()
	await _frames(1)
	(book.elements.get_node("Fire") as Button).pressed.emit()
	await _frames(1)
	var tags: PackedStringArray = []
	for tag: Node in book.kinds.get_children():
		tags.append((tag as Label).text)
	_expect(book.draft.shape == &"circle" and book.draft.element == &"fire"
			and book.named.words == "Fire Circle"
			and book.called.placeholder_text == "Fire Circle" and book.called.text.is_empty()
			and tags == PackedStringArray(["Offensive", "Circle", "Fire"])
			and (book.shapes.get_node("Circle") as Button).theme_type_variation
			== GrimoireTab.CELL_ON
			and (book.shapes.get_node("Bolt") as Button).theme_type_variation
			== GrimoireTab.CELL
			and (book.elements.get_node("Fire") as Button).theme_type_variation
			== GrimoireTab.CELL_ON
			and (book.does.get_child(1) as Label).text == SpellElement.find(&"fire").line,
			"choosing a shape and an element remakes the spell in hand, named from them on "
			+ "its horizon until it is given a name, its kinds in tags under the line: %s" % tags)
	for step: String in ["Divergence", "Calamity", "Divergence"]:
		(book.principia.get_node(step) as Button).pressed.emit()
		await _frames(1)
	var plan: SpellPlan = run.leader().plan_of(book.draft)
	var lines: PackedStringArray = []
	for line: Node in book.does.get_children():
		lines.append((line as Label).text)
	_expect(book.draft.steps == [&"divergence", &"calamity"]
			and (book.principia.get_node("Calamity") as Button).disabled
			and (book.principia.get_node("Creation") as Button).disabled
			and (book.principia.get_node("Calamity/Step") as Label).text == "2"
			and book.room.text == "2 of 10 steps open. More are found out in the world."
			and lines == plan.describe() and book.steps.get_child_count() == 2
			and (book.steps.get_node("Step1") as Button).icon == SkillTree.listed()[8].mark
			and (book.facts.get_node("Cooldown/Figure") as Label).text
			== "%.1f s" % plan.cooldown
			and (book.price.get_node("Price/Figure") as Label).text
			== str(book.draft.price()) and book.draft.price() == 8 + 4 + 4 + 4
			and book.picture.plan.signature() == plan.signature()
			and plan.root.count == 3 and run.spells.size() == before,
			"each Principium applied is spent, and the desk shows the spell's picture, what "
			+ "it does, its cooldown and what writing it costs (its shape, its element and each "
			+ "step): %s, %s, %d Sora" % [" ".join(lines),
			(book.facts.get_node("Cooldown/Figure") as Label).text, book.draft.price()])
	(book.steps.get_node("Step1") as Button).pressed.emit()
	await _frames(1)
	var in_hand: bool = book.picked == 0 and book.earlier.disabled and not book.later.disabled \
			and (book.steps.get_node("Step1") as Button).theme_type_variation \
			== GrimoireTab.CELL_ON
	book.later.pressed.emit()
	await _frames(1)
	var moved: SpellPlan = run.leader().plan_of(book.draft)
	_expect(in_hand and book.draft.steps == [&"calamity", &"divergence"] and book.picked == 1
			and book.later.disabled and not book.earlier.disabled
			and (book.principia.get_node("Calamity/Step") as Label).text == "1"
			and moved.signature() != plan.signature() and moved.root.count == 1
			and moved.root.after[0].count == 3
			and book.picture.plan.signature() == moved.signature(),
			"a step taken in hand is moved later, and the spell is then another, with "
			+ "another picture: the circle's burst is three where the circles were")
	run.open_step(&"probe/menus")
	book.refresh(run)
	await _frames(1)
	_expect(not (book.principia.get_node("Creation") as Button).disabled
			and book.steps.get_child_count() == 3
			and (book.steps.get_child(2) as Label).text == "3  ·"
			and book.room.text.begins_with("3 of 10")
			and book.draft.steps == [&"calamity", &"divergence"],
			"with two steps open a third Principium waits; a step opened, its place shows "
			+ "after the two applied and the Principia can be applied again")
	(book.principia.get_node("Creation") as Button).grab_focus()
	await _frames(1)
	Input.parse_input_event(_key(KEY_RIGHT, true))
	await _frames(2)
	Input.parse_input_event(_key(KEY_RIGHT, false))
	var walked: Control = get_viewport().gui_get_focus_owner()
	Input.parse_input_event(_key(KEY_DOWN, true))
	await _frames(2)
	Input.parse_input_event(_key(KEY_DOWN, false))
	var below: Control = get_viewport().gui_get_focus_owner()
	_expect(walked != null and walked.get_parent() == book.principia and walked.get_index() > 0
			and below != null and below.get_parent() == book.principia
			and below.get_index() == walked.get_index() + book.principia.columns
			and book.draft.steps == [&"calamity", &"divergence"],
			"the keys walk the cells along a row and down a column (%s, then %s under it) "
			% [walked.name if walked != null else &"", below.name if below != null else &""]
			+ "and change nothing by walking")
	book.called.grab_focus()
	book.called.edit()
	await _frames(1)
	for letter: String in "Pyre":
		var struck: InputEventKey = _key(OS.find_keycode_from_string(letter.to_upper()), true)
		struck.unicode = letter.unicode_at(0)
		Input.parse_input_event(struck)
		await _frames(1)
	Input.parse_input_event(_key(KEY_ENTER, true))
	await _frames(2)
	Input.parse_input_event(_key(KEY_ENTER, false))
	_expect(book.draft.title == "Pyre" and book.named.words == "Pyre"
			and book.called.placeholder_text == "Fire Circle" and run.spells.size() == before,
			"a name typed for the spell is its name, written with it: %s" % book.named.words)
	var cost: int = book.draft.price()
	book.write.pressed.emit()
	await _frames(1)
	var refused: bool = run.spells.size() == before and run.inventory.currency == 0
	run.inventory.currency = cost + 5
	book.refresh(run)
	await _frames(1)
	book.write.pressed.emit()
	await _frames(1)
	var page: int = book.page_of_draft()
	var row: Button = book.written.get_child(page + 1) as Button
	_expect(refused and run.spells.size() == before + 1 and page == before
			and run.inventory.currency == 5 and run.spells[page].title == "Pyre"
			and run.spells[page].element == &"fire"
			and (row.get_node("Line/Words/Title") as Label).text == "Pyre"
			and row.get_node("Line/Words/Marks").get_child_count() == 4
			and row.get_node_or_null("Line/Key") == null
			and book.write.disabled and book.write_note.text == GrimoireTab.WRITTEN
			and not (book.slots.get_node("Up") as Button).disabled
			and book.slot_note.text == GrimoireTab.SETTING,
			"refused while the purse is short, it is written for its %d Sora on a new page, "
			% cost + "name and all, set in no slot yet, and the slots open to it")
	(book.slots.get_node("Up") as Button).pressed.emit()
	await _frames(1)
	row = book.written.get_child(page + 1) as Button
	var former: Button = book.written.get_child(2) as Button
	var pill: KeyCap = row.get_node_or_null("Line/Key") as KeyCap
	_expect(run.casts[1] == page and run.equipped_spells()[1].same_as(book.draft)
			and pill != null and pill.action == String(MotionInput.SPELLS[1])
			and former.get_node_or_null("Line/Key") == null
			and (book.slots.get_node("Up") as Button).theme_type_variation == &"SlotChosen"
			and (book.slots.get_node("Up/Picture") as SpellIcon).plan.signature()
			== run.leader().plan_of(book.draft).signature()
			and (book.slots.get_node("Down") as Button).theme_type_variation == &"SlotWorn"
			and book.slots.get_node("Up/Key") is KeyCap,
			"pressing Up's plate sets it there, out of the spell that was: its row now bears "
			+ "Up's key, the Circle's none, and Up's plate shows it, underlined")
	(book.slots.get_node("Up") as Button).pressed.emit()
	await _frames(1)
	var taken_out: bool = run.casts[1] == SaveData.NO_SPELL \
			and (book.slots.get_node("Up") as Button).theme_type_variation == &"SlotEmpty" \
			and (book.written.get_child(page + 1) as Button).get_node_or_null("Line/Key") == null
	(book.slots.get_node("Up") as Button).pressed.emit()
	await _frames(1)
	_expect(taken_out and run.casts[1] == page,
			"pressing the plate it is set in takes it out, and pressing it again sets it back")
	book.rename("Balefire")
	await _frames(1)
	_expect(run.spells[page].title == "Balefire" and ((book.written.get_child(page + 1)
			as Button).get_node("Line/Words/Title") as Label).text == "Balefire"
			and book.page_of_draft() == page and run.inventory.currency == 5,
			"renaming a written spell renames its page for nothing, and it is the same spell")
	book.take_off.pressed.emit()
	await _frames(1)
	var changed: bool = book.draft.steps == [&"calamity"] \
			and book.page_of_draft() == SaveData.NO_SPELL and book.write.text == "Rewrite" \
			and (book.slots.get_node("Up") as Button).disabled \
			and book.deeds.get_child_count() == 0
	run.inventory.currency = book.draft.price()
	book.refresh(run)
	await _frames(1)
	book.write.pressed.emit()
	await _frames(1)
	_expect(changed and run.spells.size() == before + 1 and run.spells[page].steps == [&"calamity"]
			and run.casts[1] == page and run.inventory.currency == 0
			and book.page_of_draft() == page,
			"a written spell changed is a draft to rewrite, set in no slot meanwhile; rewritten "
			+ "for its price, it is written over its own page and keeps its slot")
	(book.deeds.get_node("TearOut") as Button).pressed.emit()
	await _frames(1)
	_expect(run.spells.size() == before and run.casts[1] == SaveData.NO_SPELL
			and book.written.get_child_count() == before + 1
			and book.page_of_draft() == SaveData.NO_SPELL,
			"and tearing it out takes it from the Grimoire and leaves its slot empty")
	run.equip_spell(1, 1)
	run.inventory.currency = purse
	PauseMenu.back()
	await _frames(1)
	_expect(not PauseMenu.active, "back leaves the Grimoire opened by itself, the menu closed")
	pass

# That the Inventory keeps GAME.md's pockets on the overlay's left, opens an item in the panel
# on the right, puts a ring on whoever is shown there, heals with a potion, and opens the respec
# when a Tonic of Rebirth is drunk.
func _check_stores(run: SaveData) -> void:
	run.inventory.add(RING)
	run.inventory.add(TONIC)
	PauseMenu.open_page(&"stores")
	await _frames(1)
	var stores: InventoryTab = PauseMenu._find(&"stores") as InventoryTab
	var pockets: PackedStringArray = []
	for mark: Node in stores.strip.get_children():
		pockets.append((mark as Button).text)
	_expect(pockets == PackedStringArray(["All", "Swords", "Rings", "Consumables", "General",
			"Mystic", "Key"]), "the bag's pockets are GAME.md's, and the sword's: %s" % pockets)
	_expect(PauseMenu.dock_heading.text == "Inventory" and PauseMenu.docking()
			and not get_tree().paused and not stores.panel_shown() and stores.panel.visible,
			"the Inventory opens on the overlay's left, the world running on, its panel up")
	await _frames(2)
	var rule: Hairline = PauseMenu.dock_rule
	_expect(rule.visible and is_equal_approx(rule.size.x, stores.kept.size.x)
			and rule.size.x >= stores.tabs.size.x - 0.5
			and is_equal_approx(rule.global_position.x, stores.kept.global_position.x),
			"the rule under its name is as wide as the pockets and the list under it: %.0f over "
			% rule.size.x + "%.0f, the pockets %.0f" % [stores.kept.size.x, stores.tabs.size.x])
	var pocket: InventoryTab.Filter = stores.filter
	_press(&"tab_right")
	await _frames(2)
	_expect(stores.filter != pocket, "the freed page keys turn the pockets")
	pocket = stores.filter
	_press(&"ui_right")
	await _frames(2)
	var turned: bool = stores.filter != pocket
	_press(&"ui_left")
	await _frames(2)
	var ends: PackedStringArray = [(stores.tabs.get_child(0) as Label).text,
			(stores.tabs.get_child(stores.tabs.get_child_count() - 1) as Label).text]
	_expect(turned and stores.filter == pocket and not stores.panel_shown()
			and stores.strip.alignment == BoxContainer.ALIGNMENT_CENTER
			and ends == PackedStringArray([Settings.hint_for(&"ui_left"),
			Settings.hint_for(&"ui_right")]),
			"with no item picked, left and right turn them too, their keys on pills at either "
			+ "end of the centred pockets: %s" % " ".join(ends))
	await _check_pockets_room(stores, run)
	stores.filter = InventoryTab.Filter.GENERAL
	stores.refresh(run)
	await _frames(2)
	var lost: bool = get_viewport().gui_get_focus_owner() == null \
			and stores.rows.get_child(0) is Label
	_press(&"ui_right")
	await _frames(2)
	_expect(lost and stores.filter == InventoryTab.Filter.MYSTIC,
			"an empty pocket says so, and left and right still turn the pockets from it")
	stores.filter = pocket
	stores.refresh(run)
	await _frames(1)
	stores.filter = InventoryTab.Filter.RING
	stores.refresh(run)
	await _frames(1)
	var ring_row: Button = _row_named(stores, "Ring of Might")
	_expect(ring_row != null, "the Rings pocket lists the ring")
	ring_row.grab_focus()
	await _frames(1)
	_expect(stores.chosen() == ring_row.get_meta(&"item") and not stores.panel_shown()
			and not get_tree().paused and _deed_named(stores, "Put On %s"
			% stores.shown().display_name) != null,
			"the focus on its row shows it in the panel without stepping in or pausing")
	var tier: Node = stores.facts.get_node_or_null(^"Tier")
	var worth: Node = stores.facts.get_node_or_null(^"Worth")
	var tagged: PackedStringArray = []
	for tag: Node in stores.item_tags.get_children():
		tagged.append((tag as Label).text)
	var named: Rect2 = stores.called_line.get_global_rect()
	_expect(stores.called_line.words == "Ring of Might" and stores.stand_in.visible
			and stores.art.texture == null and stores.lore_line.visible
			and stores.lore_line.text.begins_with("Placeholder lore")
			and tier != null and (tier.get_node(^"Figure") as Label).text == "1"
			and worth != null and worth.get_node_or_null(^"Stroke") != null
			and tagged.has("Ring")
			and named.end.y <= stores.horizon.get_global_rect().get_center().y
			and stores.picture.get_global_rect().end.y <= named.position.y
			and PauseMenu.panels.centre.visible and PauseMenu.panels.centre.get_global_rect()
			.encloses(named) and PauseMenu.panels.centre.get_global_rect().encloses(
			stores.picture.get_global_rect())
			and PauseMenu.panels.right.get_global_rect().encloses(
			stores.deeds.get_global_rect())
			and not (ring_row.find_child("Called", true, false) as Label).text.contains("lore"),
			"the centre panel shows the item: its picture with its tier and worth as figures "
			+ "beside it, its name on a horizon under them, its kind as tags, then what it "
			+ "does and its lore, which the list leaves out; the right one what to do with "
			+ "it: %s" % ", ".join(tagged))
	_press(&"feature")
	await _frames(2)
	var between: Rect2 = Rect2(PauseMenu.panels.left.get_global_rect().end.x, 0.0,
			PauseMenu.panels.right.get_global_rect().position.x
			- PauseMenu.panels.left.get_global_rect().end.x, get_viewport().get_visible_rect()
			.size.y)
	_expect(not PauseMenu.panels.centre.visible and PauseMenu.panels.right.visible
			and not stores.called_line.is_visible_in_tree()
			and stores.deeds.is_visible_in_tree() and between.size.x > 480.0,
			"the menu-view key leaves the centre out, so the leader is seen between the bag "
			+ "and what is done with the item: %.0f px of the world" % between.size.x)
	_press(&"feature")
	await _frames(2)
	_expect(PauseMenu.panels.centre.visible and stores.called_line.is_visible_in_tree(),
			"and puts it back")
	ring_row.pressed.emit()
	await _frames(2)
	_expect(stores.panel_shown() and stores.chosen() != null and PauseMenu.paging()
			and get_tree().paused, "pressing it opens the panel on the right, pausing the game")
	var order: Array[Character] = stores.bearers()
	_expect(stores.shown() == run.leader() and order.size() == 1 and order[0] == run.leader()
			and stores.reel.get_child_count() == 1,
			"for a ring the panel's reel shows the leader alone: nobody else has equipment")
	var squire: Character = run.member(&"aeron")
	_expect(squire.rings.is_empty() and squire.weapon == null
			and not run.wear_ring(squire, stores.chosen()) and squire.rings.is_empty(),
			"a companion wears nothing, and is refused a ring")
	var aeron: Character = run.leader()
	if aeron.rings.is_empty():
		aeron.wear(Item.of(load("res://items/library/hourglass_ring.tres") as Article))
		stores.refresh(run)
		await _frames(1)
	stores.show_bearer(aeron)
	await _frames(1)
	var wear: Button = _deed_named(stores, "Put On %s" % aeron.display_name)
	var shown_slots: Node = stores.deeds.get_node_or_null(^"Slots")
	_expect(wear != null and shown_slots != null
			and shown_slots.get_child_count() == Character.RING_SLOTS
			and shown_slots.get_index() < wear.get_index()
			and (shown_slots.get_child(0) as Button).focus_mode == Control.FOCUS_NONE
			and not (shown_slots.get_child(0) as Button).find_children("*", "PanelContainer",
			true, false).is_empty(),
			"the panel offers the ring to whoever is shown, their five ring slots over the "
			+ "button to look at, the ring they wear as its picture")
	var had: int = aeron.rings.size()
	wear.pressed.emit()
	await _frames(2)
	var slots: Node = stores.deeds.get_node_or_null(^"Slots")
	var cancel: Button = _deed_named(stores, "Cancel")
	var free_slot: Button = slots.get_child(had) as Button if slots != null else null
	_expect(stores._placing and cancel != null and free_slot != null and free_slot.has_focus()
			and free_slot.focus_mode == Control.FOCUS_ALL
			and _row_named(stores, "Ring of Might").focus_mode == Control.FOCUS_NONE
			and free_slot.get_node(free_slot.focus_neighbor_bottom) == cancel
			and aeron.rings.size() == had,
			"Put On asks which of the five slots: only they and the button, now Cancel, take "
			+ "the keys, the focus on the first free one")
	_press(&"cancel")
	await _frames(2)
	_expect(not stores._placing and stores.panel_shown() and aeron.rings.size() == had
			and _deed_named(stores, "Put On %s" % aeron.display_name) != null,
			"back gives the choosing up without leaving the panel")
	_deed_named(stores, "Put On %s" % aeron.display_name).pressed.emit()
	await _frames(2)
	(stores.deeds.get_node(^"Slots").get_child(had) as Button).pressed.emit()
	await _frames(2)
	_expect(aeron.rings.size() == had + 1 and aeron.rings.back().article == RING
			and not stores._placing,
			"and choosing an empty slot puts it on the leader beside the ring they wore")
	var worn: Button = _row_named(stores, "Ring of Might")
	_expect(worn != null and (worn.find_child("Called", true, false) as Label).text.contains(
			"worn by %s" % aeron.display_name)
			and _deed_named(stores, "Take Off %s" % aeron.display_name) != null,
			"it stays listed, saying who wears it, and the panel offers to take it off")
	var might: Item = aeron.rings.back()
	_deed_named(stores, "Take Off %s" % aeron.display_name).pressed.emit()
	await _frames(1)
	_expect(not aeron.rings.has(might) and run.inventory.holds(RING) > 0
			and stores.find_children("*", "DialogueBust", true, false).is_empty(),
			"and taking it off puts it back in the bag; no model stands in the panel")
	var first_worn: Item = aeron.rings[0] if not aeron.rings.is_empty() else null
	_deed_named(stores, "Put On %s" % aeron.display_name).pressed.emit()
	await _frames(2)
	(stores.deeds.get_node(^"Slots").get_child(0) as Button).pressed.emit()
	await _frames(2)
	_expect(first_worn != null and aeron.rings.size() == had and aeron.rings[0].article == RING
			and run.inventory.items.has(first_worn) and run.inventory.holds(RING) == 0,
			"choosing a slot a ring is in swaps them: the new one worn there, the old one back "
			+ "in the bag")
	run.wear_ring_at(aeron, first_worn, 0)
	stores.refresh(run)
	await _frames(1)
	PauseMenu.back()
	await _frames(1)
	_expect(not stores.panel_shown() and not get_tree().paused and PauseMenu.docking(),
			"back closes the panel onto the list, the world running again")
	stores.filter = InventoryTab.Filter.WEAPON
	stores.refresh(run)
	await _frames(1)
	var blade: Button = _row_named(stores, "Iron Sword")
	var sword: Item = run.leader().weapon
	var only_swords: bool = true
	for row: Node in stores.rows.get_children():
		only_swords = only_swords and row is Button \
				and ((row as Button).get_meta(&"item") as Item).slot() == Article.Slot.WEAPON
	_expect(blade != null and sword != null and blade.get_meta(&"item") == sword
			and only_swords and (blade.find_child("Called", true, false) as Label).text
			.contains("wielded by") and _world().player.weapon == sword.article
			and _world().player.body.holding(),
			"the Swords pocket lists the leader's sword alone, wielded, and it is in their hand "
			+ "out in the world")
	stores.filter = InventoryTab.Filter.ALL
	stores.refresh(run)
	await _frames(1)
	stores.choose(sword, run.leader())
	await _frames(1)
	_deed_named(stores, "Put Away").pressed.emit()
	await _frames(2)
	_expect(run.leader().weapon == null and run.inventory.items.has(sword)
			and _world().player.weapon == null and not _world().player.body.holding(),
			"Put Away sends it to the bag and empties the hand")
	stores.choose(sword, null)
	await _frames(1)
	_deed_named(stores, "Wield").pressed.emit()
	await _frames(2)
	_expect(run.leader().weapon == sword and not run.inventory.items.has(sword)
			and _world().player.body.holding(), "and Wield takes it up again")
	stores.filter = InventoryTab.Filter.CONSUMABLE
	var trev: Character = run.member(&"sharona")
	trev.life_lost = 20
	stores.refresh(run)
	await _frames(1)
	var held: int = run.inventory.holds(POTION)
	stores.choose(_row_named(stores, "Life Potion").get_meta(&"item") as Item, null)
	await _frames(1)
	var everyone: Array[Character] = stores.bearers()
	_expect(everyone.size() == run.roster.size() and everyone[0] == run.leader(),
			"for a potion the reel turns through everyone, the party first")
	stores.show_bearer(trev)
	await _frames(1)
	var sip: Button = _deed_named(stores, "Use on Sharona")
	sip.grab_focus()
	await _frames(1)
	_press(&"ui_accept")
	await _frames(2)
	var kept: Control = get_viewport().gui_get_focus_owner()
	_expect(kept != null and stores.is_ancestor_of(kept),
			"E on a button the panel rebuilds keeps the focus in the page: %s" % kept)
	_expect(trev.life_lost == 4 and run.inventory.holds(POTION) == held - 1,
			"a potion mends Sharona: %d Life still lost" % trev.life_lost)
	var chief: Character = run.leader()
	run.inventory.earn(SkillTree.cost_of(0))
	var before: int = run.inventory.currency
	var bought: bool = run.buy_node(&"dream/strength")
	stores.show_bearer(trev)
	stores.choose(_row_named(stores, "Tonic of Rebirth").get_meta(&"item") as Item, null)
	await _frames(1)
	_expect(bought and chief.level == 1 and run.inventory.currency == before
			- SkillTree.cost_of(0) and stores.bearers() == [chief] and stores.shown() == chief,
			"the Tonic of Rebirth is the leader's alone, who has the tree: the reel turns to "
			+ "them")
	_deed_named(stores, "Drink").pressed.emit()
	await _frames(1)
	var choices: PackedStringArray = []
	for button: Node in stores.deeds.find_children("*", "Button", true, false):
		choices.append((button as Button).text)
	_expect(choices.has("Drink the Tonic") and choices.has("Back"),
			"drinking the Tonic asks to be sure: %s" % choices)
	_deed_named(stores, "Drink the Tonic").pressed.emit()
	await _frames(1)
	_expect(chief.taken.is_empty() and chief.level == 0 and run.inventory.currency == before
			and run.inventory.holds(TONIC) == 0 and not stores.panel_shown(),
			"and the leader gives every node back and has the Sora it cost again, the tonic "
			+ "spent and its panel closed")
	stores.filter = InventoryTab.Filter.ALL
	PauseMenu.back()
	await _frames(1)
	pass

# That the seven pockets, wider than the left panel's column, keep to it and scroll between their
# keys, each one chosen standing whole in sight: the last, then the first again.
func _check_pockets_room(stores: InventoryTab, run: SaveData) -> void:
	var room: float = stores.kept.offset_right - stores.kept.offset_left
	var seen: PackedStringArray = []
	var cut: PackedStringArray = []
	for pocket: InventoryTab.Filter in [InventoryTab.Filter.KEY, InventoryTab.Filter.ALL]:
		stores.filter = pocket
		stores.refresh(run)
		await _frames(3)
		var sight: Rect2 = stores.pockets.get_global_rect().grow(0.5)
		if sight.encloses((stores.strip.get_child(pocket) as Control).get_global_rect()):
			seen.append(InventoryTab.FILTER_NAMES[pocket])
		for mark: Node in stores.strip.get_children():
			var drawn: Control = mark as Control
			if drawn.modulate.a > 0.0 and not sight.encloses(drawn.get_global_rect()):
				cut.append(drawn.name)
	_expect(is_equal_approx(stores.kept.size.x, room)
			and is_equal_approx(stores.column_wide(), room)
			and seen == PackedStringArray(["Key", "All"]) and cut.is_empty(),
			"the pockets keep to the panel's column (%.0f of %.0f), scrolling between their keys "
			% [stores.kept.size.x, room] + "(%.0f of them in %.0f) with the one chosen whole in "
			% [stores.strip.size.x, stores.pockets.size.x] + "sight, none drawn cut: %s %s"
			% [seen, cut])
	pass

# That the map draws its marks and that pins are set, lifted and kept by the run.
func _check_map(run: SaveData) -> void:
	PauseMenu.open_page(&"map")
	await _frames(2)
	var atlas: MapTab = PauseMenu._find(&"map") as MapTab
	var shapes: Array[MapMark.Mark] = []
	for one: MapMark in atlas.map.marks if atlas != null else []:
		shapes.append(one.shape)
	var party: MapMark = atlas.map.marks[1] if atlas != null else null
	var tip: Vector2 = atlas.map.mark_outline(party, Vector2.ZERO)[0] if party != null \
			else Vector2.ZERO
	var facing: Vector2 = party.way().rotated(deg_to_rad(atlas.map.view.turn)) if party != null \
			else Vector2.ZERO
	_expect(atlas != null and shapes == [MapMark.Mark.STAR, MapMark.Mark.ARROW]
			and is_equal_approx(party.heading, run.world_heading) and tip.normalized()
			.is_equal_approx(facing.normalized()),
			"the Map page marks the tower with a star and the party with an arrow pointing the "
			+ "way the leader faces, with no names: heading %.2f" % run.world_heading)
	var hints: PackedStringArray = []
	for part: Node in atlas.keys.find_children("*", "Label", true, false):
		hints.append((part as Label).text)
	var rows: Array[Node] = atlas.find_children("*", "Button", true, false)
	_expect(atlas.map.pinning and not atlas.marking()
			and rows.size() == 1 and (rows[0].get_node("Called") as Label).text == "The Tower"
			and " ".join(hints).contains("places pins") and " ".join(hints).contains("zoom")
			and (Settings.pad_active or " ".join(hints).contains("Scroll Wheel")),
			"and names its keys down its left panel, the wheel for zooming, its only button the "
			+ "row of the one site known to rest at, the Tower: %s" % " ".join(hints))
	await _check_map_sites(atlas, run)
	run.map_pins.clear()
	atlas.map.marked.emit(Vector2(24.0, -16.0))
	await _frames(1)
	_expect(run.map_pins.size() == 1 and atlas.map.pins.size() == 1,
			"a pin is set on the sands and kept by the journey")
	_expect(atlas.map.near_pin(atlas.map.to_pixels(Vector2(24.0, -16.0))) == 0,
			"and can be found again where it was put")
	atlas.map.cleared.emit(0)
	await _frames(1)
	_expect(run.map_pins.is_empty(), "clicking a pin lifts it")
	atlas.map.marked.emit(Vector2(8.0, 8.0))
	atlas.map.marked.emit(Vector2(-8.0, 8.0))
	await _frames(1)
	_expect(run.map_pins.size() == 2, "two pins stand")
	var made: SaveEntry = SaveManager.save(run, SaveEntry.Kind.MANUAL, "Probe")
	var kept: SaveData = SaveManager.load_save(made.path) if made != null else null
	_expect(kept != null and kept.map_pins.size() == 2, "and the save carries them home")
	if made != null:
		SaveManager.delete(made.path)
	_press(&"map_clear")
	await _frames(1)
	_expect(run.map_pins.is_empty(), "and one key lifts them all")
	await _check_map_hand(atlas, run)
	pass

# That a site found to rest at is listed on the Map under the Tower and marked on the sheet
# as a dot; that a row coming into focus by a key centres the sheet on its site; that a row
# pressed asks to travel there, back taking the question down; and that while a fight is on
# it is refused, with a line saying so.
func _check_map_sites(atlas: MapTab, run: SaveData) -> void:
	run.find_site(&"canyon_mouth")
	atlas.refresh(run)
	atlas.take_focus()
	await _frames(1)
	var site: RestSite = null
	for node: Node in get_tree().get_nodes_in_group(RestSite.GROUP):
		if (node as RestSite).key == &"canyon_mouth":
			site = node as RestSite
	var named: PackedStringArray = []
	for row: Node in atlas.sites.get_children():
		named.append((row.get_node("Called") as Label).text)
	var dots: int = 0
	for one: MapMark in atlas.map.marks:
		if one.shape == MapMark.Mark.DOT and site != null and one.at.is_equal_approx(site.spot()):
			dots += 1
	var first: bool = atlas.sites.get_child(0).has_focus()
	var whole: float = atlas.map.view.zoom
	_expect(site != null and named == PackedStringArray(["The Tower", "Canyon Mouth"])
			and dots == 1 and first and is_equal_approx(whole, 1.0),
			"a site found is listed under the Tower and marked on the sheet as a dot, the "
			+ "focus on the first row and the sheet left whole: %s" % ", ".join(named))
	_press(&"ui_down")
	await _frames(1)
	_expect(atlas.sites.get_child(1).has_focus() and site != null
			and atlas.map.view.centre.is_equal_approx(site.spot())
			and atlas.map.view.zoom >= MapTab.SITE_ZOOM,
			"a row brought into focus by a key centres the sheet on its site: x%.1f"
			% atlas.map.view.zoom)
	_press(&"ui_accept")
	await _frames(1)
	var asked: bool = PauseMenu.confirm.visible \
			and PauseMenu.confirm.question.text == "Travel to Canyon Mouth?"
	_press(&"cancel")
	await _frames(1)
	_expect(asked and not PauseMenu.confirm.visible and PauseMenu.paging()
			and GameState.save_data == run,
			"pressed, it asks to travel there, and back takes the question down")
	var world: Overworld = get_tree().current_scene as Overworld
	world.aggro.on = true
	atlas.ask_travel(1)
	await _frames(1)
	_expect(not PauseMenu.confirm.visible and PauseMenu.toast.visible
			and PauseMenu.toast_words.text == "Not while something is after the party.",
			"while a fight is on, travel is refused, with a line saying so")
	world.aggro.on = false
	run.sites_found.clear()
	atlas.refresh(run)
	atlas.map.reset_view()
	pass

# That the pause map zooms round the pointer, is dragged like an image program's hand tool
# without setting a pin, and still takes a pin on a click that does not drag.
func _check_map_hand(atlas: MapTab, run: SaveData) -> void:
	var map: WorldMap = atlas.map
	var spot: Vector2 = map.size * Vector2(0.3, 0.6)
	var under: Vector2 = map.place_of(spot)
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = spot
	for index: int in range(4):
		map._gui_input(wheel)
	_expect(map.view.zoom > 2.0 and map.place_of(spot).distance_to(under) < 1.0,
			"the wheel zooms in round the pointer, the sands under it staying put: x%.1f, %.1f m"
			% [map.view.zoom, map.place_of(spot).distance_to(under)])
	var before: Vector2 = map.view.centre
	map._gui_input(_button(MOUSE_BUTTON_LEFT, true, spot))
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	for index: int in range(5):
		drag.position = spot + Vector2(12.0 * (index + 1), 0.0)
		drag.relative = Vector2(12.0, 0.0)
		map._gui_input(drag)
	map._gui_input(_button(MOUSE_BUTTON_LEFT, false, drag.position))
	await _frames(1)
	_expect(map.view.centre.distance_to(before) > 5.0 and run.map_pins.is_empty(),
			"a drag slides the map like the hand tool, and sets no pin: %.0f m"
			% map.view.centre.distance_to(before))
	map._gui_input(_button(MOUSE_BUTTON_LEFT, true, spot))
	map._gui_input(_button(MOUSE_BUTTON_LEFT, false, spot))
	await _frames(1)
	_expect(run.map_pins.is_empty(), "a click out of marker mode sets nothing")
	_press(&"feature")
	await _frames(1)
	map._gui_input(_button(MOUSE_BUTTON_LEFT, true, spot))
	map._gui_input(_button(MOUSE_BUTTON_LEFT, false, spot))
	await _frames(1)
	_expect(atlas.marking() and run.map_pins.size() == 1
			and run.map_pins[0].distance_to(map.place_of(spot)) < 1.0,
			"in marker mode, which its key turns on, a click that does not drag sets a pin")
	_press(&"cancel")
	await _frames(1)
	_expect(not atlas.marking() and PauseMenu.paging(), "and back leaves marker mode first")
	var zoomed: float = map.view.zoom
	_press(&"tab_left")
	await _frames(1)
	_expect(map.view.zoom < zoomed, "the left trigger zooms out: x%.1f to x%.1f"
			% [zoomed, map.view.zoom])
	_press(&"map_whole")
	await _frames(1)
	_expect(is_equal_approx(map.view.zoom, 1.0), "and one key shows the whole map again")
	run.map_pins.clear()
	pass

# That the Skills page stands the tree between its panels, on none of its own: the whole tree
# and the names round it fit the room at first, the wheel zooms round the pointer and a drag
# slides it without taking a node, the keys walk it with the node in focus kept in sight, a
# click that does not drag buys the node under it, and the list of what is held stands on the
# right panel when its key asks for it, the tree keeping to the room that leaves.
func _check_skills(run: SaveData) -> void:
	var chief: Character = run.leader()
	var purse: int = run.inventory.currency
	var nodes: Array[StringName] = chief.taken.duplicate()
	run.inventory.currency += 2000
	PauseMenu.open_page(&"skills")
	await _frames(3)
	var page: SkillsTab = PauseMenu.current() as SkillsTab
	var chart: SkillChart = page.chart
	var left: Rect2 = PauseMenu.panels.left.get_global_rect()
	_expect(page != null and get_tree().paused and PauseMenu.heading.text == "Skills"
			and not PauseMenu.panels.right.visible and not PauseMenu.panels.centre.visible
			and not page.list.is_visible_in_tree() and chart.has_focus()
			and chart.get_global_rect().position.x >= left.end.x and _tree_fits(chart),
			"the Skills page stands the whole tree beside its left panel, on no panel of its "
			+ "own, its names inside the room: %s" % chart.get_global_rect())
	var spot: Vector2 = chart.size * Vector2(0.4, 0.6)
	var under: Vector2 = chart.view.place_of(spot)
	var wheel: InputEventMouseButton = _button(MOUSE_BUTTON_WHEEL_UP, true, spot)
	for index: int in range(3):
		chart._gui_input(wheel)
	_expect(chart.view.zoom > 1.5 and chart.view.place_of(spot).distance_to(under) < 0.01,
			"the wheel zooms the tree in round the pointer: x%.1f" % chart.view.zoom)
	var before: Vector2 = chart.view.centre
	chart._gui_input(_button(MOUSE_BUTTON_LEFT, true, spot))
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	for index: int in range(5):
		drag.position = spot + Vector2(12.0 * (index + 1), 0.0)
		drag.relative = Vector2(12.0, 0.0)
		chart._gui_input(drag)
	chart._gui_input(_button(MOUSE_BUTTON_LEFT, false, drag.position))
	await _frames(1)
	_expect(chart.view.centre.distance_to(before) > 0.01 and chief.taken == nodes,
			"a drag slides the tree as it slides the map, and takes no node")
	_press(&"tab_right")
	await _frames(1)
	var seen: bool = true
	var walked: int = 0
	for step: int in range(8):
		var from: StringName = chart.focus_key
		_press(&"ui_up" if step < 5 else &"ui_right")
		await _frames(1)
		walked += 1 if chart.focus_key != from else 0
		seen = seen and Rect2(Vector2.ZERO, chart.size).has_point(
				chart.point_of(chart.focus_key))
	_expect(walked >= 5 and seen and chart.view.zoom > 2.5,
			"the trigger zooms on the node in focus, and the view follows the focus as the "
			+ "arrows walk the tree: %d steps at x%.1f" % [walked, chart.view.zoom])
	_press(&"map_whole")
	await _frames(1)
	_expect(is_equal_approx(chart.view.zoom, 1.0) and chart.view.centre.length() < 0.001
			and _tree_fits(chart), "and one key shows the whole tree again")
	var next: StringName = &""
	for key: StringName in SkillTree.tree().nodes:
		if next.is_empty() and SkillTree.may_take(chief, key):
			next = key
	var cost: int = run.node_cost()
	var held: int = run.inventory.currency
	chart._gui_input(_button(MOUSE_BUTTON_LEFT, true, chart.point_of(next)))
	chart._gui_input(_button(MOUSE_BUTTON_LEFT, false, chart.point_of(next)))
	await _frames(1)
	_expect(chief.taken.has(next) and run.inventory.currency == held - cost
			and page.state.text == "Taken." and chart.focus_key == next,
			"a click that does not drag buys the node under it: %s for %d Sora" % [next, cost])
	var skill: Skill = null
	for key: StringName in _way_to_skill(chief):
		run.buy_node(key)
		skill = SkillTree.node(key).skill
	page.refresh(run)
	_press(&"feature")
	await _frames(3)
	var right: Rect2 = PauseMenu.panels.right.get_global_rect()
	var lines: PackedStringArray = []
	for line: Node in page.active.get_children():
		if line is Label:
			lines.append((line as Label).text)
	_expect(PauseMenu.panels.right.visible and page.list.is_visible_in_tree()
			and right.encloses(page.list.get_global_rect())
			and chart.get_global_rect().end.x <= right.position.x and _tree_fits(chart)
			and skill != null and lines.has(skill.display_name) and lines.has(skill.blurb)
			and " ".join(lines).contains("+"),
			"its key puts the list of what is held on the right panel, the Attributes and "
			+ "each skill with what it does, the tree whole in the room left: %s" % [lines])
	_press(&"feature")
	await _frames(2)
	_expect(not PauseMenu.panels.right.visible and not page.list.is_visible_in_tree()
			and chart.get_global_rect().end.x > right.position.x,
			"and the same key leaves the list out again, the tree taking its room")
	run.rebirth()
	for key: StringName in nodes:
		chief.take_node(key)
	run.match_levels()
	run.inventory.currency = purse
	PauseMenu.back()
	await _frames(2)
	pass

# Whether every node of the tree, and every name round it, stands inside the chart.
func _tree_fits(chart: SkillChart) -> bool:
	var room: Rect2 = Rect2(Vector2.ZERO, chart.size).grow(1.0)
	for key: StringName in SkillTree.tree().nodes:
		if not room.has_point(chart.point_of(key)):
			return false
	for child: Node in chart.get_children():
		if child is Label and (child as Label).visible \
				and not room.encloses((child as Label).get_rect()):
			return false
	return true

# The nodes to buy, in order, from what a Character holds to the nearest skill of the tree.
func _way_to_skill(one: Character) -> Array[StringName]:
	var tree: SkillTree = SkillTree.tree()
	var came: Dictionary[StringName, StringName] = {}
	var edge: Array[StringName] = []
	for held: SkillNode in SkillTree.held_by(one):
		came[held.key] = &""
		edge.append(held.key)
	while not edge.is_empty():
		var key: StringName = edge.pop_front()
		if tree.nodes[key].kind == SkillNode.Kind.SKILL and not came[key].is_empty():
			var way: Array[StringName] = []
			while not came[key].is_empty():
				way.push_front(key)
				key = came[key]
			return way
		for next: StringName in tree.nodes[key].links:
			if not came.has(next):
				came[next] = key
				edge.append(next)
	return []

# A mouse button event at a point of a control.
func _button(index: MouseButton, down: bool, at: Vector2) -> InputEventMouseButton:
	var made: InputEventMouseButton = InputEventMouseButton.new()
	made.button_index = index
	made.pressed = down
	made.position = at
	return made

# That the Saves pocket saves the live journey anew and deletes a save on a yes, that the tab row
# is a row the focus walks, and that the settings pages work.
func _check_system() -> void:
	var chosen: Dictionary[StringName, int] = Settings.graphics.duplicate()
	Settings.set_quality(Graphics.Tier.ULTRA)
	PauseMenu.open_page(&"system")
	await _frames(1)
	var system: SystemTab = PauseMenu._find(&"system") as SystemTab
	var named: PackedStringArray = []
	for pip: Node in system.strip.get_children():
		if pip is Button:
			named.append((pip as Button).text)
	print("system pockets ", named)
	_expect(system.strip.count() == 5 and named[0] == "Saves" and named[-1] == "Accessibility"
			and not named.has("Leave"),
			"System keeps a pocket for each thing, quitting no longer among them: %s" % named)
	var page_rule: Hairline = PauseMenu.page_rule
	var left_pane: Rect2 = PauseMenu.panels.left.get_global_rect()
	_expect(is_equal_approx(page_rule.size.x, Layout.SIDE_WIDE - Layout.INSET * 2.0)
			and is_equal_approx(page_rule.global_position.x, left_pane.position.x
			+ Layout.INSET) and left_pane.encloses(page_rule.get_global_rect())
			and left_pane.encloses(system.dreamer.get_global_rect())
			and PauseMenu.panels.view == PanelLayout.View.WIDE
			and PauseMenu.panels.centre.get_global_rect().encloses(
			system.strip.get_global_rect())
			and system.dreamer.text == GameState.save_data.leader().display_name,
			"the page stands on the left panel, its name over a rule as wide as its column "
			+ "and the journey in play under it, and on one wide panel, its pockets: %.0f "
			% page_rule.size.x + "from %.0f" % page_rule.global_position.x)
	await _check_saves(system)
	await _check_tab_row(system)
	system.cycle(2)
	await _frames(1)
	var looks: LooksPage = system.strip.current() as LooksPage
	_expect(looks != null and looks.visible
			and looks.pickers.size() == Graphics.OPTIONS.size()
			and looks.quality.selected == Graphics.Tier.ULTRA,
			"the Graphics pocket holds a picker for every graphics option, %d of them"
			% Graphics.OPTIONS.size())
	var sky: GameEnvironment = _vista()
	_expect(sky != null and sky.environment.ssao_enabled,
			"the world wears ambient occlusion at Ultra")
	var creases: OptionButton = looks.pickers[&"ambient_occlusion"]
	creases.item_selected.emit(0)
	await _frames(2)
	_expect(Settings.option(&"ambient_occlusion") == 0 and sky != null
			and not sky.environment.ssao_enabled
			and looks.quality.selected == Graphics.Tier.CUSTOM,
			"turning it off reaches the world environment at once, and the quality reads Custom")
	creases.item_selected.emit(Graphics.PRESETS[&"ambient_occlusion"][Graphics.Tier.ULTRA])
	await _frames(2)
	_expect(sky.environment.ssao_enabled and Settings.quality() == Graphics.Tier.ULTRA,
			"and put back, it is Ultra again")
	looks.pickers[&"shadows"].focus_entered.emit()
	_expect(looks.note.text == Graphics.NOTES[&"shadows"],
			"the option in hand has what it does written under the pickers")
	looks.whole.set_pressed_no_signal(true)
	looks.whole.grab_focus()
	await _frames(1)
	var lit: bool = looks.whole.theme_type_variation == &"SwitchLit" \
			and looks.whole.get_theme_color(&"font_pressed_color") == Palette.INK
	looks.quality.grab_focus()
	await _frames(1)
	_expect(lit and looks.whole.theme_type_variation == &"",
			"a switch that is on inks its words for the sand while it holds the focus, and lets "
			+ "go after: never white on white")
	var windowed: bool = Settings.fullscreen
	_press(&"ui_toggle_fullscreen")
	await _frames(1)
	var flipped: bool = Settings.fullscreen != windowed and get_tree().paused
	_press(&"ui_toggle_fullscreen")
	await _frames(1)
	_expect(flipped and Settings.fullscreen == windowed
			and not ProjectSettings.get_setting(
				"display/window/size/enable_toggle_fullscreen_shortcut", true),
			"the platform's fullscreen key (Alt+Enter) goes through the saved setting, under the "
			+ "pause menu too, and the engine's own handler is off")
	looks.whole.set_pressed_no_signal(Settings.fullscreen)
	var row_end: Control = looks.sizes
	if looks.sizes.disabled:
		row_end = looks.whole
	_expect((looks.sizes.disabled
			or looks.whole.get_node(looks.whole.focus_neighbor_right) == looks.sizes)
			and row_end.get_node(row_end.focus_neighbor_right) == looks.quality
			and looks.whole.get_node(looks.whole.focus_neighbor_bottom) == looks.quality,
			"right walks along the head of the Graphics page and reaches Quality only after its "
			+ "last control; down from any of them goes to Quality")
	looks.quality.item_selected.emit(Graphics.Tier.LOW)
	await _frames(2)
	_expect(looks.quality.item_count == Graphics.TIERS.size()
			and Settings.quality() == Graphics.Tier.LOW
			and not sky.environment.volumetric_fog_enabled and sky.environment.fog_enabled
			and get_viewport().screen_space_aa == Viewport.SCREEN_SPACE_AA_FXAA
			and looks.pickers[&"smoothing"].selected == Graphics.Smoothing.FXAA
			and sky.lamp.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			and not ProjectSettings.get_setting(GameEnvironment.CONTACT_SHADOWS)
			and Settings.draw_reach() < 1.0,
			"the Quality picker sets Low: fewer lines, no moonlight in the air, the cheapest "
			+ "antialiasing, shorter shadows and no contact shadows, less drawn")
	looks.quality.item_selected.emit(Graphics.Tier.HIGH)
	await _frames(2)
	_expect(Settings.quality() == Graphics.Tier.HIGH and sky.environment.volumetric_fog_enabled
			and get_viewport().screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA
			and not sky.environment.sdfgi_enabled
			and sky.lamp.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			and Settings.draw_reach() == 1.0, "and High brings them back")
	var touching: bool = ProjectSettings.get_setting(GameEnvironment.CONTACT_SHADOWS)
	Settings.set_option(&"shadows", 0)
	await _frames(1)
	_expect(touching and sky.lamp.shadow_contact_shadows_allow
			and sky.lamp.shadow_contact_shadows_blur == 0.0
			and not ProjectSettings.get_setting(GameEnvironment.CONTACT_SHADOWS),
			"High draws the moon's contact shadows (Godot 4.8), steady (no noise to crawl "
			+ "without a temporal pass), and they go with the moon's shadows")
	looks.quality.item_selected.emit(Graphics.Tier.HIGH)
	await _frames(2)
	var reach: float = sky.lamp.directional_shadow_max_distance
	looks.quality.item_selected.emit(Graphics.Tier.ULTRA)
	await _frames(2)
	_expect(sky.environment.sdfgi_enabled and sky.environment.ssil_enabled
			and sky.environment.ssr_enabled and sky.environment.ssao_enabled
			and sky.lamp.directional_shadow_max_distance >= reach
			and get_viewport().anisotropic_filtering_level == Viewport.ANISOTROPY_16X,
			"Ultra turns on the engine's heaviest lighting, each an option of its own: light "
			+ "bounced off the world and between near things, and reflections")
	var edges: OptionButton = looks.pickers[&"smoothing"]
	var temporal: bool = false
	for index: int in range(edges.item_count):
		temporal = temporal or edges.get_item_text(index).contains("TAA")
	edges.item_selected.emit(Graphics.Smoothing.MSAA_4)
	await _frames(2)
	_expect(edges.item_count == Graphics.Smoothing.size() and not temporal
			and get_viewport().msaa_3d == Viewport.MSAA_4X
			and get_viewport().screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED
			and not get_viewport().use_taa,
			"the Antialiasing picker sets how edges are smoothed on its own, and offers "
			+ "nothing that works over time: the stars never shimmer")
	looks.pickers[&"shadows"].item_selected.emit(0)
	looks.pickers[&"haze"].item_selected.emit(Graphics.Haze.OFF)
	looks.pickers[&"frame_cap"].item_selected.emit(2)
	await _frames(2)
	_expect(not sky.lamp.shadow_enabled and not sky.environment.fog_enabled
			and not sky.environment.volumetric_fog_enabled
			and Engine.max_fps == Graphics.CAPS[2],
			"shadows and fog turn off outright, and the frame rate takes a limit")
	_expect(looks.pickers[&"upscaling"].item_count == Graphics.offered(&"upscaling").size()
			and (Graphics.metal()
			or looks.pickers[&"upscaling"].item_count == Graphics.Upscaling.METALFX),
			"an upscaler this machine's renderer lacks is not offered")
	Settings._read_graphics({"quality": Graphics.Tier.ULTRA, "antialiasing": 6, "bloom": false})
	_expect(Settings.option(&"smoothing") == Graphics.Smoothing.SMAA
			and Settings.quality() == Graphics.Tier.ULTRA and Settings.option(&"bloom") == 0
			and Settings.option(&"vsync") == Graphics.TASTES[&"vsync"],
			"an older settings file keeps its tier and its tastes, its temporal antialiasing "
			+ "become SMAA")
	Settings._read_graphics({"quality": Graphics.Tier.HIGH, "shadows": false, "haze": true,
			"ambient_occlusion": true, "reflections": false})
	_expect(Settings.option(&"shadows") == 0
			and Settings.option(&"haze") == Graphics.Haze.VOLUMETRIC
			and Settings.option(&"ambient_occlusion")
			== Graphics.PRESETS[&"ambient_occlusion"][Graphics.Tier.ULTRA]
			and Settings.option(&"reflections") == 0 and Settings.option(&"global_light") == 0,
			"and the effects it had switched by hand: off is off, on stands where a tier puts it")
	Settings._read_graphics({"graphics": {"shadows": 99, "resolution": 2.0}})
	_expect(Settings.option(&"shadows") == Graphics.CHOICES[&"shadows"].size() - 1
			and Settings.option(&"resolution") == 2
			and Settings.quality() == Graphics.Tier.CUSTOM,
			"and a stored choice an option does not offer is held to the nearest it does")
	Settings.graphics = chosen.duplicate()
	Settings.set_quality(Graphics.Tier.ULTRA)
	_expect(sky.compositor == null or sky.compositor.compositor_effects.is_empty(),
			"and nothing is painted over the world: the picture is the renderer's own")
	system.cycle(1)
	await _frames(1)
	var binds: KeysPage = system.strip.current() as KeysPage
	var scroll: ScrollContainer = binds.rows.get_parent() as ScrollContainer if binds != null \
			else null
	var last: Button = binds._pips[Settings.BINDABLE[-1]] if binds != null else null
	_expect(binds != null and scroll.follow_focus
			and last.get_node(last.focus_neighbor_bottom) == binds.reset
			and binds.reset.get_node(binds.reset.focus_neighbor_top) == last,
			"the next pocket holds the key mapping, whose list down walks every row, its scroll "
			+ "following, before it reaches the restore button")
	var space: InputEventKey = InputEventKey.new()
	space.physical_keycode = KEY_SPACE
	_expect(Settings.overlap_of(&"move_up") == Settings.Overlap.NONE,
			"a key nothing else is on stands alone")
	Settings.rebind(&"tab_right", space)
	binds.repaint()
	_expect(Settings.overlap_of(&"jump") == Settings.Overlap.SHARED
			and Settings.overlap_of(&"tab_right") == Settings.Overlap.SHARED
			and binds._pips[&"jump"].theme_type_variation == &"Shared"
			and binds.note.text == KeysPage.SHARED_NOTE,
			"a key two actions share in different places (Space jumping in the world and "
			+ "turning a menu's pockets) is marked yellow, and the note says it is no fault")
	Settings.reset_bindings()
	Settings.rebind(&"move_up", space)
	binds.repaint()
	_expect(Settings.overlap_of(&"move_up") == Settings.Overlap.CONFLICT
			and Settings.overlap_of(&"jump") == Settings.Overlap.CONFLICT
			and binds._pips[&"move_up"].theme_type_variation == &"Warned"
			and binds._pips[&"jump"].theme_type_variation == &"Warned"
			and binds.note.text == KeysPage.CLASH_NOTE,
			"walking up put on Space, where jumping is, turns both red: the same key in the "
			+ "same place")
	Settings.reset_bindings()
	binds.repaint()
	system.cycle(1)
	await _frames(1)
	await _check_access(system.strip.current() as AccessPage)
	system.cycle(-4)
	await _frames(1)
	PauseMenu.open_settings()
	await _frames(2)
	var panel: SettingsWindow = PauseMenu.settings_window
	_expect(panel.visible and panel.strip.count() == 4
			and panel.get_global_rect().size.is_equal_approx(get_viewport().get_visible_rect().size)
			and panel.strip.alignment == BoxContainer.ALIGNMENT_CENTER
			and panel.strip.current_pip().has_focus()
			and (panel.get_node(^"Heading") as Label).theme_type_variation == &"Display",
			"the title's settings are a whole page laid out as System is, holding the same four "
			+ "pages, the focus on its tab")
	panel.cycle(1)
	await _frames(1)
	_expect(panel.strip.current() is LooksPage, "and turns them the same way")
	_press(&"cancel")
	await _frames(2)
	_expect(not panel.visible, "and back closes it again")
	pass

# That the Saves pocket opens on the live journey with a new save heading its list, saves the
# journey anew under its Dreamer with where the party stands, and deletes a save only on a yes.
func _check_saves(system: SystemTab) -> void:
	var browser: SaveBrowser = system.saves.browser
	var fresh: Button = browser.save_rows.get_child(0) as Button \
			if browser.save_rows.get_child_count() > 0 else null
	_expect(fresh != null and fresh.text == "New Save" and not fresh.disabled
			and system.strip.current_pip().has_focus() and system.strip.pocket == 0,
			"System opens with the focus on the Saves tab, the live journey's list under it, a "
			+ "new save heading it")
	if fresh == null:
		return
	_press(&"ui_down")
	await _frames(2)
	_expect(fresh.has_focus(), "down from the tab lands on the new save")
	fresh.pressed.emit()
	await _frames(1)
	var journey: String = GameState.save_data.journey
	var listed: Array[SaveEntry] = SaveManager.entries(journey)
	_expect(not journey.is_empty() and listed.size() == 1
			and browser.save_rows.get_child_count() == 2 and browser.note.text == "Saved."
			and browser._journey_pips.has(journey),
			"and saves the journey anew, listing it under its Dreamer: %d saved" % listed.size())
	var row: Button = browser.save_rows.get_child(1) as Button
	var called: Label = row.find_child("Line0", true, false) as Label
	_expect(row.has_focus() and called.text.begins_with("Save")
			and not listed[0].place.is_empty() and called.text.contains(listed[0].place),
			"the new save takes the focus, named with where the party stands: %s" % called.text)
	var run: SaveData = GameState.save_data
	_expect(browser.masthead.visible and browser.place.text == listed[0].place
			and browser.leader_line.words == run.leader().display_name
			and browser.leader_line.style == &"Signature"
			and browser.standing.text == "Level %d    %s" % [run.leader().level,
			Widgets.time_played(listed[0].play_time)]
			and not PauseMenu.veil.visible,
			"the journey is named over its saves the way the overlay names it, where it stands, "
			+ "its Dreamer and how far it has come, the world unveiled behind the panels: %s, "
			% browser.place.text + "%s, %s" % [browser.leader_line.words, browser.standing.text])
	browser._delete_focused()
	await _frames(1)
	_expect(browser.confirm.visible and browser.confirm.refuse.has_focus(),
			"the delete key asks first, the focus on keeping it")
	browser.confirm.agree.pressed.emit()
	await _frames(1)
	_expect(SaveManager.entries(journey).is_empty() and browser.save_rows.get_child_count() == 1,
			"and deletes the save on a yes")
	pass

# That the System page's tabs are a row like any other: stepping up out of a page lands on the
# page's own tab wherever the step came from, and moving along the row turns the pages.
func _check_tab_row(system: SystemTab) -> void:
	system.saves.browser.take_focus()
	await _frames(1)
	_press(&"ui_up")
	await _frames(2)
	_expect(system.strip.pocket == 0 and system.strip.current_pip().has_focus(),
			"up from the top of the Saves list lands on its tab")
	_press(&"ui_down")
	await _frames(2)
	var into: Control = get_viewport().gui_get_focus_owner()
	_expect(into != null and system.saves.is_ancestor_of(into),
			"and down goes back into the page")
	system.strip._pips[3].grab_focus()
	await _frames(2)
	_expect(system.strip.pocket == 0 and system.strip.current_pip().has_focus(),
			"stepping up out of a page lands on its own tab, wherever the step came from")
	system.strip._pips[1].grab_focus()
	await _frames(2)
	var first_cap: Label = system.strip.get_child(0) as Label
	var last_cap: Label = system.strip.get_child(system.strip.get_child_count() - 1) as Label
	_expect(system.strip.pocket == 1 and system.strip.holds_focus()
			and system.strip.current().key == &"sound"
			and system.strip.alignment == BoxContainer.ALIGNMENT_CENTER and first_cap != null
			and first_cap.text == Settings.hint_for(&"ui_left") and last_cap != null
			and last_cap.text == Settings.hint_for(&"ui_right") and not system.hint.text.is_empty(),
			"and moving along the row turns the pages as it goes, the row centred between its "
			+ "keys on their pills: %s" % system.hint.text)
	system.strip.turn_to(0)
	system.saves.browser.take_focus()
	await _frames(1)
	pass

# That the Accessibility page holds the language, lays a colour vision correction over the whole
# screen and takes it away, and works its switches.
func _check_access(access: AccessPage) -> void:
	var spoken: String = Settings.language
	Settings.set_language("xx")
	_expect(access != null and access.language.item_count == Settings.languages().size()
			and access.language.get_item_text(0) == "English" and Settings.language == spoken
			and spoken == Settings.LANGUAGE_DEFAULT,
			"then Accessibility, with the language, English until a translation is added, a "
			+ "language without one refused")
	if access == null:
		return
	var heads: PackedStringArray = []
	var names: PackedStringArray = []
	for part: Node in access.get_node(^"Frame").get_children():
		if names.has(part.name):
			names.append("twice: %s" % part.name)
		names.append(part.name)
		if part is SectionHead:
			heads.append((part as SectionHead).shown())
	_expect(heads == PackedStringArray(["Seeing", "Motion and Control"])
			and not " ".join(names).contains("twice"),
			"its two sections each stand under a heading with a hairline running on from it, "
			+ "in title case, and no two of its parts share a name: %s" % ", ".join(heads))
	var column: Node = access.get_node(^"Frame")
	var second: SectionHead = column.get_node(^"Moving") as SectionHead
	var word: Rect2 = (second.find_child("Heading", true, false) as Control).get_global_rect()
	var over: float = word.position.y \
			- (column.get_child(second.get_index() - 1) as Control).get_global_rect().end.y
	var under: float = (column.get_child(second.get_index() + 1) as Control) \
			.get_global_rect().position.y - word.end.y
	var first: SectionHead = column.get_node(^"Seeing") as SectionHead
	_expect(over >= 32.0 and under >= 16.0 and over > under
			and first.theme_type_variation == SectionHead.KIND_FIRST
			and second.theme_type_variation == SectionHead.KIND,
			"a heading stands off the line before it and, by less, off the one after, and one "
			+ "that opens its column takes no room over it: %.0f over, %.0f under" % [over, under])
	access.vision.item_selected.emit(Settings.Vision.DEUTERANOPIA)
	await _frames(1)
	var lens: ColorRect = Settings._vision
	_expect(lens.visible and lens.get_parent() is CanvasLayer
			and (lens.get_parent() as CanvasLayer).layer > PauseMenu.layer
			and int((lens.material as ShaderMaterial).get_shader_parameter(&"kind")) == 2
			and access.strength.editable,
			"a colour vision picked lays its correction over the whole screen, menus and all")
	access.vision.item_selected.emit(Settings.Vision.TYPICAL)
	await _frames(1)
	_expect(not lens.visible and not access.strength.editable, "and Typical takes it away")
	access.switches[&"invert_tilt"].toggled.emit(true)
	access.switches[&"hit_stop"].toggled.emit(false)
	_expect(Settings.look_sign(true) < 0.0 and Settings.look_sign(false) > 0.0
			and not Settings.hit_stop and not access.switches[&"hit_stop"].button_pressed,
			"its switches reach the settings: the camera tilts the other way, and blows land "
			+ "without stopping time")
	access.switches[&"invert_tilt"].toggled.emit(false)
	access.switches[&"hit_stop"].toggled.emit(true)
	access.switches[&"reduce_motion"].toggled.emit(true)
	var line: Hairline = Hairline.new()
	add_child(line)
	line.draw_in()
	var held_still: bool = Settings.reduce_motion and Widgets.still and line.drawn() == 1.0
	access.switches[&"reduce_motion"].toggled.emit(false)
	line.draw_in()
	_expect(held_still and not Widgets.still and line.drawn() < 1.0,
			"Reduce Motion holds the interface still: a line that draws itself is whole at once "
			+ "while it is on, and draws from nothing again once it is off")
	line.queue_free()
	access.language.grab_focus()
	await _frames(1)
	_press(&"ui_up")
	await _frames(2)
	var system: SystemTab = PauseMenu._find(&"system") as SystemTab
	_expect(system.strip.current_pip().has_focus() and system.strip.current() == access,
			"up from its first option lands on its tab")
	access.take_focus()
	var widths: PackedStringArray = []
	var even: bool = true
	for page: MenuTab in system.strip._tabs:
		var frame: Control = page.get_node_or_null(^"Frame") as Control
		if page is SettingsPage and frame != null:
			widths.append("%s %d" % [page.title, roundi(frame.size.x)])
			even = even and is_equal_approx(frame.size.x, SettingsPage.CONTENT_WIDE)
	_expect(even and widths.size() == 4,
			"every settings page stands in the same centred column as Graphics: %s"
			% ", ".join(widths))
	pass

# That W and S walk the overlay's list, the party staying where it stands.
func _check_menu_keys(world: Overworld) -> void:
	var start: Vector3 = world.player.global_position
	Input.parse_input_event(_key(KEY_S, true))
	await _frames(1)
	Input.parse_input_event(_key(KEY_S, false))
	await _frames(1)
	var down: bool = get_viewport().gui_get_focus_owner() == PauseMenu.choices.get_child(1)
	Input.parse_input_event(_key(KEY_W, true))
	await _frames(20)
	Input.parse_input_event(_key(KEY_W, false))
	await _frames(1)
	_expect(down and get_viewport().gui_get_focus_owner() == PauseMenu.choices.get_child(0)
			and Walker.flat(world.player.global_position - start).length() < 0.05,
			"S and W walk the overlay's list, and the party stays where it stands")
	var pointed: Button = PauseMenu.choices.get_child(2) as Button
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = get_tree().root.get_final_transform() * pointed.get_global_rect().get_center()
	motion.global_position = motion.position
	motion.relative = Vector2(4.0, 0.0)
	Input.parse_input_event(motion)
	await _frames(3)
	var took: bool = pointed.has_focus() and pointed.is_hovered()
	_press(&"ui_down")
	await _frames(2)
	_expect(took and PauseMenu.choices.get_child(3).has_focus() and not pointed.is_hovered(),
			"the pointer coming over a choice gives it the focus, and a key moving the focus on "
			+ "drops the pointer's highlight: one selection at a time")
	PauseMenu.choices.get_child(0).grab_focus()
	await _frames(1)
	pass

# A physical key going down or up.
func _key(code: Key, down: bool) -> InputEventKey:
	var made: InputEventKey = InputEventKey.new()
	made.keycode = code
	made.physical_keycode = code
	made.pressed = down
	return made

# That the overlay asks before quitting to the title, back answering no; that the map key opens
# the Map from the world and closes it; that the quick save key saves from the world, saying so;
# and that arriving across an area saves on its own.
func _check_quit_and_map() -> void:
	PauseMenu.back()
	await _frames(1)
	var quit_title: Button = null
	for choice: Node in PauseMenu.choices.get_children():
		if choice is Button and (choice as Button).text == "Quit to Title":
			quit_title = choice as Button
	quit_title.grab_focus()
	quit_title.pressed.emit()
	await _frames(1)
	var asked: ConfirmBox = PauseMenu.confirm
	var spoken: float = asked.question.get_theme_font(&"font").get_string_size(
			asked.question.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			asked.question.get_theme_font_size(&"font_size")).x
	_expect(asked.visible and asked.question.text == "Quit to the title?"
			and asked.refuse.has_focus() and not asked.detail.text.is_empty()
			and asked.agree.theme_type_variation == &"Choice"
			and asked.refuse.theme_type_variation == &"Choice"
			and asked.question.theme_type_variation == &"Display"
			and is_equal_approx(asked.under.custom_minimum_size.x, spoken)
			and is_equal_approx(asked.under.rider_at(), spoken * 0.5),
			"Quit to Title asks first, saying when the journey was last saved: the question "
			+ "large over a hairline as wide as it with a star at its middle, the answers as "
			+ "the overlay's choices, no box round them: %s" % asked.detail.text)
	_press(&"cancel")
	await _frames(1)
	_expect(not PauseMenu.confirm.visible and PauseMenu.active and quit_title.has_focus(),
			"and back answers no, the menu still up")
	PauseMenu.close()
	await _frames(1)
	_press(&"map")
	await _frames(2)
	_expect(PauseMenu.current() != null and PauseMenu.current().key == &"map"
			and get_tree().paused and not PauseMenu.veil.visible,
			"the map key opens the Map straight from the world, with no veil over the map")
	_press(&"map")
	await _frames(2)
	_expect(not PauseMenu.active and not get_tree().paused, "and closes it again")
	_press(&"quick_save")
	await _frames(1)
	var journey: String = GameState.save_data.journey
	var quick: SaveEntry = SaveManager.latest(journey, SaveEntry.Kind.QUICK)
	_expect(quick != null and PauseMenu.toast.visible
			and PauseMenu.toast_words.text == "Quick saved." and not quick.place.is_empty(),
			"the quick save key saves from the world, saying so, with where the party stands: %s"
			% (quick.place if quick != null else "nothing"))
	SaveManager.delete_journey(journey)
	pass

# That every pin stands a beam of light in the world once the menu closes.
func _check_beacons(world: Overworld, run: SaveData) -> void:
	var here: Vector2 = Vector2(world.player.global_position.x, world.player.global_position.z)
	var near: Vector2 = here + Vector2(24.0, 0.0)
	var far: Vector2 = here + Vector2(0.0, 1200.0)
	run.map_pins.assign([near, far])
	PauseMenu.open()
	await _frames(1)
	PauseMenu.close()
	await _frames(3)
	var beams: Array[Node] = world._beacons.get_children()
	var grounded: bool = beams.size() == 2 and (beams[0] as Node3D).global_position.distance_to(
			world.terrain.ground_at(Vector3(near.x, 0.0, near.y))) < 0.1
	_expect(grounded and beams[0] is Beacon,
			"closing the menu stands a beam of light on the ground at every pin: %d" % beams.size())
	run.map_pins.clear()
	world._raise_beacons()
	pass

# The environment node in the running scene.
func _vista() -> GameEnvironment:
	return _find_vista(get_tree().current_scene)

# The first GameEnvironment under a node, however deep.
func _find_vista(node: Node) -> GameEnvironment:
	var here: GameEnvironment = node as GameEnvironment
	if here != null:
		return here
	for child: Node in node.get_children():
		var found: GameEnvironment = _find_vista(child)
		if found != null:
			return found
	return null

# That no scene of the interface draws a gradient or a rectangle of a colour of its own
# (Roberto, November 2026, who refused both): a surface is a panel of the skin, and a
# rectangle that paints with a shader is the only one a scene may hold.
func _check_flat_scenes() -> void:
	var found: PackedStringArray = []
	var scenes: PackedStringArray = _scenes_under("res://interface")
	for path: String in scenes:
		var text: String = FileAccess.get_file_as_string(path)
		if text.contains("type=\"Gradient\"") or text.contains("GradientTexture"):
			found.append("%s: a gradient" % path.get_file())
		for block: String in text.split("\n[node "):
			if block.contains("type=\"ColorRect\"") and block.contains("\ncolor = ") \
					and not block.contains("\nmaterial = "):
				found.append("%s: %s" % [path.get_file(), block.get_slice("\"", 1)])
	_expect(scenes.size() > 20 and found.is_empty(),
			"no scene of the interface draws a gradient or a rectangle of a colour of its "
			+ "own: %s in %d scenes" % [found, scenes.size()])
	pass

# Every scene file under a folder, the folders under it searched too.
func _scenes_under(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tscn"):
			found.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_scenes_under(folder.path_join(inner)))
	return found

# That every page stands on panels laid to the one plan (Layout): the left panel always in its
# place, every pane shown inside the screen's margins and over the foot where the keys are
# named, no two of them over each other, and nothing drawn as a gradient behind them.
func _check_panels() -> void:
	var screen: Rect2 = get_viewport().get_visible_rect()
	var room: Rect2 = Rect2(Layout.MARGIN, Layout.MARGIN, screen.size.x - Layout.MARGIN * 2.0,
			screen.size.y - Layout.MARGIN - Layout.FOOT)
	var views: Dictionary[StringName, int] = {&"": 1, &"party": 2, &"stores": 3, &"journal": 2,
			&"grimoire": 3, &"map": 1, &"skills": 1, &"system": 2}
	for key: StringName in views:
		if key.is_empty():
			PauseMenu.close()
			PauseMenu.open()
		else:
			PauseMenu.open_page(key)
		await _frames(2)
		var panes: Array[Rect2] = []
		for node: Node in PauseMenu.root.find_children("*", "PanelContainer", true, false):
			var pane: PanelContainer = node as PanelContainer
			if pane.theme_type_variation == &"Pane" and pane.is_visible_in_tree():
				panes.append(pane.get_global_rect())
		panes.sort_custom(func(one: Rect2, other: Rect2) -> bool:
				return one.position.x < other.position.x)
		var inside: bool = true
		var apart: bool = true
		for index: int in range(panes.size()):
			inside = inside and room.grow(0.5).encloses(panes[index])
			if index > 0:
				apart = apart and panes[index].position.x >= panes[index - 1].end.x \
						+ Layout.GAP - 0.5
		var first: Rect2 = panes[0] if not panes.is_empty() else Rect2()
		_expect(panes.size() == views[key] and inside and apart
				and is_equal_approx(first.position.x, Layout.MARGIN)
				and is_equal_approx(first.size.x, Layout.SIDE_WIDE)
				and is_equal_approx(first.end.y, screen.size.y - Layout.FOOT),
				"%s stands on %d panels laid to the plan, the left one in its place, none "
				% [key if not key.is_empty() else &"the overlay", panes.size()]
				+ "past the margins or over another")
	var drawn: PackedStringArray = []
	for node: Node in PauseMenu.root.find_children("*", "TextureRect", true, false):
		if (node as TextureRect).texture is GradientTexture2D:
			drawn.append(String(node.name))
	_expect(drawn.is_empty(), "and no gradient is drawn anywhere on the pause menu: %s"
			% ", ".join(drawn))
	PauseMenu.close()
	await _frames(2)
	pass

# The first item row whose text begins with a name.
func _row_named(stores: InventoryTab, called: String) -> Button:
	for child: Node in stores.rows.get_children():
		var row: Button = child as Button
		if row != null and (row.find_child("Called", true, false) as Label).text.begins_with(
				called):
			return row
	return null

# The button in the Inventory's panel whose words are these, or null.
func _deed_named(stores: InventoryTab, called: String) -> Button:
	for child: Node in stores.deeds.find_children("*", "Button", true, false):
		if (child as Button).text == called:
			return child as Button
	return null

# That every button sounds without being told to: the common press for any button, its own
# sound for one that names it, and what a press did in place of the common one when its handler
# sounds for itself.
func _check_presses() -> void:
	var plain: Button = Button.new()
	var named: Button = Button.new()
	var telling: Button = Button.new()
	AudioManager.give_sound(named, &"save")
	telling.pressed.connect(func() -> void: AudioManager.play_press(&"equip"))
	for one: Button in [plain, named, telling]:
		add_child(one)
	await _frames(3)
	plain.pressed.emit()
	await _frames(2)
	_expect(_sounding(&"confirm") and AudioManager.last_press == &"confirm",
			"a button anywhere sounds when pressed")
	named.pressed.emit()
	await _frames(2)
	_expect(_sounding(&"save") and AudioManager.last_press == &"save",
			"one that names its own sound plays that instead")
	telling.pressed.emit()
	await _frames(2)
	_expect(_sounding(&"equip") and AudioManager.last_press == &"equip",
			"and what a press did sounds in place of the common press")
	for one: Button in [plain, named, telling]:
		one.queue_free()
	pass

# Whether a voice is playing a sound right now.
func _sounding(key: StringName) -> bool:
	for voice: Node in AudioManager.get_children():
		var player: AudioStreamPlayer = voice as AudioStreamPlayer
		if player != null and player.playing and player.stream == AudioManager.get_sound(key):
			return true
	return false

# Presses an input action for one frame.
func _press(action: StringName) -> void:
	var push: InputEventAction = InputEventAction.new()
	push.action = action
	push.pressed = true
	Input.parse_input_event(push)
	var lift: InputEventAction = InputEventAction.new()
	lift.action = action
	Input.parse_input_event(lift)
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# The world the menus stand over.
func _world() -> Overworld:
	return get_tree().current_scene as Overworld

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
