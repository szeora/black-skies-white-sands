extends Node

# The interface: the pause menu's pages — the overlay the party walks under, the Party grid and
# sheet, the Map's pins and its key, the System page with its saves, tab row and Accessibility,
# quitting under System, the quick save, and an Inventory in GAME.md's pockets with rings put on
# and a Tonic of Rebirth drunk —
# and the battle HUD after the combat interface mockup: the turn order and the round, the
# commands on a screen standing beside the acting character with their keys, never over an
# enemy or their plate, reached by the mouse and the keys; the enemy plates, the party's cards,
# picking and aiming an action, and the reasons a command is barred.

const RING: Article = preload("res://items/library/ring_of_might.tres")
const TONIC: Article = preload("res://items/library/rebirth_tonic.tres")
const POTION: Article = preload("res://items/library/life_potion.tres")

var _fails: int = 0

# Runs the pause menu and the battle HUD checks.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(2)
	_check_skin()
	await _check_pages()
	await _check_hud()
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
	for folder: String in ["res://interface", "res://characters", "res://battle", "res://world",
			"res://core"]:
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
	GameState.start_run(GameState.new_run())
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
			and listed == PackedStringArray(["Party", "Inventory", "Journal", "Map", "Grimoire",
			"Principia", "System",
			"Quit to Title", "Quit to Desktop"])
			and PauseMenu.choices.get_child(0).has_focus(),
			"pause opens the overlay, the pages listed down the left and quitting under System: %s"
			% ", ".join(listed))
	var purse: SoraCounter = PauseMenu.summary.get_node_or_null(^"Purse") as SoraCounter
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var on_overlay: Vector2 = purse.figure.get_global_rect().get_center() if purse != null \
			else Vector2.ZERO
	var on_hud: Vector2 = world.hud.sora.figure.get_global_rect().get_center()
	_expect(purse != null and PauseMenu.summary.get_child_count() == 1
			and PauseMenu.summary.find_children("*", "PoolLine", true, false).is_empty()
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
			var portrait: TextureRect = cell.get_child(0).get_child(0) as TextureRect
			greyed = greyed and ((portrait.material != null) != shown.in_party)
		kin_rows = kin_rows and races.size() == 2 and row.get_child(0).get_child_count() == 2
	_expect(sheet != null and cells == run.roster.size() - 1 and widest == 4 and kin_rows,
			"the Party page rows everyone but the Dreamer two races a row, each named over its "
			+ "two, four across: %d in %d rows" % [cells, sheet.rows.get_child_count()])
	_expect(greyed, "those marching in colour, those at the tower in greys")
	var chief: Character = run.leader()
	sheet.take_focus()
	await _frames(2)
	var first_card: FlipCard = sheet.cards.get_child(0) as FlipCard
	_expect(sheet.cards.get_child_count() == 2 and first_card != null
			and first_card.kind == "Race Card" and not sheet.inspecting()
			and first_card.focus_mode == Control.FOCUS_NONE and not first_card.turned(),
			"the sheet opens on its cards, race and Identity, face up, the keys left on "
			+ "the portraits: %d cards" % sheet.cards.get_child_count())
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
	_expect(card_on != null and card_on.turned() and card_on.back_text.contains("Starts on the web"),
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
			and figures[2] == str(whole.life) and figures[6] == str(whole.guard)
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
	_expect(not figures.has("Actions") and not figures.has("Passives")
			and heads == PackedStringArray(["Passives", "Actions"])
			and sheet.abilities.get_child_count() >= 6 and sheet.abilities.get_index() == 0
			and sheet.story.get_index() > sheet.cards.get_index(),
			"what they can do is in the deck, not the profile: their Passive and Actions "
			+ "written out ahead of the cards, the story after them")
	_expect(sheet.profile.figure.get_parent() == sheet.profile
			and not sheet.profile.pane.is_ancestor_of(sheet.profile.figure)
			and sheet.profile.figure.visible and sheet.profile.figure.distance < 3.0,
			"the model stands out of the panel's frame, closer, beside the profile")
	_expect(sheet.slots.get_child_count() == 3, "the outfit, the ring, and where to change it")
	_check_signs(sheet, run)
	await _check_stores(run)
	await _check_journal(run)
	await _check_grimoire(run)
	await _check_system()
	await _check_quit_and_map()
	await _check_beacons(world, run)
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
	_expect(read == PackedStringArray(["Difficulty %s" % SaveData.MODES[run.difficulty],
			"Beaten %d" % run.encounters_cleared.size(), "Found %d" % run.relics_found.size()])
			and first.text == "No quests yet." and first.theme_type_variation == &"Name"
			and is_equal_approx(PauseMenu.dock_rule.size.x, journal.frame.size.x),
			"the Journal says it has no quests yet, and sets the journey's standing as figures "
			+ "at its foot: %s" % ", ".join(read))
	pass

# That the Grimoire lists the written spells, writes a new one a Principium at a time with
# what it does and costs shown as it is compiled, sets it in a slot and tears it out again.
func _check_grimoire(run: SaveData) -> void:
	var before: int = run.spells.size()
	PauseMenu.open_page(&"grimoire")
	await _frames(2)
	var book: GrimoireTab = PauseMenu.current() as GrimoireTab
	var cells: PackedStringArray = []
	for cell: Node in book.principia.get_children():
		cells.append((cell as Button).text)
	var barred: int = 0
	for pip: Node in book.natures.get_children():
		barred += 1 if (pip as Button).disabled else 0
	_expect(book != null and get_tree().paused and PauseMenu.heading.text == "Grimoire"
			and book.written.get_child_count() == before + 1 and before == 4
			and cells == PackedStringArray(["1  Creation", "Calamity", "3  Regression",
			"Perpetuity", "Change", "Equilibrium", "2  Revocation", "Domination", "Divergence",
			"Convergence"])
			and book.natures.get_child_count() == 4 and barred == 3
			and book.draft.same_as(run.spells[0])
			and (book.written.get_child(1) as Button).has_focus(),
			"the Grimoire is a page of its own: the journey's four spells under New Spell, "
			+ "the ten Principia in their order, Offensive alone to write in: %s" % cells)
	(book.written.get_child(0) as Button).pressed.emit()
	await _frames(1)
	_expect(book.draft.steps.is_empty() and book.deeds.get_child_count() == 0
			and (book.does.get_child(0) as Label).text == GrimoireTab.BLANK,
			"New Spell clears the desk, with nothing to set until a Principium is applied")
	for key: String in ["Calamity", "Change", "Calamity"]:
		(book.principia.get_node(key) as Button).pressed.emit()
		await _frames(1)
	var plan: SpellPlan = run.leader().plan_of(book.draft)
	var lines: PackedStringArray = []
	for line: Node in book.does.get_children():
		lines.append((line as Label).text)
	_expect(book.draft.steps == [&"calamity", &"change"]
			and (book.principia.get_node("Calamity") as Button).disabled
			and not (book.principia.get_node("Creation") as Button).disabled
			and lines == plan.describe() and book.steps.get_child_count() == 3
			and (book.facts.get_node("Cooldown/Figure") as Label).text
			== "%.1f s" % plan.cooldown and book.deeds.get_child_count() == 4
			and run.spells.size() == before,
			"each Principium applied is spent, and the desk shows what the spell does and "
			+ "its cooldown as the leader would cast it: %s, %s" % [" ".join(lines),
			(book.facts.get_node("Cooldown/Figure") as Label).text])
	(book.deeds.get_node("Up") as Button).pressed.emit()
	await _frames(1)
	var page: int = book.page_of_draft()
	_expect(run.spells.size() == before + 1 and page == before and run.casts[1] == page
			and run.equipped_spells()[1].same_as(book.draft)
			and (book.written.get_child(page + 1) as Button).text.ends_with("Up")
			and book.deeds.get_child_count() == 5,
			"setting it in Up writes it into the Grimoire and into that slot, out of the "
			+ "spell that was there: %s" % (book.written.get_child(page + 1) as Button).text)
	(book.steps.get_node("TakeBack") as Button).pressed.emit()
	await _frames(1)
	_expect(book.draft.steps == [&"calamity"] and book.page_of_draft() == 1,
			"taking a step back leaves the spell before it in hand: page %d"
			% book.page_of_draft())
	book.take_page(page)
	await _frames(1)
	(book.deeds.get_node("TearOut") as Button).pressed.emit()
	await _frames(1)
	_expect(run.spells.size() == before and run.casts[1] == SaveData.NO_SPELL
			and book.written.get_child_count() == before + 1,
			"and tearing it out takes it from the Grimoire and leaves its slot empty")
	run.equip_spell(1, 1)
	PauseMenu.back()
	await _frames(1)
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
	for mark: Node in stores.tabs.get_children():
		if mark is Button:
			pockets.append((mark as Button).text)
	_expect(pockets == PackedStringArray(["All", "Rings", "Consumables", "General", "Mystic",
			"Key"]), "the bag's pockets are GAME.md's: %s" % pockets)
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
			and stores.tabs.alignment == BoxContainer.ALIGNMENT_CENTER
			and ends == PackedStringArray([Settings.hint_for(&"ui_left"),
			Settings.hint_for(&"ui_right")]),
			"with no item picked, left and right turn them too, their keys on pills at either "
			+ "end of the centred pockets: %s" % " ".join(ends))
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
			and named.end.x <= stores.picture.get_global_rect().position.x
			and absf(stores.picture.get_global_rect().end.y
			- stores.horizon.get_global_rect().get_center().y) <= 12.0
			and not (ring_row.find_child("Called", true, false) as Label).text.contains("lore"),
			"the panel shows the item the way a Character is shown: its name on a horizon, "
			+ "clear of its picture resting on the line, its kind as tags under it, its tier and "
			+ "worth as figures, then what it does and its lore, which the list leaves out: %s"
			% ", ".join(tagged))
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
	stores.filter = InventoryTab.Filter.ALL
	stores.refresh(run)
	await _frames(1)
	var blade: Button = _row_named(stores, "Iron Sword")
	var sword: Item = run.leader().weapon
	_expect(blade != null and sword != null and blade.get_meta(&"item") == sword
			and _world().player.weapon == sword.article
			and _world().player.body.holding(),
			"the leader's sword is listed as wielded, and is in their hand out in the world")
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
			"a potion mends Sharona outside battle: %d Life still lost" % trev.life_lost)
	var veyrath: Character = run.member(&"velyar")
	veyrath.level_up()
	veyrath.take_node(&"creation/inner_1")
	stores.choose(_row_named(stores, "Tonic of Rebirth").get_meta(&"item") as Item, null)
	await _frames(1)
	stores.show_bearer(veyrath)
	await _frames(1)
	_deed_named(stores, "Drink").pressed.emit()
	await _frames(1)
	var choices: PackedStringArray = []
	for button: Node in stores.deeds.find_children("*", "Button", true, false):
		choices.append((button as Button).text)
	_expect(choices.has("Drink the Tonic") and choices.has("Back"),
			"drinking the Tonic asks to be sure: %s" % choices)
	_deed_named(stores, "Drink the Tonic").pressed.emit()
	await _frames(1)
	_expect(veyrath.taken.is_empty() and veyrath.trait_points() == 2 and veyrath.level == 1
			and run.inventory.holds(TONIC) == 0 and not stores.panel_shown(),
			"and Velyar has every Trait point back at his level, the tonic spent and its panel "
			+ "closed")
	stores.filter = InventoryTab.Filter.ALL
	PauseMenu.back()
	await _frames(1)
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
	var facing: Vector2 = party.way().rotated(deg_to_rad(atlas.map.turn)) if party != null \
			else Vector2.ZERO
	_expect(atlas != null and shapes == [MapMark.Mark.STAR, MapMark.Mark.ARROW]
			and is_equal_approx(party.heading, run.world_heading) and tip.normalized()
			.is_equal_approx(facing.normalized()),
			"the Map page marks the tower with a star and the party with an arrow pointing the "
			+ "way the leader faces, with no names: heading %.2f" % run.world_heading)
	var hints: PackedStringArray = []
	for part: Node in atlas.keys.get_children():
		hints.append((part as Label).text)
	_expect(atlas.map.pinning and not atlas.marking()
			and atlas.find_children("*", "Button", true, false).is_empty()
			and " ".join(hints).contains("places pins") and " ".join(hints).contains("zoom")
			and (Settings.pad_active or " ".join(hints).contains("Scroll Wheel")),
			"and names its keys along the foot, with no buttons, the wheel for zooming: %s"
			% " ".join(hints))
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
	_expect(map.zoom > 2.0 and map.place_of(spot).distance_to(under) < 1.0,
			"the wheel zooms in round the pointer, the sands under it staying put: x%.1f, %.1f m"
			% [map.zoom, map.place_of(spot).distance_to(under)])
	var before: Vector2 = map.centre
	map._gui_input(_button(MOUSE_BUTTON_LEFT, true, spot))
	var drag: InputEventMouseMotion = InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	for index: int in range(5):
		drag.position = spot + Vector2(12.0 * (index + 1), 0.0)
		drag.relative = Vector2(12.0, 0.0)
		map._gui_input(drag)
	map._gui_input(_button(MOUSE_BUTTON_LEFT, false, drag.position))
	await _frames(1)
	_expect(map.centre.distance_to(before) > 5.0 and run.map_pins.is_empty(),
			"a drag slides the map like the hand tool, and sets no pin: %.0f m"
			% map.centre.distance_to(before))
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
	var zoomed: float = map.zoom
	_press(&"tab_left")
	await _frames(1)
	_expect(map.zoom < zoomed, "the left trigger zooms out: x%.1f to x%.1f" % [zoomed, map.zoom])
	_press(&"map_whole")
	await _frames(1)
	_expect(is_equal_approx(map.zoom, 1.0), "and one key shows the whole map again")
	run.map_pins.clear()
	pass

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
	_expect(is_equal_approx(page_rule.size.x, system.size.x)
			and is_equal_approx(page_rule.global_position.x, system.global_position.x),
			"the rule under a whole page's name runs as wide as the page under it: %.0f from "
			% page_rule.size.x + "%.0f, the page %.0f from %.0f" % [page_rule.global_position.x,
			system.size.x, system.global_position.x])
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
	_expect(Settings.overlap_of(&"jump") == Settings.Overlap.SHARED
			and Settings.overlap_of(&"defend") == Settings.Overlap.SHARED
			and Settings.overlap_of(&"move_up") == Settings.Overlap.NONE
			and binds._pips[&"jump"].theme_type_variation == &"Shared"
			and binds.note.text == KeysPage.SHARED_NOTE,
			"a default key two actions share in different places (Space jumps in the world and "
			+ "ends a turn in a fight) is marked yellow, and the note says it is no fault")
	var space: InputEventKey = InputEventKey.new()
	space.physical_keycode = KEY_SPACE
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
			and browser.standing.text == "Level %d    %s    %s" % [run.party_level(),
			SaveData.MODES[run.difficulty], Widgets.time_played(listed[0].play_time)]
			and system.get_viewport().get_visible_rect().has_point(
			PauseMenu.page_chart.global_position) and PauseMenu.page_chart.visible,
			"the journey is named over its saves the way the overlay names it, where it stands, "
			+ "its Dreamer and how far it has come, the night's chart in the page's corner: %s, "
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
			and get_tree().paused and not PauseMenu.page_chart.visible,
			"the map key opens the Map straight from the world, with no chart over the map")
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

# That the battle HUD follows the mockup and walks: turn order, round, the menu's three pages of
# four with their keys, plates, cards, a Skill taken up by its slot's key, aimed along the
# enemies with the target keys and committed by the same key again, and a barred card explained.
func _check_hud() -> void:
	get_window().size = Vector2i(1920, 1080)
	GameState.save_data = null
	GameState.battle_request = null
	get_tree().change_scene_to_file("res://battle/battle.tscn")
	await _frames(12)
	var battle: Battle = get_tree().current_scene as Battle
	battle.cycle.rush()
	var waited: int = 0
	while not battle.cycle.current_state is PhasePlayer and waited < 1200:
		await _frames(1)
		waited += 1
	await _frames(4)
	var hud: BattleHud = battle.hud
	var unit: Entity = battle.cycle.current
	var pages: PackedStringArray = []
	for tab: Node in hud.tabs.get_children().slice(1, -1):
		pages.append((tab as Label).text)
	_expect(unit != null and unit.team == Entity.Team.ALLY and hud.column.visible
			and hud.heading.text == "Actions"
			and pages == PackedStringArray(["Actions", "Items"]),
			"an ally's turn opens with the menu up on its Actions, the Items beside: %s, %s"
			% [unit.title() if unit != null else "nobody", ", ".join(pages)])
	var priced_at: int = _takeable(hud, true)[0]
	hud.look(priced_at)
	await _frames(1)
	var first_card: ActionCard = hud.entries.get_child(hud._looked - hud._first) as ActionCard
	var at: int = hud.cards._line.find(unit)
	var flashing: Pips = hud.cards.pool_line(at, Vitals.Pool.POWER).pips if at >= 0 else null
	_expect(flashing != null and first_card != null and first_card.cost > 0
			and flashing.spending == first_card.cost and flashing.is_processing(),
			"the Power the card looked at would spend flashes on the acting ally's card: %d"
			% (first_card.cost if first_card != null else -1))
	hud.look(0)
	var lacking: PackedStringArray = []
	for action: StringName in [&"slot_1", &"slot_2", &"slot_3", &"slot_4", &"battle_cancel",
			&"battle_confirm", &"empower", &"defend", &"move_up", &"move_down", &"move_left",
			&"move_right", &"jump", &"dash", &"interact", &"feature"]:
		var keyed: bool = false
		var padded: bool = false
		for bound: InputEvent in InputMap.action_get_events(action):
			keyed = keyed or bound is InputEventKey
			padded = padded or bound is InputEventJoypadButton or bound is InputEventJoypadMotion
		if not keyed or not padded:
			lacking.append(String(action))
	_expect(lacking.is_empty(), "every key of the fight and of the world has a button on a "
			+ "controller, and every button a key: %s" % ", ".join(lacking))
	await _frames(120)
	var lens: Camera3D = get_viewport().get_camera_3d()
	var chest: Vector2 = lens.unproject_position(unit.global_position
			+ Vector3.UP * unit.height() * RoomShot.CHEST_SHARE)
	var stacked: bool = hud.entries.get_child_count() == BattleHud.SLOTS.size()
	var keys: PackedStringArray = []
	for index: int in range(hud.entries.get_child_count()):
		var card: ActionCard = hud.entries.get_child(index) as ActionCard
		keys.append((card.find_children("*", "Label", true, false)[0] as Label).text)
		if index > 0:
			var above: Control = hud.entries.get_child(index - 1) as Control
			stacked = stacked and card.position.y > above.position.y \
					and is_equal_approx(card.position.x, above.position.x)
	var top_card: ActionCard = hud.entries.get_child(0) as ActionCard
	var first_at: Vector2 = hud.screen.to_screen(top_card.get_global_rect().get_center())
	var frame: Vector2 = get_viewport().get_visible_rect().size
	_expect(stacked and keys == PackedStringArray(["1", "2", "3", "4"]),
			"four entries, one under another, each with the key that takes it up: %s"
			% ", ".join(keys))
	_expect(hud.screen.visible and first_at.x > chest.x and first_at.x < frame.x * 0.8
			and absf(first_at.y - chest.y) < frame.y * 0.4,
			"on a screen standing just right of them: "
			+ "the actor's chest at %s, the first card at %s" % [chest.round(), first_at.round()])
	_expect(battle.camera.room_fits() and _board_clear(battle).is_empty(),
			"and the camera frames it clear of every enemy and their plate: %s"
			% _board_clear(battle))
	var tall: float = lens.unproject_position(unit.global_position).y \
			- lens.unproject_position(unit.global_position + Vector3.UP * unit.height()).y
	_expect(chest.x < frame.x * 0.27 and chest.y > frame.y * 0.55 and tall > frame.y * 0.3,
			"with the actor standing large at the bottom left of the frame, never pushed toward "
			+ "its middle: chest at %s, %d px tall" % [chest.round(), roundi(tall)])
	var owner_before: Control = hud.board.gui_get_focus_owner()
	var main_before: Control = get_viewport().gui_get_focus_owner()
	var pointer: Vector2 = get_tree().root.get_final_transform() * first_at
	var move: InputEventMouseMotion = InputEventMouseMotion.new()
	move.position = pointer
	move.global_position = pointer
	Input.parse_input_event(move)
	await _frames(1)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = pointer
	click.global_position = pointer
	click.pressed = true
	Input.parse_input_event(click)
	await _frames(1)
	var lift: InputEventMouseButton = click.duplicate() as InputEventMouseButton
	lift.pressed = false
	Input.parse_input_event(lift)
	await _frames(4)
	_expect(battle.controller.action == unit.menu(Entity.ACTION_GROUP)[0] and owner_before == null
			and main_before == null and hud.board.gui_get_focus_owner() == null
			and get_viewport().gui_get_focus_owner() == null,
			"a click on a card, carried through the screen's plane, takes it up; nothing on "
			+ "the menu holds the keyboard focus")
	_press(&"move_down")
	await _frames(4)
	_expect(battle.controller.action == null and hud.column.visible,
			"and down lets it go, back on the page")
	var moons: TwinMoons = hud.queue.get_child(0).get_child(0) as TwinMoons
	var first: PanelContainer = moons.get_child(0) as PanelContainer if moons != null else null
	var face: TextureRect = first.find_child("Face", true, false) as TextureRect
	var after: PanelContainer = hud.queue.get_child(1).get_child(0) as PanelContainer
	_expect(face != null and face.texture == unit.portrait_image()
			and first.theme == Widgets.SAND and after.theme == null
			and face.custom_minimum_size.x > TurnStrip.FACE_SIZE
			and first.get_theme_stylebox(&"panel") == Widgets.SAND.get_stylebox(&"panel",
			&"Frame"),
			"the turn order leads with the actor's portrait, larger and on the sand")
	var beside: float = TwinMoons.wide_of(moons.size.y * moons.share) + moons.gap
	_expect(is_equal_approx(first.position.x, beside)
			and is_equal_approx(moons.size.x, first.size.x + beside * 2.0)
			and after.get_global_rect().position.x >= moons.get_global_rect().end.x,
			"standing between the twin moons, a crescent either side of it and neither over "
			+ "the next portrait: %.0f wide round %.0f" % [moons.size.x, first.size.x])
	var round_box: Rect2 = (hud.tally.get_parent() as Control).get_global_rect()
	var word: Label = hud.tally.get_parent().get_child(0) as Label
	_expect(hud.tally.text == "1" and word.text == "Round"
			and hud.tally.theme_type_variation == &"WorldNumeral"
			and round_box.end.x <= hud.queue.get_global_rect().position.x
			and round_box.end.y <= RoomShot.FOE_ROOF * get_viewport().get_visible_rect().size.y,
			"the round at its head, a small word over the fight's one large figure, clear of "
			+ "where the camera keeps the enemies: %s %s at %s" % [word.text, hud.tally.text,
			round_box])
	var open_tab: Label = hud.heading
	var rule: Hairline = hud.tab_rule
	_expect(rule.visible and is_equal_approx(rule.size.x, hud.tabs.size.x)
			and absf(rule.rider_at() + rule.global_position.x
			- open_tab.get_global_rect().get_center().x) <= 1.0,
			"and the pages' names stand on a hairline as wide as their row, its star under "
			+ "the open one: %.0f wide, the star at %.0f" % [rule.size.x, rule.rider_at()])
	await _frames(24)
	var cards: Array[Node] = hud.cards.get_children()
	var lead: PanelContainer = hud.cards.card_of(unit)
	_expect(cards.size() == 4 and hud.cards.leading() == unit and lead.scale == Vector2.ONE
			and is_equal_approx(lead.position.x + lead.size.x, hud.cards.size.x),
			"four portrait cards, the acting ally's leading at the right edge: %s leads, %s at %s"
			% [hud.cards.leading().title(), lead.size, lead.position])
	var read: PackedStringArray = []
	var held: Dictionary[StringName, PoolLine] = {}
	for line: Node in lead.find_children("*", "PoolLine", true, false):
		held[line.name] = line as PoolLine
		read.append("%s %s" % [line.name, (line as PoolLine).figure()])
	var pooled: Vitals = unit.vitals()
	_expect(read == PackedStringArray(["Life %d / %d" % [unit.life, pooled.life],
			"Guard %d / %d" % [unit.guard, unit.guard_whole()], "Power %d / %d" % [unit.power,
			pooled.power], "Essence %d / %d" % [unit.essence, pooled.essence]])
			and held[&"Life"].bar != null and held[&"Guard"].pips.look == Pips.Look.SHIELD
			and held[&"Power"].pips.look == Pips.Look.DISC
			and held[&"Essence"].pips.look == Pips.Look.STAR
			and held[&"Power"].pips.total == pooled.power
			and held[&"Power"].pips.filled == unit.power
			and held[&"Guard"].pips.filled == unit.guard and unit.guard > 0
			and held[&"Essence"].size.y == PoolLine.HIGH and lead.theme == Widgets.SAND,
			"each card reads its four pools a line each, from the top: Life as a bar, Guard in "
			+ "shields, Power in discs, Essence in stars, each with what is left of its whole "
			+ "at its right, and the lead is on the sand: %s" % ", ".join(read))
	await _check_sizes(battle, unit)
	_press(&"battle_cancel")
	await _frames(30)
	_expect(battle.watched == unit and hud.cards.leading() == unit and hud.screen.visible
			and battle.controller.action == null,
			"with nothing held, Cancel moves nothing: the camera stays on whoever's turn it is")
	_press(&"battle_confirm")
	await _frames(4)
	var confirmed: bool = battle.controller.action != null and hud.hint.visible
	_press(&"battle_cancel")
	await _frames(4)
	_expect(confirmed and battle.controller.action == null and hud.column.visible,
			"Confirm takes up the card looked at, and Cancel lets it go, back on the page")
	var foe: Entity = battle.side(Entity.Team.FOE)[0]
	_expect(foe.view.plate.visible
			and foe.view.tally.text == "%d / %d" % [foe.life, foe.vitals().life]
			and foe.view.health.value == foe.life and foe.view.intent.text.contains(" > "),
			"every enemy wears a name and Life bar and says its intent: "
			+ "%s / %s" % [foe.view.tally.text, foe.view.intent.text])
	_expect(not unit.view.plate.visible, "the party's own plates stay off: their cards say it all")
	_press(&"move_right")
	await _frames(120)
	var filled: int = 0
	for card: Node in hud.entries.get_children():
		filled += 0 if (card as ActionCard).title.is_empty() else 1
	var on_items: bool = hud.heading.text == "Items" and hud.page_shown() == Entity.ITEM_GROUP \
			and not hud.empower.visible and hud.entries.get_child_count() == 4 \
			and battle.camera.browsing and _board_clear(battle).is_empty()
	_press(&"move_right")
	await _frames(2)
	var wrapped: bool = hud.heading.text == "Actions"
	_press(&"move_left")
	await _frames(2)
	_press(&"move_left")
	await _frames(2)
	_expect(on_items and wrapped and hud.heading.text == "Actions" and filled >= 0,
			"right turns the page to the Items, where nothing is empowered, still clear of every "
			+ "enemy, round to the Actions, and left back")
	var pick: int = 0
	for index: int in _takeable(hud, true):
		var card: ActionCard = hud.entries.get_child(index) as ActionCard
		if card.summary.contains("damage") \
				and hud._listed[index].action.target == Action.Target.FOE:
			pick = index
			break
	var entry: ActionCard = hud.entries.get_child(pick) as ActionCard
	var faces: String = " / ".join(entry.find_children("*", "Label", true, false).map(
			func(line: Label) -> String: return line.text))
	_expect(entry != null and faces.contains(" / ONE ENEMY / ") and entry.cost > 0
			and (entry.find_child("Power", true, false) as Pips).total == entry.cost
			and entry.summary.contains("damage") and entry.size.x > entry.size.y * 3.0,
			"laid out as wide cards with their price and what they do: %s | %s"
			% [faces, entry.summary])
	hud.look(pick)
	await _frames(1)
	var boxes: PackedStringArray = []
	for box: Node in hud.glossary.get_children():
		boxes.append((box.find_children("*", "Label", true, false)[0] as Label).text)
	var room: float = maxf(hud.column.get_combined_minimum_size().y, BattleHud.GLOSSARY_LEAST)
	var leans: bool = false
	for score: String in ["Strength", "Dexterity", "Intellect", "Psyche"]:
		leans = leans or boxes.has(score)
	_expect(hud.glossary.visible and ", ".join(boxes).contains("Empowered") and leans
			and hud.glossary.get_combined_minimum_size().y <= room + 1.0,
			"the keywords of the card looked at explained beside the page, as many as its room "
			+ "holds, the pools last: %s" % ", ".join(boxes))
	var last: bool = pick == hud.entries.get_child_count() - 1
	var before: String = ", ".join(boxes)
	_press(&"move_up" if last else &"move_down")
	await _frames(1)
	var looked: PackedStringArray = []
	for box: Node in hud.glossary.get_children():
		looked.append((box.find_children("*", "Label", true, false)[0] as Label).text)
	_expect(hud._looked == pick + (-1 if last else 1) and hud.glossary.visible
			and ", ".join(looked) != before, "down and up look at the next card, and explain it: "
			+ ", ".join(looked))
	_press(&"move_down" if last else &"move_up")
	await _frames(1)
	var plain: String = entry.summary
	_press(&"empower")
	await _frames(2)
	var strong: ActionCard = hud.entries.get_child(pick) as ActionCard
	var priced: String = " / ".join(strong.find_children("*", "Label", true, false).map(
			func(line: Label) -> String: return line.text))
	_expect(hud.empowering() and hud.empower.button_pressed and strong.title.contains("Empowered")
			and strong.essence_cost > 0 and strong.summary != plain
			and (strong.find_child("Essence", true, false) as Pips).total == strong.essence_cost
			and hud.empower.theme == Widgets.SAND,
			"Empower turns the page's cards into their empowered forms, priced in Essence too: "
			+ "%s | %s" % [priced, strong.summary])
	_press(&"empower")
	await _frames(2)
	_expect(not hud.empowering() and (hud.entries.get_child(pick) as ActionCard).summary == plain,
			"and again turns them back")
	await _sweep(JOY_AXIS_TRIGGER_LEFT, 1.0)
	var pulled: bool = hud.empowering()
	await _sweep(JOY_AXIS_TRIGGER_LEFT, 1.0)
	_expect(pulled and not hud.empowering(), "a pull of L2 turns Empower on once however many "
			+ "values the trigger reports on the way, and the next turns it off")
	await _sweep(JOY_AXIS_LEFT_X, 1.0)
	var pushed: String = hud.heading.text
	await _sweep(JOY_AXIS_LEFT_X, -1.0)
	_expect(pushed == "Items" and hud.heading.text == "Actions", "a push of the stick turns "
			+ "the page once, and back: %s, %s" % [pushed, hud.heading.text])
	var key: InputEventKey = InputEventKey.new()
	key.keycode = KEY_F12
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(2)
	var skills: Array[Action] = unit.menu(Entity.ACTION_GROUP)
	_press(BattleHud.SLOTS[pick])
	await _frames(4)
	_expect(battle.controller.action == skills[pick] and battle.controller.aimed != null
			and battle.controller.aimed.team == Entity.Team.FOE and not battle.controller.empowering,
			"the key of a card's slot takes it up, aimed at an enemy")
	var caps: int = 0
	for part: Node in hud.hint_row.get_children():
		caps += 1 if part is KeyCap else 0
	_expect(not hud.column.visible and not hud.screen.visible and hud.hint.visible
			and hud.aim_words().contains("confirms") and hud.aim_words().contains("goes back")
			and caps >= 2 and hud.hint_rule.over_world,
			"and the whole menu steps aside, leaving only the aim and its keys, each on its pill "
			+ "over a hairline: %s" % hud.aim_words())
	var circle: InputEventJoypadButton = InputEventJoypadButton.new()
	circle.button_index = JOY_BUTTON_B
	circle.pressed = true
	Input.parse_input_event(circle)
	await _frames(4)
	var lifted: InputEventJoypadButton = InputEventJoypadButton.new()
	lifted.button_index = JOY_BUTTON_B
	Input.parse_input_event(lifted)
	await _frames(2)
	_expect(battle.controller.action == null and hud.column.visible,
			"on a controller, Circle while an action is held lets it go rather than taking slot 3")
	_press(BattleHud.SLOTS[pick])
	await _frames(4)
	_expect(unit.view.body.resting() == EntityView.READY_POSES[battle.controller.action.pose],
			"the actor readies it, in the pose the Action is readied with: %s"
			% unit.view.body.resting())
	await _frames(120)
	var target_at: Vector2 = lens.unproject_position(battle.controller.aimed.global_position
			+ Vector3.UP * battle.camera.aim_chest)
	var near: float = Walker.flat(lens.global_position - unit.global_position).length()
	var head_at: Vector2 = lens.unproject_position(unit.global_position + Vector3.UP
			* unit.height())
	_expect(near > 3.0 and near < 4.5 and absf(target_at.x - frame.x * 0.5) < frame.x * 0.08,
			"the camera draws in behind their shoulder, the aim in the middle: %.1f m back, %s"
			% [near, target_at.round()])
	_expect(head_at.x < frame.x * 0.36, "and the actor stands on the left of the frame: "
			+ "%.0f%% across" % (head_at.x / frame.x * 100.0))
	var was: Entity = battle.controller.aimed
	_press(&"move_right")
	await _frames(20)
	var aimed: Entity = battle.controller.aimed
	var facing: Vector3 = -unit.global_basis.z
	var toward: Vector3 = Walker.flat(aimed.global_position - unit.global_position).normalized()
	_expect(aimed != was and aimed.view.glow() == EntityView.Glow.HOVER and aimed.view.marked()
			and battle.watched == unit,
			"held, right walks the aim to the next enemy, marked on its chest")
	_expect(Walker.flat(facing).normalized().dot(toward) > 0.95,
			"and the actor turns to face it: %.2f" % Walker.flat(facing).normalized().dot(toward))
	await _frames(120)
	target_at = lens.unproject_position(aimed.global_position + Vector3.UP
			* battle.camera.aim_chest)
	_expect(absf(target_at.x - frame.x * 0.5) < frame.x * 0.08,
			"and the camera swings round with it: %s" % target_at.round())
	_press(&"move_down")
	await _frames(2)
	_expect(battle.controller.action == null and hud.column.visible
			and hud.heading.text == "Actions" and unit.view.body.resting().is_empty(),
			"down lets the action go, back on the page it was taken from")
	_press(&"empower")
	await _frames(2)
	_press(BattleHud.SLOTS[pick])
	await _frames(2)
	_expect(battle.controller.action != null and battle.controller.empowering,
			"a card taken up while Empower is on is aimed in its empowered form")
	_press(&"move_down")
	await _frames(2)
	_press(&"empower")
	await _frames(2)
	var open: Array[int] = _takeable(hud, false)
	var other: int = open[1] if open[0] == pick else open[0]
	_press(BattleHud.SLOTS[pick])
	await _frames(2)
	_press(BattleHud.SLOTS[other])
	await _frames(2)
	_expect(battle.controller.action == skills[other], "another slot's key, while one is held, "
			+ "takes that one up instead")
	var power: int = unit.power
	_press(BattleHud.SLOTS[other])
	var settle: int = 0
	await _frames(2)
	while battle.runner.busy() and settle < 600:
		await _frames(1)
		settle += 1
	await _frames(4)
	_expect(unit.power == power - skills[other].price(unit) and battle.cycle.current != unit,
			"and the same key again commits it: %d Power spent, and the turn, its one Action "
			% skills[other].cost + "taken, passes on")
	unit = await _next_ally_turn(battle, unit)
	skills = unit.menu(Entity.ACTION_GROUP)
	power = unit.power
	var target: Entity = battle.side(Entity.Team.FOE)[0]
	_press(&"slot_1")
	await _frames(2)
	target.picked.emit(target)
	settle = 0
	while battle.runner.busy() and settle < 600:
		await _frames(1)
		settle += 1
	await _frames(4)
	_expect(unit.power == power - skills[0].cost and battle.cycle.current != unit,
			"clicking an enemy's plate commits an action held there")
	unit = await _next_ally_turn(battle, unit)
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_RIGHT_STICK
	pad.pressed = true
	Input.parse_input_event(pad)
	await _frames(2)
	var on_pad: String = ((hud.entries.get_child(0) as ActionCard).find_children("*", "Label",
			true, false)[0] as Label).text
	_expect(_stale_keys().is_empty() and hud.defend.prompt == Settings.hint_for(&"defend"),
			"every key on a pill and every key on a button names itself again for the controller, "
			+ "with no screen asking it to: %s" % [_stale_keys()])
	Input.parse_input_event(key)
	await _frames(2)
	var on_keys: String = ((hud.entries.get_child(0) as ActionCard).find_children("*", "Label",
			true, false)[0] as Label).text
	_expect(on_pad == "Square" and on_keys == "1" and hud.defend.words.contains("Defend"),
			"every key on the menu is named for the device last touched: %s on a controller, "
			% on_pad + "%s on the keyboard" % on_keys)
	unit.power = 0
	await _frames(30)
	hud.open_page(Entity.ACTION_GROUP)
	await _frames(2)
	var barred: ActionCard = null
	var free: ActionCard = null
	for index: int in range(hud.entries.get_child_count()):
		var card: ActionCard = hud.entries.get_child(index) as ActionCard
		if index < skills.size() and skills[index].cost > 0 and barred == null:
			barred = card
		elif index < skills.size() and skills[index].cost == 0:
			free = card
	_expect(battle.cycle.current == unit and barred != null and barred.disabled
			and barred.reason.contains("Not enough Power") and free != null and not free.disabled
			and hud.defend.visible and not hud.defend.disabled,
			"with no Power left, the Actions that cost it are barred, the dependable one and "
			+ "Defend still offered: %s" % (barred.reason if barred != null else "none"))
	for article: String in ["life_potion", "power_potion", "essence_potion", "strength_elixir",
			"grenade", "moon_shard"]:
		battle.inventory.add(load("res://items/library/%s.tres" % article) as Article)
	unit.power = 9
	hud.open_page(Entity.ITEM_GROUP)
	await _frames(1)
	var stocked: int = 0
	for card: Node in hud.entries.get_children():
		stocked += 0 if (card as ActionCard).title.is_empty() else 1
	var listed: int = Use.stocked(unit).size()
	_press(&"move_down")
	_press(&"move_down")
	_press(&"move_down")
	_press(&"move_down")
	await _frames(2)
	var fifth: String = (hud.entries.get_child(3) as ActionCard).title
	_expect(listed >= 6 and stocked == 4 and hud.more.visible and hud.more.text.contains("of %d"
			% listed) and fifth == Use.stocked(unit)[4].title(),
			"the Items page lists the bag four at a time and scrolls to the rest: %s, then %s"
			% [hud.more.text, fifth])
	hud.open_page(Entity.ACTION_GROUP)
	await _frames(2)
	await _sweep(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await _frames(4)
	var guarding: bool = battle.controller.action is Defend
	await _sweep(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	var settled: int = 0
	while battle.runner.busy() and settled < 600:
		await _frames(1)
		settled += 1
	await _frames(30)
	_expect(guarding and battle.cycle.current != unit, "a pull of R2 takes up Defend, once "
			+ "however many values the trigger reports, and the next commits it: on to %s"
			% (battle.cycle.current.title() if battle.cycle.current != null else "nobody"))
	pass

# Waits for the next turn of an ally other than one, its menu up; the ally.
func _next_ally_turn(battle: Battle, after: Entity) -> Entity:
	var waited: int = 0
	while waited < 2400 and not (battle.cycle.current_state is PhasePlayer
			and battle.cycle.current != after and battle.cycle.current != null
			and not battle.runner.busy() and battle.controller.current_state is ControlChosen):
		await _frames(1)
		waited += 1
	await _frames(30)
	return battle.cycle.current

# That nothing a unit carries changes the size of what shows it (Roberto, October 2026): a few
# stacks and a Condition stand whole, each kind on a line of its own, over an ally's card and
# under an enemy's Life bar; and with every element at its cap, six Conditions and pools too long
# to draw, an ally's card, an enemy's plate and the turn order all keep the size they had.
# Everything laid is taken off again.
func _check_sizes(battle: Battle, unit: Entity) -> void:
	var hud: BattleHud = battle.hud
	var foe: Entity = battle.side(Entity.Team.FOE)[0]
	var card: PanelContainer = hud.cards.card_of(unit)
	var hold: Control = card.find_child("Hold", true, false) as Control
	var lines: Control = card.find_child("Lines", true, false) as Control
	var stacks: MarkLine = card.find_child("Stacks", true, false) as MarkLine
	var chips: MarkLine = card.find_child("Chips", true, false) as MarkLine
	var discs: PoolLine = card.find_child("Power", true, false) as PoolLine
	var stars: PoolLine = card.find_child("Essence", true, false) as PoolLine
	var mate: Entity = null
	for other: Entity in battle.side(Entity.Team.ALLY):
		if other != unit and other.alive():
			mate = other
	var bar_wide: float = foe.view.health.size.x
	var plate_wide: float = foe.view.plate.size.x
	var framed: Vector2 = foe.view.label_extent()
	var whole: Vitals = unit.vitals()
	var kept: Array[int] = [whole.power, whole.essence, unit.power, unit.essence]
	var worn: Array[Condition] = []
	for file: String in ["blaze", "spark", "miasma", "night", "entanglement", "fracture"]:
		worn.append(load("res://characters/conditions/%s.tres" % file) as Condition)
	for one: Entity in [unit, foe, mate]:
		one.add_stacks(&"fire", 3)
		one.add_stacks(&"bolt", 2)
		one.adorn(worn[0], 2, 2)
	hud.cards.refresh()
	hud.queue.show_order(unit, battle.cycle.queue())
	await _frames(3)
	var first: Badge = stacks.get_child(0) as Badge
	var edge: float = card.get_global_rect().position.y
	_expect(stacks.visible and chips.visible and stacks.get_child_count() == 5
			and stacks.spilled == 0 and first.diameter == EntityView.ICON_SIZE
			and not first.letter.is_empty() and chips.get_child(0) is PanelContainer
			and not lines.is_ancestor_of(stacks) and not hold.is_ancestor_of(chips)
			and stacks.get_global_rect().end.y <= edge + 0.5
			and edge - stacks.get_global_rect().end.y <= PartyCards.SHELF_GAP + 0.5
			and chips.get_global_rect().end.y <= stacks.get_global_rect().position.y + 0.5
			and foe.view.stacks.get_child_count() == 5
			and foe.view.chips.position.y >= foe.view.stacks.position.y
			+ foe.view.stacks.size.y and card.size == PartyCards.CARD_SIZE,
			"a few stacks stand one icon each at full size on a line of their own and the "
			+ "Conditions by name on another: over an ally's card, the stacks on its top edge "
			+ "and the Conditions over them; under an enemy's Life bar, the stacks first: "
			+ "%d icons at %.0f, the card's edge at %.0f, its lines ending at %.0f and %.0f"
			% [stacks.get_child_count(), first.diameter, edge, stacks.get_global_rect().end.y,
			chips.get_global_rect().end.y])
	for one: Entity in [unit, foe, mate]:
		for key: StringName in Element.KEYS:
			one.add_stacks(key, Element.STACK_CAP)
		for each: Condition in worn:
			one.adorn(each, 2, 3)
	whole.power = 20
	whole.essence = 12
	unit.power = 20
	unit.essence = 12
	hud.cards.refresh()
	hud.queue.show_order(unit, battle.cycle.queue())
	await _frames(3)
	var row: Control = lines.get_parent() as Control
	var fits: Vector2 = row.get_combined_minimum_size()
	_expect(card.size == PartyCards.CARD_SIZE and fits.x <= hold.size.x + 0.5
			and fits.y <= hold.size.y + 0.5
			and stacks.get_child_count() == Element.KEYS.size() * Element.STACK_CAP
			and stacks.spilled == 0 and chips.spilled == 0
			and not chips.get_child(0) is PanelContainer,
			"a card holding every element at its cap and %d Conditions keeps its size, every "
			% unit.worn().size() + "stack still an icon of its own and the Conditions in "
			+ "little: card %s, its lines need %s of %s" % [card.size, fits, hold.size])
	_expect(not discs.pips.visible and discs.figure() == "20 / 20" and stars.pips.visible
			and stars.pips.filled == 12 and stars.pips.size.x <= stars.gauge_wide() + 0.5
			and stars.pips.size.y < Pips.SIDES[0] and discs.size.y == PoolLine.HIGH
			and discs.size.x <= PartyCards.LINES_ROOM + 0.5,
			"a pool too long for its line is drawn smaller, and one too long at any size is "
			+ "left to its figure, the line as high as ever: Power %s, Essence %s in %.0f of "
			% [discs.figure(), stars.figure(), stars.pips.size.x] + "%.0f"
			% stars.gauge_wide())
	var floor_line: float = RoomShot.FLOOR * get_viewport().get_visible_rect().size.y
	var shelf: Control = hud.cards.card_of(mate).find_child("Shelf", true, false) as Control
	var shelf_top: float = (shelf.get_global_transform() * Rect2(Vector2.ZERO,
			shelf.size)).position.y
	_expect(shelf.size.y > 0.0 and shelf_top >= floor_line - 0.5,
			"and the marks over a card that does not lead, both lines full, stay under where "
			+ "the command screen may reach: %.0f against %.0f" % [shelf_top, floor_line])
	_expect(is_equal_approx(foe.view.health.size.x, bar_wide)
			and foe.view.plate.size.x <= maxf(plate_wide, EntityView.PLATE_ROOM) + 0.5
			and foe.view.stacks.size.x <= EntityView.PLATE_ROOM + 0.5
			and foe.view.chips.size.x <= EntityView.PLATE_ROOM + 0.5
			and foe.view.chips.size.y <= EntityView.CHIP_HIGH + 0.5,
			"an enemy's plate keeps its Life bar and stays within its room: the bar %.0f, the "
			% foe.view.health.size.x + "plate %.0f of %.0f, %d stacks counted past the line"
			% [foe.view.plate.size.x, EntityView.PLATE_ROOM, foe.view.stacks.spilled])
	_expect(foe.view.label_extent() == framed and battle.camera.room_fits(),
			"and the camera, which frames a plate with its lines of marks whether it shows them "
			+ "or not, holds its shot: %s against %s" % [foe.view.label_extent(), framed])
	var step: Control = hud.queue.get_child(0) as Control
	var portrait: Control = step.get_child(0) as Control
	var under: MarkLine = step.find_child("Stacks", true, false) as MarkLine
	var below: MarkLine = step.find_child("Chips", true, false) as MarkLine
	var roof: float = RoomShot.FOE_ROOF * get_viewport().get_visible_rect().size.y
	_expect(is_equal_approx(step.size.x, portrait.size.x) and under.visible and below.visible
			and below.position.y >= under.position.y + under.size.y
			and step.get_global_rect().end.y <= roof,
			"and a step of the turn order stays as wide as its portrait, its stacks over its "
			+ "Conditions, clear of where the camera keeps the enemies: %.0f against %.0f, down "
			% [step.size.x, portrait.size.x] + "to %.0f of %.0f" % [step.get_global_rect().end.y,
			roof])
	for one: Entity in [unit, foe, mate]:
		for key: StringName in Element.KEYS:
			one.add_stacks(key, -Element.STACK_CAP)
		for each: Condition in worn:
			one.lift(each)
	whole.power = kept[0]
	whole.essence = kept[1]
	unit.power = kept[2]
	unit.essence = kept[3]
	hud.cards.refresh()
	hud.queue.show_order(unit, battle.cycle.queue())
	await _frames(2)
	pass

# What of the command screen, as the camera sees it now, overlaps an enemy's body, plate or
# intent; empty when nothing does.
func _board_clear(battle: Battle) -> String:
	var hud: BattleHud = battle.hud
	var lens: Camera3D = get_viewport().get_camera_3d()
	var used: Vector2 = hud.board_used()
	var board: Rect2 = Rect2(hud.screen.to_screen(Vector2.ZERO), Vector2.ZERO)
	for corner: Vector2 in [Vector2(used.x, 0.0), Vector2(0.0, used.y), used]:
		board = board.expand(hud.screen.to_screen(corner))
	var found: PackedStringArray = []
	for one: Entity in battle.side(Entity.Team.FOE):
		if not one.alive():
			continue
		var across: Vector3 = lens.global_basis.x * 0.5 * one.stature()
		var feet: Vector3 = one.global_position
		var head: Vector3 = feet + Vector3.UP * one.height()
		var body: Rect2 = Rect2(lens.unproject_position(feet), Vector2.ZERO)
		for point: Vector3 in [feet - across, feet + across, head - across, head + across]:
			body = body.expand(lens.unproject_position(point))
		var parts: Array[Rect2] = [body, one.view.plate.get_global_rect()]
		if one.view.intent.visible:
			parts.append(one.view.intent.get_global_rect())
		for part: Rect2 in parts:
			if board.intersects(part):
				found.append("%s under the screen at %s" % [one.title(), part])
				break
	return ", ".join(found)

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

# Pulls a controller's trigger or pushes its stick all the way and lets it go, a value a frame,
# as a real one reports it.
func _sweep(axis: JoyAxis, toward: float) -> void:
	for share: float in [0.25, 0.5, 0.75, 1.0, 1.0, 0.75, 0.5, 0.25, 0.0]:
		var motion: InputEventJoypadMotion = InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = share * toward
		Input.parse_input_event(motion)
		await _frames(1)
	pass

# That every button sounds without being told to: the common press for any button, its own
# sound for one that names it, and what a press did in place of the common one when its handler
# sounds for itself.
func _check_presses() -> void:
	var plain: Button = Button.new()
	var named: Button = Button.new()
	var telling: Button = Button.new()
	AudioManager.give_sound(named, &"defend")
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
	_expect(_sounding(&"defend") and AudioManager.last_press == &"defend",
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

# Every key in the tree, on a pill or on a button, that does not name what presses its action on
# the device in hand.
func _stale_keys() -> PackedStringArray:
	var stale: PackedStringArray = []
	for node: Node in get_tree().root.find_children("*", "Label", true, false):
		var cap: KeyCap = node as KeyCap
		if cap == null:
			continue
		var fresh: KeyCap = KeyCap.naming(cap.action, cap.pad_action, cap.keys_text)
		if cap.text != fresh.text:
			stale.append("%s '%s'" % [cap.action, cap.text])
		fresh.free()
	for node: Node in get_tree().root.find_children("*", "Button", true, false):
		var button: PromptButton = node as PromptButton
		if button != null and not button.action.is_empty() \
				and button.prompt != Settings.hint_for(button.action):
			stale.append("%s '%s'" % [button.action, button.prompt])
	return stale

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

# The indices on the open page of the cards the acting ally may take up now, only those with a
# price when asked.
func _takeable(hud: BattleHud, priced: bool) -> Array[int]:
	var found: Array[int] = []
	for index: int in range(mini(hud._listed.size(), BattleHud.SLOTS.size())):
		var entry: MenuEntry = hud._listed[index]
		if hud._why(entry).is_empty() and (not priced or entry.action.cost > 0):
			found.append(index)
	return found
