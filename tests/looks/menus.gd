extends Node

# Takes screenshots of the interface for tests/look.sh, which runs it windowed (`SHOT_SIZE`
# 1920x1080 shows it at the size it is laid out for). It starts a fresh journey with a few
# recruits and things in the bag, walks into the world, and shoots in turn every view named in
# `SHOT_LIST` (split by ";", all of them by default): the pause `overlay`; the `party` page on the
# Dreamer's profile, on another `member`'s, and its `deck`; the `inventory`; the `journal`; the
# `map`; the `system` page; then a `battle` on an ally's turn, the same `loaded` (every unit
# carrying stacks and Conditions, the acting ally's pools grown long) and with an action held
# (`aim`). Each is saved as SHOTS/name.png and prints a "SHOT" line; `SHOT_TIER` sets the
# graphics tier (0 Low to 3 Ultra, "keep" for the player's own; Low by default). The run deletes
# its journey and quits.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIEWS: Array[String] = ["overlay", "party", "member", "deck", "inventory", "journal",
		"map", "system", "battle", "loaded", "aim"]
const MEMBER: int = 9
const RECRUITS: Array[StringName] = [&"veyrath", &"wyn"]
const ARTICLES: Array[String] = ["ring_of_might", "life_potion", "power_potion", "essence_potion",
		"rebirth_tonic", "grenade", "moon_shard"]
const WORN: Array[String] = ["blaze", "spark", "marked", "night"]
const SETTLE: int = 45
const WORLD_SETTLE: int = 150
const LONG_POOL: int = 12

# -------------------------------------------------------------------------------------------------

var _wanted: PackedStringArray = []
var _journey: String = ""

# =================================================================================================
# HOOKS
# =================================================================================================

# Shoots the pause menu's views over the world, then the battle's, and quits.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wanted = OS.get_environment("SHOT_LIST").split(";", false)
	if _wanted.is_empty():
		_wanted = PackedStringArray(VIEWS)
	if OS.get_environment("SHOT_TIER") != "keep":
		Settings.set_quality(int(OS.get_environment("SHOT_TIER"))
				if OS.has_environment("SHOT_TIER") else Graphics.Tier.LOW)
	await _shoot_pages()
	await _shoot_battle()
	if not _journey.is_empty():
		SaveManager.delete_journey(_journey)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Walks into the world on a fresh journey and shoots the pause menu's views.
func _shoot_pages() -> void:
	GameState.start_run(GameState.new_run())
	var run: SaveData = GameState.save_data
	_journey = run.journey
	for id: StringName in RECRUITS:
		run.recruit(Character.template(id))
	for article: String in ARTICLES:
		run.inventory.add(load("res://items/library/%s.tres" % article) as Article)
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	while not get_tree().current_scene is Overworld:
		await get_tree().process_frame
	await _frames(WORLD_SETTLE)
	PauseMenu.open()
	await _shot("overlay")
	PauseMenu.open_page(&"party")
	await _shot("party")
	var sheet: SheetTab = PauseMenu.current() as SheetTab
	if sheet != null and _wanted.has("member"):
		sheet.show_member(sheet.cells(run)[mini(MEMBER, sheet.cells(run).size() - 1)])
		sheet.take_focus()
		await _shot("member")
	if sheet != null and _wanted.has("deck"):
		sheet.panel_wanted.emit(true)
		await _shot("deck")
		PauseMenu.back()
	PauseMenu.open_page(&"stores")
	await _shot("inventory")
	PauseMenu.open_page(&"journal")
	await _shot("journal")
	PauseMenu.open_page(&"map")
	await _shot("map")
	PauseMenu.open_page(&"system")
	await _shot("system")
	PauseMenu.close()
	pass

# Starts the battle scene on its own, waits for an ally's turn, and shoots it plain, loaded with
# marks and long pools, and with an action held.
func _shoot_battle() -> void:
	if not (_wanted.has("battle") or _wanted.has("loaded") or _wanted.has("aim")):
		return
	GameState.save_data = null
	GameState.battle_request = null
	get_tree().change_scene_to_file("res://battle/battle.tscn")
	while not get_tree().current_scene is Battle:
		await get_tree().process_frame
	await _frames(12)
	var battle: Battle = get_tree().current_scene as Battle
	battle.cycle.rush()
	while not battle.cycle.current_state is PhasePlayer:
		await get_tree().process_frame
	await _frames(WORLD_SETTLE)
	await _shot("battle")
	var unit: Entity = battle.cycle.current
	for one: Entity in battle.units():
		one.add_stacks(&"fire", 3)
		one.add_stacks(&"bolt", 2)
		for file: String in WORN.slice(0, 2 if one != unit else WORN.size()):
			one.adorn(load("res://characters/conditions/%s.tres" % file) as Condition, 2, 2)
	unit.vitals().power = LONG_POOL
	unit.vitals().essence = LONG_POOL
	unit.power = LONG_POOL
	unit.essence = LONG_POOL - 2
	battle.hud.cards.refresh()
	battle.hud.queue.show_order(unit, battle.cycle.queue())
	await _shot("loaded")
	if _wanted.has("aim"):
		var press: InputEventAction = InputEventAction.new()
		press.action = &"slot_1"
		press.pressed = true
		Input.parse_input_event(press)
		await _frames(WORLD_SETTLE)
		await _shot("aim")
	pass

# Lets a view settle and saves the screen under its name, when that view was asked for.
func _shot(view: String) -> void:
	if not _wanted.has(view):
		return
	await _frames(SETTLE)
	await RenderingServer.frame_post_draw
	var path: String = OS.get_environment("SHOTS").path_join(view + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s: %s" % [view, path])
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass
