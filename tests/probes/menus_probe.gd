extends Node

# The interface: the pause menu's pages — the Party grid and sheet, the Map's pins, the System
# page, and an Inventory in GAME.md's pockets with rings put on and a Tonic of Rebirth drunk —
# and the battle HUD after the combat interface mockup: the turn order and the round, the
# commands on a screen standing beside the acting character with their keys, never over an
# enemy or their plate, reached by the mouse and the keys; the enemy plates, the party's cards,
# picking and aiming a deed, and the reasons a command is barred.

const RING: Article = preload("res://items/library/ring_of_might.tres")
const TONIC: Article = preload("res://items/library/rebirth_tonic.tres")
const POTION: Article = preload("res://items/library/life_potion.tres")

var _fails: int = 0

# Runs the pause menu and the battle HUD checks.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(2)
	await _check_pages()
	await _check_hud()
	print("MENUS done fails=%d" % _fails)
	get_tree().quit()
	pass

# That every pause page opens and does its work on a journey with a few recruits.
func _check_pages() -> void:
	GameState.start_run(GameState.new_run())
	var run: SaveData = GameState.save_data
	for id: StringName in [&"aeron", &"elinor", &"idris", &"veyrath", &"wyn"]:
		run.recruit(Character.template(id))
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
			and listed == PackedStringArray(["Party", "Inventory", "Journal", "Map", "System"])
			and PauseMenu.choices.get_child(0).has_focus(),
			"pause opens the overlay, the pages listed down the left: %s" % ", ".join(listed))
	var right: PackedStringArray = []
	for line: Node in PauseMenu.summary.find_children("*", "Label", true, false):
		right.append((line as Label).text)
	_expect(" | ".join(right).begins_with("Day %d" % run.day)
			and " | ".join(right).contains(run.leader().display_name),
			"the day, the Sora and the party down the right: %s" % " | ".join(right))
	var ticks: int = world.get_tree().get_frame()
	var clock: float = world.sea.tide
	await _frames(12)
	_expect(world.player.holds().has(PlayerBody.Hold.MENU) and not world.player.touchable()
			and not is_equal_approx(world.sea.tide, clock) and not AudioManager.muffled(),
			"the world runs on beneath it, the party held still and out of any pack's reach: "
			+ "the tide from %.2f to %.2f over %d frames" % [clock, world.sea.tide,
			world.get_tree().get_frame() - ticks])
	PauseMenu.open_page(&"system")
	await _frames(2)
	_expect(PauseMenu.paging() and PauseMenu.page.visible and get_tree().paused
			and PauseMenu._current != null and PauseMenu._current.key == &"system",
			"choosing System opens its page whole, and only now is the game paused")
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
	await _frames(1)
	var widest: int = 0
	var cells: int = 0
	var kin_rows: bool = true
	var greyed: bool = true
	for row: Node in sheet.rows.get_children():
		widest = maxi(widest, row.get_child_count())
		cells += row.get_child_count()
		var races: Array[Race] = []
		for cell: Node in row.get_children():
			var shown: Character = sheet.cells(run)[cells - row.get_child_count()
					+ cell.get_index()]
			if not races.has(shown.race):
				races.append(shown.race)
			var portrait: TextureRect = cell.get_child(0).get_child(0) as TextureRect
			greyed = greyed and ((portrait.material != null) != shown.in_party)
		kin_rows = kin_rows and races.size() == 1
	_expect(sheet != null and cells == run.roster.size() - 1 and widest == 4 and kin_rows,
			"the Party page rows everyone but the Dreamer by race, four across: %d in %d rows"
			% [cells, sheet.rows.get_child_count()])
	_expect(greyed, "those marching in colour, those at the tower in greys")
	var chief: Character = run.leader()
	sheet.take_focus()
	await _frames(2)
	var first_card: FlipCard = sheet.cards.get_child(0) as FlipCard
	_expect(sheet.cards.get_child_count() >= 3 and first_card != null
			and first_card.kind == "Race card" and not sheet.inspecting()
			and first_card.focus_mode == Control.FOCUS_NONE and not first_card.turned(),
			"the sheet opens on its cards, race, class and archetype, face up, the keys left on "
			+ "the portraits: %d cards" % sheet.cards.get_child_count())
	_press(&"ui_down")
	await _frames(2)
	var on: Control = get_viewport().gui_get_focus_owner()
	_expect(on != null and sheet.rows.is_ancestor_of(on) and sheet.shown() != chief,
			"moving the focus to another portrait shows their sheet: %s"
			% (sheet.shown().display_name if sheet.shown() != null else "nobody"))
	_press(&"ui_accept")
	await _frames(2)
	var card_on: FlipCard = get_viewport().gui_get_focus_owner() as FlipCard
	_expect(sheet.inspecting() and card_on != null,
			"pressing it crosses into their sheet, on the first card")
	await _frames(20)
	_expect(card_on != null and card_on.turned() and card_on.back_text.contains("✦"),
			"which turns over to show what it gives: %s" % (card_on.back_text.left(60)
			if card_on != null else ""))
	_press(&"cancel")
	await _frames(2)
	on = get_viewport().gui_get_focus_owner()
	_expect(not sheet.inspecting() and PauseMenu.paging() and on != null
			and sheet.rows.is_ancestor_of(on),
			"and Q returns to the portraits, the page still open")
	sheet.show_member(chief)
	await _frames(1)
	var sheet_text: String = sheet.lines.text
	_expect(sheet_text.contains("Vanquisher of the Night") and sheet_text.contains("[color=#")
			and sheet_text.contains("Guard") and not sheet_text.contains("Ferocity"),
			"the Dreamer's sheet shows the cognomen, coloured attributes and the fundamentals")
	_expect(sheet_text.contains("Actions:") and not sheet_text.contains("Spells:")
			and not sheet_text.contains("Defiances:"), "and what they can do")
	_expect(sheet.slots.get_child_count() == 3, "the outfit, the ring, and where to change it")
	await _check_stores(run)
	await _check_system()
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
	Input.joy_connection_changed.emit(0, false)
	await _frames(1)
	_expect(PauseMenu.active and get_tree().paused, "a controller coming loose pauses the game")
	PauseMenu.close()
	Input.joy_connection_changed.emit(0, true)
	await _frames(1)
	_expect(not PauseMenu.active, "and one plugged in again leaves it be")
	pass

# That the Inventory keeps GAME.md's pockets, puts a ring on whoever is shown, heals with a
# potion, and opens the respec when a Tonic of Rebirth is drunk.
func _check_stores(run: SaveData) -> void:
	run.inventory.add(RING)
	run.inventory.add(TONIC)
	PauseMenu._show_tab(&"stores")
	await _frames(1)
	var stores: InventoryTab = PauseMenu._find(&"stores") as InventoryTab
	var pockets: PackedStringArray = []
	for mark: Node in stores.tabs.get_children():
		pockets.append((mark as Button).text)
	_expect(pockets == PackedStringArray(["All", "Rings", "Consumables", "General", "Mystic",
			"Key"]), "the bag's pockets are GAME.md's: %s" % pockets)
	_expect(PauseMenu.heading.text == "Inventory"
			and PauseMenu.get_node_or_null("Root/Page/Frame/Strip") == null,
			"an open page carries its name, with no row of pages to turn: the overlay is where "
			+ "pages are chosen: %s" % PauseMenu.heading.text)
	var order: Array[Character] = stores.bearers()
	var marching: int = run.party().size()
	var kin_after: bool = true
	for index: int in range(marching, order.size()):
		kin_after = kin_after and not order[index].in_party
	_expect(stores.shown() == run.leader() and order[0] == run.leader()
			and order.size() == run.roster.size() and kin_after,
			"the Inventory's reel starts on the Dreamer, the party first and the tower after")
	var caps: PackedStringArray = []
	for part: Node in stores.reel.get_children():
		if part is PanelContainer:
			caps.append(((part as PanelContainer).get_child(0) as Label).text)
	_expect(stores.reel.get_child_count() == 5
			and caps == PackedStringArray([Settings.label_for(&"focus_left"),
			Settings.label_for(&"focus_right")]),
			"the one either side smaller, beside the key that brings them in: %s" % ", ".join(caps))
	_press(&"focus_right")
	await _frames(2)
	_expect(stores.shown() == order[1], "the key turns the reel to the next: %s"
			% stores.shown().display_name)
	_press(&"focus_left")
	await _frames(2)
	_expect(stores.shown() == order[0], "and back")
	var pocket: InventoryTab.Filter = stores.filter
	_press(&"tab_right")
	await _frames(2)
	_expect(stores.filter != pocket, "the freed page keys turn the pockets now")
	stores.filter = InventoryTab.Filter.ALL
	var aeron: Character = run.member(&"aeron")
	stores._shown = aeron
	stores.filter = InventoryTab.Filter.RING
	stores.refresh(run)
	await _frames(1)
	var row: HBoxContainer = _row_named(stores, "Ring of Might")
	_expect(row != null and (row.get_child(1) as Button).text.begins_with("Put on"),
			"the Rings pocket offers the ring to whoever is shown")
	var had: int = aeron.rings.size()
	(row.get_child(1) as Button).pressed.emit()
	await _frames(1)
	_expect(aeron.rings.size() == had + 1 and aeron.rings.back().article == RING,
			"and puts it on Aeron beside the ring he wore")
	stores.refresh(run)
	await _frames(1)
	var worn: HBoxContainer = _row_named(stores, "Ring of Might")
	_expect(worn != null and (worn.get_child(0) as Label).text.contains("worn by Aeron"),
			"it stays listed, saying who wears it")
	var filled: int = 0
	for slot: Node in stores.slots.get_children():
		filled += 0 if (slot as Button).text == "—" else 1
	_expect(stores.slots.get_child_count() == Character.RING_SLOTS and filled == had + 1,
			"five ring slots stand in a row under him, %d filled" % filled)
	var might: Item = aeron.rings.back()
	(stores.slots.get_child(had) as Button).pressed.emit()
	await _frames(1)
	_expect(not aeron.rings.has(might) and run.inventory.holds(RING) > 0,
			"and pressing a worn one's slot takes it off into the bag")
	stores.filter = InventoryTab.Filter.RING
	stores.filter = InventoryTab.Filter.CONSUMABLE
	var trev: Character = run.member(&"idris")
	trev.hurt = 20
	stores._shown = trev
	stores.refresh(run)
	await _frames(1)
	var held: int = run.inventory.holds(POTION)
	var sip: HBoxContainer = _row_named(stores, "Life Potion")
	(sip.get_child(1) as Button).grab_focus()
	await _frames(1)
	_press(&"ui_accept")
	await _frames(2)
	var kept: Control = get_viewport().gui_get_focus_owner()
	_expect(kept != null and stores.is_ancestor_of(kept),
			"E on a button whose row is rebuilt keeps the focus in the page: %s" % kept)
	_expect(trev.hurt == 4 and run.inventory.holds(POTION) == held - 1,
			"a potion mends Idris outside battle: %d hurt left" % trev.hurt)
	var veyrath: Character = run.member(&"veyrath")
	veyrath.level_up(Attributes.Kind.STRENGTH)
	stores._shown = veyrath
	stores.refresh(run)
	await _frames(1)
	var drink: HBoxContainer = _row_named(stores, "Tonic of Rebirth")
	(drink.get_child(1) as Button).pressed.emit()
	await _frames(1)
	var choices: PackedStringArray = []
	for button: Node in stores.rows.find_children("*", "Button", true, false):
		choices.append((button as Button).text)
	_expect(choices.has("Wizard") and choices.has("Barbarian"),
			"drinking the Tonic offers the classes and the archetypes: %s" % choices)
	for button: Node in stores.rows.find_children("*", "Button", true, false):
		if (button as Button).text == "Wizard":
			(button as Button).pressed.emit()
	await _frames(1)
	for button: Node in stores.rows.find_children("*", "Button", true, false):
		if (button as Button).text == "Warlock":
			(button as Button).pressed.emit()
			break
	await _frames(1)
	_expect(veyrath.vocation.display_name == "Wizard" and veyrath.archetype().display_name
			== "Warlock" and veyrath.level == 1 and run.inventory.holds(TONIC) == 0,
			"and Veyrath is reborn a Wizard Warlock at level one, the tonic spent")
	stores.filter = InventoryTab.Filter.ALL
	pass

# That the map draws its marks and that pins are set, lifted and kept by the run.
func _check_map(run: SaveData) -> void:
	PauseMenu._show_tab(&"map")
	await _frames(2)
	var atlas: MapTab = PauseMenu._find(&"map") as MapTab
	_expect(atlas != null and atlas.map.marks.size() == 2,
			"the Map page marks the tower and the party")
	_expect(atlas.map.pinning, "and takes pins where the mouse goes")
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
	_expect(run.map_pins.size() == 2 and not atlas.wipe.disabled, "two pins stand")
	GameState.save(3)
	var kept: SaveData = SaveManager.load_slot(3)
	_expect(kept != null and kept.map_pins.size() == 2, "and the save carries them home")
	SaveManager.delete(3)
	atlas.wipe.pressed.emit()
	await _frames(1)
	_expect(run.map_pins.is_empty() and atlas.wipe.disabled, "and one button lifts them all")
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
	_expect(run.map_pins.size() == 1 and run.map_pins[0].distance_to(map.place_of(spot)) < 1.0,
			"while a click that does not drag sets a pin where it lands")
	atlas.whole.pressed.emit()
	_expect(is_equal_approx(map.zoom, 1.0), "and one button shows the whole map again")
	run.map_pins.clear()
	pass

# A mouse button event at a point of a control.
func _button(index: MouseButton, down: bool, at: Vector2) -> InputEventMouseButton:
	var made: InputEventMouseButton = InputEventMouseButton.new()
	made.button_index = index
	made.pressed = down
	made.position = at
	return made

# That the save slots read, save and load, and that the settings pages work.
func _check_system() -> void:
	for mark: StringName in Settings.LOOKS:
		Settings.set_look(mark, true)
	PauseMenu._show_tab(&"system")
	await _frames(1)
	var system: SystemTab = PauseMenu._find(&"system") as SystemTab
	var named: PackedStringArray = []
	for pip: Node in system.strip.get_children():
		named.append((pip as Button).text)
	print("system pockets ", named)
	_expect(system.strip.count() == 6 and named[0] == "Saves" and named[-1] == "Leave",
			"System keeps a pocket for each thing: %s" % named)
	_expect(system.files.get_child_count() == SystemTab.SLOTS,
			"the first pocket lists every save slot")
	var row: HBoxContainer = system.files.get_child(GameState.slot - 1) as HBoxContainer
	(row.get_child(1) as Button).pressed.emit()
	await _frames(1)
	_expect(system.note.text.contains("Saved to slot"), "and saves into one: %s" % system.note.text)
	_expect(SaveManager.is_playable(GameState.slot), "which reads back as a journey")
	system.cycle(2)
	await _frames(1)
	var looks: LooksPage = system.strip.current() as LooksPage
	_expect(looks != null and looks.visible
			and looks.effects.get_child_count() == Settings.LOOKS.size(),
			"the Graphics pocket toggles every night effect")
	var sky: GameEnvironment = _vista()
	_expect(sky != null and sky.environment.ssao_enabled,
			"the world wears ambient occlusion by default")
	var pip: CheckButton = looks.effects.get_child(0) as CheckButton
	pip.button_pressed = false
	await _frames(2)
	_expect(not Settings.ambient_occlusion and sky != null and not sky.environment.ssao_enabled,
			"and turning it off reaches the world environment at once")
	pip.button_pressed = true
	await _frames(2)
	_expect(Settings.ambient_occlusion and sky.environment.ssao_enabled, "and back on again")
	var graded: int = Settings.quality
	var aura: bool = Settings.ambient_occlusion
	looks.quality.item_selected.emit(Settings.LOW)
	await _frames(2)
	_expect(looks.quality.item_count == Settings.QUALITIES.size() and Settings.quality == Settings.LOW
			and not sky.environment.volumetric_fog_enabled
			and get_viewport().screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED
			and Settings.draw_reach() < 1.0,
			"the Quality picker sets Low: fewer lines, no haze in the air, no smoothing, less drawn")
	looks.quality.item_selected.emit(Settings.HIGH)
	await _frames(2)
	_expect(Settings.quality == Settings.HIGH and sky.environment.volumetric_fog_enabled
			and get_viewport().screen_space_aa == Viewport.SCREEN_SPACE_AA_SMAA
			and Settings.draw_reach() == 1.0, "and High brings them back")
	Settings.set_quality(graded)
	Settings.set_look(&"ambient_occlusion", aura)
	_expect(sky.compositor == null or sky.compositor.compositor_effects.is_empty(),
			"and nothing is painted over the world: the picture is the renderer's own")
	system.cycle(1)
	await _frames(1)
	_expect(system.strip.current() is KeysPage, "the next pocket holds the key mapping")
	system.cycle(1)
	await _frames(1)
	var speech: LanguagePage = system.strip.current() as LanguagePage
	var spoken: String = Settings.language
	Settings.set_language("xx")
	_expect(speech != null and speech.choice.item_count == Settings.languages().size()
			and speech.choice.get_item_text(0) == "English" and Settings.language == spoken
			and spoken == Settings.LANGUAGE_DEFAULT,
			"then the language, English until a translation is added, a language without one "
			+ "refused")
	system.cycle(-4)
	await _frames(1)
	for mark: StringName in Settings.LOOKS:
		Settings.set_look(mark, true)
	PauseMenu.open_settings()
	await _frames(2)
	var panel: SettingsWindow = PauseMenu.settings_window
	_expect(panel.visible and panel.strip.count() == 4,
			"the title's settings panel holds the same four pages")
	panel.cycle(1)
	await _frames(1)
	_expect(panel.strip.current() is LooksPage, "and turns them the same way")
	PauseMenu._on_settings_closed()
	await _frames(1)
	_expect(not panel.visible, "and closes again")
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

# That the battle HUD follows the mockup and walks: turn order, round, commands with keys,
# plates, cards, a deed picked and aimed along the enemies, and a barred command explained.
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
	_expect(unit != null and unit.team == Entity.Team.ALLY and hud.commands.visible,
			"an ally's turn opens with the commands up: %s" % (unit.title() if unit != null
			else "nobody"))
	_expect(hud.attack_button.text == "Attack" and hud.action_button.text == "Actions"
			and hud.item_button.text == "Item" and hud.done.text == "End Turn",
			"Attack, Actions, Item and End Turn")
	await _frames(120)
	var lens: Camera3D = get_viewport().get_camera_3d()
	var chest: Vector2 = lens.unproject_position(unit.global_position
			+ Vector3.UP * unit.height() * RoomShot.CHEST_SHARE)
	var stacked: bool = true
	var order: Array[Button] = [hud.attack_button, hud.action_button, hud.item_button, hud.done]
	for index: int in range(1, order.size()):
		stacked = stacked and order[index].position.y > order[index - 1].position.y \
				and is_equal_approx(order[index].position.x, order[index - 1].position.x)
	var first_at: Vector2 = hud.screen.to_screen(hud.attack_button.position
			+ hud.attack_button.size * 0.5)
	var frame: Vector2 = get_viewport().get_visible_rect().size
	_expect(stacked and hud.screen.visible and first_at.x > chest.x
			and first_at.x < frame.x * 0.75 and absf(first_at.y - chest.y) < frame.y * 0.35,
			"listed one under another on a screen standing just right of them: the actor's "
			+ "chest at %s, Attack at %s" % [chest.round(), first_at.round()])
	_expect(battle.camera.room_fits() and _board_clear(battle).is_empty(),
			"and the camera frames it clear of every enemy and their plate: %s"
			% _board_clear(battle))
	var alone: bool = true
	for one: Entity in battle.side(Entity.Team.ALLY):
		var mate: Vector3 = one.global_position + Vector3.UP * one.height() * 0.6
		if one != unit and not lens.is_position_behind(mate):
			alone = alone and not Rect2(Vector2.ZERO, frame).has_point(
					lens.unproject_position(mate))
	_expect(alone, "close over their shoulder, with no other ally in the shot")
	var pointer: Vector2 = get_tree().root.get_final_transform() * hud.screen.to_screen(
			hud.action_button.position + hud.action_button.size * 0.5)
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
	_expect(hud.page_shown() == Entity.ACTION_GROUP and hud.column.visible,
			"a click on Actions, carried through the screen's plane, opens them")
	hud.open_root()
	await _frames(2)
	_press(&"ui_down")
	await _frames(2)
	_expect(hud.board.gui_get_focus_owner() == hud.action_button,
			"and the keys walk the commands on the screen: %s" % hud.board.gui_get_focus_owner())
	var first: PanelContainer = hud.queue.get_child(0).get_child(0) as PanelContainer
	var skin: StyleBoxFlat = first.get_theme_stylebox(&"panel") as StyleBoxFlat
	var face: TextureRect = first.find_child("Face", true, false) as TextureRect
	_expect(face != null and face.texture == unit.portrait_image()
			and skin.border_color == Palette.GOLD and skin.border_width_top == 4,
			"the turn order leads with the actor's portrait, edged in gold")
	_expect(hud.tally.text == "Round 1", "the round under it: %s" % hud.tally.text)
	await _frames(24)
	var cards: Array[Node] = hud.cards.get_children()
	var lead: PanelContainer = hud.cards.card_of(unit)
	_expect(cards.size() == 4 and hud.cards.leading() == unit and lead.scale == Vector2.ONE
			and is_equal_approx(lead.position.x + lead.size.x, hud.cards.size.x),
			"four portrait cards, the acting ally's leading at the right edge: %s leads, %s at %s"
			% [hud.cards.leading().title(), lead.size, lead.position])
	var spirit: Label = lead.find_child("Spirit", true, false) as Label
	_expect(spirit.text.contains(" pw ") and spirit.text.contains(" es ")
			and spirit.text.ends_with(" gd"), "each card reads its pools: %s" % spirit.text)
	battle.shift_focus(1)
	await _frames(30)
	var next: Entity = battle.watched
	var slid: PanelContainer = hud.cards.card_of(next)
	_expect(next != unit and hud.cards.leading() == next and slid.scale == Vector2.ONE
			and lead.scale.x < 1.0 and lead.position.x < slid.position.x,
			"watching another ally slides that card to the lead")
	battle.focus(unit)
	await _frames(30)
	var foe: Entity = battle.side(Entity.Team.FOE)[0]
	_expect(foe.view.plate.visible
			and foe.view.tally.text == "%d / %d" % [foe.life, foe.vitals().life]
			and foe.view.health.value == foe.life and foe.view.intent.text.contains(" > "),
			"every enemy wears a name and Life bar and says its intent: "
			+ "%s / %s" % [foe.view.tally.text, foe.view.intent.text])
	_expect(not unit.view.plate.visible, "the party's own plates stay off: their cards say it all")
	_press(&"command_action")
	await _frames(120)
	_expect(hud.column.visible and not hud.commands.visible and hud.heading.text == "Actions"
			and battle.camera.browsing and _board_clear(battle).is_empty(),
			"1 opens the Actions, the camera making room for the longer page: %s"
			% _board_clear(battle))
	var rows: int = 0
	for card: Node in hud.entries.get_children():
		var spot: Rect2 = (card as Control).get_global_rect()
		rows += 1 if hud.deck.get_global_rect().intersects(spot.grow(-2.0)) else 0
	_expect(rows == BattleHud.DECK_ROWS and hud.entries.get_child_count() > rows,
			"%d cards in view at a time of %d, the rest scrolled to" % [rows,
			hud.entries.get_child_count()])
	var pick: int = 0
	for index: int in range(hud.entries.get_child_count()):
		if (hud.entries.get_child(index) as DeedCard).summary.contains("damage"):
			pick = index
			break
	var entry: DeedCard = hud.entries.get_child(pick) as DeedCard
	var faces: String = " / ".join(entry.find_children("*", "Label", true, false).map(
			func(line: Label) -> String: return line.text))
	_expect(entry != null and faces.contains(" / ONE ENEMY / ") and faces.contains(" Power")
			and entry.summary.contains("damage") and entry.size.x > entry.size.y * 3.0,
			"laid out as wide cards, one above the other, with their price and what they do: "
			+ "%s | %s" % [faces, entry.summary])
	entry.grab_focus()
	await _frames(1)
	var boxes: PackedStringArray = []
	for box: Node in hud.glossary.get_children():
		boxes.append((box.find_children("*", "Label", true, false)[0] as Label).text)
	var room: float = maxf(hud.column.get_combined_minimum_size().y, BattleHud.GLOSSARY_LEAST)
	_expect(hud.glossary.visible and ", ".join(boxes).contains("Empowered")
			and ", ".join(boxes).contains("Dexterity")
			and hud.glossary.get_combined_minimum_size().y <= room + 1.0,
			"and its keywords explained beside the page, as many as its room holds, the pools "
			+ "last: %s" % ", ".join(boxes))
	var plain: String = entry.summary
	_press(&"command_empower")
	await _frames(2)
	var strong: DeedCard = hud.entries.get_child(pick) as DeedCard
	var priced: String = " / ".join(strong.find_children("*", "Label", true, false).map(
			func(line: Label) -> String: return line.text))
	_expect(hud.empowering() and hud.empower.button_pressed and strong.title.contains("empowered")
			and priced.contains("Essence") and strong.summary != plain,
			"3 turns the page's cards into their empowered forms, priced in Essence too: %s | %s"
			% [priced, strong.summary])
	_press(&"command_empower")
	await _frames(2)
	_expect(not hud.empowering() and (hud.entries.get_child(pick) as DeedCard).summary == plain,
			"and 3 again turns them back")
	entry = hud.entries.get_child(pick) as DeedCard
	entry.pressed.emit()
	await _frames(4)
	_expect(battle.controller.deed != null and battle.controller.aimed != null
			and battle.controller.aimed.team == Entity.Team.FOE and not battle.controller.empowering,
			"picking an Action that deals damage aims it at an enemy")
	_expect(not hud.commands.visible and not hud.column.visible and not hud.screen.visible
			and hud.board.gui_get_focus_owner() == null and hud.hint.text.contains("confirm"),
			"and the whole menu steps aside, leaving only the aim and its keys: %s" % hud.hint.text)
	_expect(unit.view.body.resting() == EntityView.READY_POSES[battle.controller.deed.pose],
			"the actor readies it, in the pose the Action is readied with: %s"
			% unit.view.body.resting())
	await _frames(120)
	var target_at: Vector2 = lens.unproject_position(battle.controller.aimed.global_position
			+ Vector3.UP * battle.camera.aim_chest)
	var near: float = Walker.flat(lens.global_position - unit.global_position).length()
	_expect(near < 2.5 and absf(target_at.x - frame.x * 0.5) < frame.x * 0.08,
			"the camera draws in behind their shoulder, the aim in the middle: %.1f m back, %s"
			% [near, target_at.round()])
	var was: Entity = battle.controller.aimed
	_press(&"move_right")
	await _frames(20)
	var aimed: Entity = battle.controller.aimed
	var facing: Vector3 = -unit.global_basis.z
	var toward: Vector3 = Walker.flat(aimed.global_position - unit.global_position).normalized()
	_expect(aimed != was and aimed.view.glow() == EntityView.Glow.HOVER and aimed.view.marked(),
			"right walks the aim to the next enemy, marked on its chest")
	_expect(Walker.flat(facing).normalized().dot(toward) > 0.95,
			"and the actor turns to face it: %.2f" % Walker.flat(facing).normalized().dot(toward))
	await _frames(120)
	target_at = lens.unproject_position(aimed.global_position + Vector3.UP
			* battle.camera.aim_chest)
	_expect(absf(target_at.x - frame.x * 0.5) < frame.x * 0.08,
			"and the camera swings round with it: %s" % target_at.round())
	_press(&"cancel")
	await _frames(2)
	_expect(battle.controller.deed == null and hud.column.visible
			and hud.board.gui_get_focus_owner() is DeedCard
			and unit.view.body.resting().is_empty(), "Q drops the aim, back on the page and its card")
	_press(&"command_empower")
	await _frames(2)
	(hud.entries.get_child(0) as DeedCard).pressed.emit()
	await _frames(2)
	_expect(battle.controller.deed != null and battle.controller.empowering,
			"a card taken up while Empower is on is aimed in its empowered form")
	_press(&"cancel")
	await _frames(2)
	_press(&"command_empower")
	await _frames(2)
	_press(&"cancel")
	await _frames(2)
	_expect(hud.commands.visible, "and again goes back to the commands")
	var power: int = unit.power
	var target: Entity = battle.side(Entity.Team.FOE)[0]
	hud.open_group(0)
	await _frames(1)
	(hud.entries.get_child(0) as Button).pressed.emit()
	await _frames(2)
	target.picked.emit(target)
	var settle: int = 0
	while battle.runner.busy() and settle < 600:
		await _frames(1)
		settle += 1
	_expect(unit.power == power - 1, "clicking an enemy's plate commits the Action there")
	await _frames(4)
	_expect(battle.cycle.current == unit and hud.commands.visible,
			"and the turn stays, back on the commands")
	_press(&"command_attack")
	await _frames(2)
	_expect(hud.page_shown() == BattleHud.ATTACK_PAGE and hud.column.visible
			and hud.empower.is_visible_in_tree()
			and (hud.board.gui_get_focus_owner() as DeedCard) != null,
			"2 opens the Attack's own card, with Empower beside it")
	_press(&"ui_accept")
	await _frames(2)
	_expect(battle.controller.deed == unit.attack(), "and taking the card aims the Attack")
	power = unit.power
	_press(&"select")
	await _frames(2)
	settle = 0
	while battle.runner.busy() and settle < 600:
		await _frames(1)
		settle += 1
	await _frames(4)
	_expect(unit.power == power - 1 and battle.cycle.current == unit and hud.commands.visible,
			"struck, a Power spent, the turn still going: %d left" % unit.power)
	unit.power = 0
	await _frames(30)
	_expect(battle.cycle.current == unit,
			"and a turn with nothing left to spend waits for End Turn")
	hud.open_root()
	await _frames(1)
	_expect(not hud.item_button.disabled or Use.stocked(unit).is_empty(),
			"the Item command follows the bag")
	_press(&"end_turn")
	await _frames(4)
	_expect(battle.cycle.current != unit, "End Turn hands the turn on, to %s"
			% (battle.cycle.current.title() if battle.cycle.current != null else "nobody"))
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
func _row_named(stores: InventoryTab, called: String) -> HBoxContainer:
	for child: Node in stores.rows.get_children():
		var row: HBoxContainer = child as HBoxContainer
		if row != null and (row.get_child(0) as Label).text.begins_with(called):
			return row
	return null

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

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
