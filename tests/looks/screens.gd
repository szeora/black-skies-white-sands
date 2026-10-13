extends Node

# Takes screenshots of the screens that stand outside the pause menu, for tests/look.sh (run as
# `tests/look.sh screens`, windowed; `SHOT_SIZE` 1920x1080 shows them at the size they are laid
# out for). It shoots in turn every view named in `SHOT_LIST` (split by ";", all of them by
# default): the `title` as it opens, its `menu`, the `newgame` page as it opens and with every
# question answered another way (`newpick`: a name typed, the other body, the points spread
# otherwise and the hardest difficulty chosen, the focus on an attribute's row), the saves it
# lists (`load`), and the black the game shows while a
# scene loads, the twin moons glowing in its corner (`loading`); then,
# on a fresh journey in the world, the System page's `sound`, `graphics`, `controls` and
# `access` pockets; then a fight of that journey won, as the `victory` screen fills. Each is
# saved as SHOTS/name.png and prints a "SHOT" line; `SHOT_TIER` sets the graphics tier (0 Low to
# 3 Ultra, "keep" for the player's own; Low by default). Asked for `flow` (never by default), it
# saves six frames of the title half a second apart (`flow_0` to `flow_5`), to judge what moves
# on it, which no single picture shows; asked for `fall`, nine frames a quarter second apart from
# the press that opens the menu (`fall_0` to `fall_8`): the star falling, and the Dreamer's
# constellation unravelling from where it lands. The run deletes its journey and quits.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIEWS: Array[String] = ["title", "menu", "newgame", "newpick", "load", "loading", "sound",
		"graphics", "controls", "access", "victory"]
const POCKETS: Array[String] = ["sound", "graphics", "controls", "access"]
const FLOW_VIEW: String = "flow"
const FLOW_FRAMES: int = 6
const FLOW_GAP: float = 0.5
const FALL_VIEW: String = "fall"
const FALL_FRAMES: int = 9
const FALL_GAP: float = 0.25
const SETTLE: int = 45
const SETTLE_TIME: float = 0.75
const WORLD_SETTLE: int = 150
const FILL_WAIT: float = 3.0
const FELLING: int = 9999
const PACK: String = "res://world/library/husks.tres"

# -------------------------------------------------------------------------------------------------

var _wanted: PackedStringArray = []
var _journey: String = ""

# =================================================================================================
# HOOKS
# =================================================================================================

# Shoots the title's views, the System page's pockets over the world, and a fight's close.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_wanted = OS.get_environment("SHOT_LIST").split(";", false)
	if _wanted.is_empty():
		_wanted = PackedStringArray(VIEWS)
	for view: String in _wanted:
		if not VIEWS.has(view) and not view in [FLOW_VIEW, FALL_VIEW]:
			print("SHOT no view is called '%s' (views are split by ;)" % view)
	if OS.get_environment("SHOT_TIER") != "keep":
		Settings.set_quality(int(OS.get_environment("SHOT_TIER"))
				if OS.has_environment("SHOT_TIER") else Graphics.Tier.LOW)
	await _shoot_title()
	await _shoot_pockets()
	await _shoot_victory()
	if not _journey.is_empty():
		SaveManager.delete_journey(_journey)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shoots the title as it opens, its menu, the new-game page and the list of saves.
func _shoot_title() -> void:
	if not (_wanted.has("title") or _wanted.has("menu") or _wanted.has("newgame")
			or _wanted.has("newpick") or _wanted.has("load") or _wanted.has("loading")
			or _wanted.has(FLOW_VIEW) or _wanted.has(FALL_VIEW)):
		return
	await get_tree().process_frame
	if not get_tree().current_scene is Title:
		get_tree().change_scene_to_file("res://interface/screens/title.tscn")
	while not get_tree().current_scene is Title:
		await get_tree().process_frame
	var title: Title = get_tree().current_scene as Title
	await _frames(WORLD_SETTLE)
	await _shot("title")
	if _wanted.has(FLOW_VIEW):
		await _shoot_frames(FLOW_VIEW, FLOW_FRAMES, FLOW_GAP)
	if SaveManager.latest() == null:
		SaveManager.save(GameState.new_run(), SaveEntry.Kind.AUTO, tr("The Tower"))
	title.open_menu()
	if _wanted.has(FALL_VIEW):
		await _shoot_frames(FALL_VIEW, FALL_FRAMES, FALL_GAP)
	while title.falling.falling() or not title.sky_sign.settled():
		await get_tree().process_frame
	await _shot("menu")
	if _wanted.has("newgame") or _wanted.has("newpick"):
		title._on_new()
		await _shot("newgame")
		var page: NewGamePanel = title.new_game
		page.called.text = "Roberto"
		page.called.text_changed.emit(page.called.text)
		(page.faces.get_child(1) as Button).pressed.emit()
		page.raise(Attributes.Kind.PSYCHE, 1)
		page.raise(Attributes.Kind.STRENGTH, -1)
		page.raise(Attributes.Kind.PSYCHE, 1)
		page.raise(Attributes.Kind.DEXTERITY, -1)
		(page.modes.get_child(2) as Button).pressed.emit()
		(page.scores.get_child(3).get_child(1) as Button).grab_focus()
		await _shot("newpick")
		title.open_menu()
	if _wanted.has("load"):
		title.open_saves()
		await _shot("load")
		title.open_menu()
	if _wanted.has("loading"):
		SceneManager.shade.modulate.a = 1.0
		SceneManager.moons.show()
		await _shot("loading")
		SceneManager.moons.hide()
		SceneManager.shade.modulate.a = 0.0
	pass

# Saves so many frames of whatever is on the screen a little apart, one after another, under a
# name and their number.
func _shoot_frames(view: String, count: int, gap: float) -> void:
	for index: int in range(count):
		await get_tree().create_timer(gap).timeout
		await RenderingServer.frame_post_draw
		var path: String = OS.get_environment("SHOTS").path_join("%s_%d.png" % [view, index])
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT %s_%d: %s" % [view, index, path])
	pass

# Walks into the world on a fresh journey and shoots the System page's settings pockets.
func _shoot_pockets() -> void:
	var asked: bool = false
	for pocket: String in POCKETS:
		asked = asked or _wanted.has(pocket)
	if not asked:
		return
	GameState.start_run(GameState.new_run())
	_journey = GameState.save_data.journey
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	while not get_tree().current_scene is Overworld:
		await get_tree().process_frame
	await _frames(WORLD_SETTLE)
	PauseMenu.open_page(&"system")
	var system: SystemTab = PauseMenu.current() as SystemTab
	for pocket: String in POCKETS:
		system.cycle(1)
		await _shot(pocket)
	PauseMenu.close()
	pass

# Meets a pack on a journey, fells every enemy on the first ally's turn, and shoots the result
# once its bar has filled (a fight with no journey behind it has no experience to show).
func _shoot_victory() -> void:
	if not _wanted.has("victory"):
		return
	if _journey.is_empty():
		GameState.start_run(GameState.new_run())
		_journey = GameState.save_data.journey
	GameState.start_battle(load(PACK) as Encounter, &"look", Vector2.ZERO)
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://battle/battle.tscn")
	while not get_tree().current_scene is Battle:
		await get_tree().process_frame
	await _frames(12)
	var battle: Battle = get_tree().current_scene as Battle
	battle.cycle.rush()
	while not battle.cycle.current_state is PhasePlayer:
		await get_tree().process_frame
	battle.ended.connect(GameState.finish_battle)
	var felling: Outcome = Outcome.natural()
	for foe: Entity in battle.side(Entity.Team.FOE):
		felling.blows.append(Hit.upon(foe, battle.cycle.current, FELLING))
	battle.commit(felling)
	while not battle.result_screen.visible:
		await get_tree().process_frame
	await get_tree().create_timer(FILL_WAIT).timeout
	await _shot("victory")
	pass

# Lets a view settle, for so many frames and for as long as its lines take to draw themselves,
# and saves the screen under its name, when that view was asked for.
func _shot(view: String) -> void:
	if not _wanted.has(view):
		return
	await _frames(SETTLE)
	await get_tree().create_timer(SETTLE_TIME).timeout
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
