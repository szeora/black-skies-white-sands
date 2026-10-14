extends Node

# Takes screenshots of the interface for tests/look.sh, which runs it windowed (`SHOT_SIZE`
# 1920x1080 shows it at the size it is laid out for). It starts a fresh journey with a few recruits
# and things in the bag, walks into the world, and shoots in turn every view named in `SHOT_LIST`
# (split by ";", all of them by default): the world's `hud` with a prompt up, two notices of things
# taken and a line of news; a conversation with a companion, on its first line (`talk`), on the
# Dreamer's answer (`reply`) and as the lift's small talk with the floor it passes named over it
# (`ride`); the Tower's panels, each opened as the game opens it (`muster`, the party; `forge`, the
# Tower's own; `berth`, the rest; `lift`, its floors; and the `healer`, the `smith` and the
# `merchant` at their service); the pause `overlay`, and over it the question put before quitting
# (`confirm`); the `party` page on the Dreamer's profile, on that of a companion with a cognomen
# (`named`), on another `member`'s, and its `deck`; the `inventory` and a `ring` someone wears; the
# `journal`; the `map` (the party stood off the Tower and turned, so its arrow shows apart from
# the Tower's star); the `system` page; then a `battle` on an ally's turn, the same `loaded`
# (every unit carrying stacks and Conditions, the acting ally's pools grown long), the same with
# the turn's banner up (`banner`) and with an action held (`aim`). Each is saved as SHOTS/name.png
# and prints a "SHOT" line; `SHOT_TIER` sets the graphics tier (0 Low to 3 Ultra, "keep" for the
# player's own; Low by default). Asked for `stars` (never by default), it walks every portrait of
# the Party page and prints, for each, whether any star of their constellation stands behind their
# model or its flat copy, and a map of the sky the models leave open, which only a window can tell
# (a model is not drawn headless), and how large each name and cognomen is drawn against the room
# it has (a "NAME" line each). The run deletes its journey and quits.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIEWS: Array[String] = ["hud", "talk", "reply", "ride", "muster", "forge", "berth", "lift",
		"healer", "smith", "merchant", "overlay", "confirm", "party", "named", "member", "deck",
		"inventory", "ring", "journal", "map", "web", "growing", "system", "battle", "loaded",
		"banner", "aim"]
const MAP_SPOT: Vector2 = Vector2(160.0, -120.0)
const MAP_FACING: float = PI * 0.75
const KEEPERS: Dictionary[String, Npc.Role] = {"healer": Npc.Role.HEALER,
		"smith": Npc.Role.SMITH, "merchant": Npc.Role.MERCHANT}
const TALKER: int = 1
const LIFT_TALK: String = "res://dialogue/library/lift_small_talk.tres"
const MEMBER: int = 9
const NAMED: int = 0
const WEB_WALKS: Dictionary[StringName, Array] = {
	&"dreamer": [&"dream/strength", &"creation/link_in", &"creation/link_out",
			&"creation/entry", &"creation/inner_1", &"creation/inner_2"],
	&"velyar": [&"creation/inner_1", &"creation/inner_2", &"creation/n_centre",
			&"creation/column_1", &"creation/column_2", &"creation/gift", &"creation/f_left"],
}
const EXPERIENCE: int = 1000
const ARTICLES: Array[String] = ["ring_of_might", "life_potion", "power_potion", "essence_potion",
		"rebirth_tonic", "grenade", "moon_shard"]
const WORN: Array[String] = ["blaze", "spark", "crow", "night"]
const SETTLE: int = 45
const SETTLE_TIME: float = 0.75
const WORLD_SETTLE: int = 150
const LONG_POOL: int = 12
const STARS_VIEW: String = "stars"
const COVERED: float = 0.05
const MAP_STEP: int = 12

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
	for view: String in _wanted:
		if not VIEWS.has(view) and view != STARS_VIEW:
			print("SHOT no view is called '%s' (views are split by ;)" % view)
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
	run.experience = EXPERIENCE
	for id: StringName in WEB_WALKS:
		var walker: Character = run.member(id)
		if walker == null:
			continue
		walker.level = mini(run.party_level(), 4)
		for key: StringName in WEB_WALKS[id]:
			walker.take_node(key)
	for article: String in ARTICLES:
		run.inventory.add(load("res://items/library/%s.tres" % article) as Article)
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	while not get_tree().current_scene is Overworld:
		await get_tree().process_frame
	await _frames(WORLD_SETTLE)
	if _wanted.has("hud"):
		var world: Overworld = get_tree().current_scene as Overworld
		world.set_process(false)
		world.hud.prompt(tr("Take %s and %d More") % [tr("Ring of Might"), 1])
		world.hud.notice_item(load("res://items/library/ring_of_might.tres") as Article, 1)
		world.hud.notice_item(load("res://items/library/life_potion.tres") as Article, 2)
		world.hud.announce(tr("%s joins you") % "Amora")
		await _shot_at_once("hud")
		world.hud.prompt("")
		world.set_process(true)
	await _shoot_talk(run)
	await _shoot_panels(run)
	PauseMenu.open()
	await _shot("overlay")
	if _wanted.has("confirm"):
		PauseMenu._ask_quit(true)
		await _shot("confirm")
		PauseMenu.confirm.dismiss()
	PauseMenu.open_page(&"party")
	await _shot("party")
	var sheet: SheetTab = PauseMenu.current() as SheetTab
	if sheet != null and _wanted.has("named"):
		sheet.show_member(sheet.cells(run)[NAMED])
		sheet.take_focus()
		await _shot("named")
	if sheet != null and _wanted.has("member"):
		sheet.show_member(sheet.cells(run)[mini(MEMBER, sheet.cells(run).size() - 1)])
		sheet.take_focus()
		await _shot("member")
	if sheet != null and _wanted.has(STARS_VIEW):
		await _check_stars(sheet, run)
	if sheet != null and _wanted.has("deck"):
		sheet.panel_wanted.emit(true)
		await _shot("deck")
		PauseMenu.back()
	PauseMenu.open_page(&"stores")
	await _shot("inventory")
	var stores: InventoryTab = PauseMenu.current() as InventoryTab
	if stores != null and _wanted.has("ring"):
		for row: Node in stores.rows.get_children():
			var held: Item = row.get_meta(&"item") as Item if row.has_meta(&"item") else null
			if held != null and held.slot() == Article.Slot.RING and stores._wearer(held) != null:
				(row as Button).grab_focus()
		await _shot("ring")
	PauseMenu.open_page(&"journal")
	await _shot("journal")
	var stood: Vector2 = run.world_position
	var faced: float = run.world_heading
	run.world_position = MAP_SPOT
	run.world_heading = MAP_FACING
	PauseMenu.open_page(&"map")
	await _shot("map")
	run.world_position = stood
	run.world_heading = faced
	if _wanted.has("web") or _wanted.has("growing"):
		PauseMenu.open_page(&"web")
		await _shot("web")
		var web: WebTab = PauseMenu.current() as WebTab
		if web != null and _wanted.has("growing"):
			web.show_member(run.member(&"velyar"))
			web.chart.focus_on(&"creation/f_left")
			await _shot("growing")
	PauseMenu.open_page(&"system")
	await _shot("system")
	PauseMenu.close()
	pass

# Shoots a conversation with a companion: its first line, the Dreamer's answer, and the lift's
# small talk with a floor named over it.
func _shoot_talk(run: SaveData) -> void:
	if not (_wanted.has("talk") or _wanted.has("reply") or _wanted.has("ride")):
		return
	var world: Overworld = get_tree().current_scene as Overworld
	var guest: Character = run.roster[TALKER]
	world.set_process(false)
	world.hud.prompt("")
	world.conversation.open(run.leader(), guest, guest.talk())
	await _shot("talk")
	world.conversation.next_line()
	await _shot("reply")
	world.conversation.close()
	world.conversation.open(run.leader(), guest, load(LIFT_TALK) as Dialogue,
			func() -> String: return tr("Going Up: %s") % LiftPanel.floor_name(3))
	await _shot("ride")
	world.conversation.close()
	world.set_process(true)
	pass

# Shoots the Tower's panels over the world, each opened as the game opens it and closed again.
func _shoot_panels(run: SaveData) -> void:
	var world: Overworld = get_tree().current_scene as Overworld
	var asked: bool = false
	for view: String in ["muster", "forge", "berth", "lift", "healer", "smith", "merchant"]:
		asked = asked or _wanted.has(view)
	if not asked:
		return
	world.set_process(false)
	world.hud.prompt("")
	if _wanted.has("muster"):
		world.party_panel.open(run)
		await _shot("muster")
		world.party_panel.hide()
	if _wanted.has("forge"):
		world.tower_panel.open(run)
		await _shot("forge")
		world.tower_panel.hide()
	if _wanted.has("berth"):
		world.rest_panel.open(run)
		await _shot("berth")
		world.rest_panel.hide()
	if _wanted.has("lift"):
		world.lift_panel.open(0)
		await _shot("lift")
		world.lift_panel.hide()
	var service: ServicePanel = world.get_node("Overlay/Service") as ServicePanel
	for view: String in KEEPERS:
		if not _wanted.has(view):
			continue
		for keeper: Node in world.tower.keepers.get_children():
			if keeper is Npc and (keeper as Npc).role == KEEPERS[view]:
				service.open(run, keeper as Npc)
				await _shot(view)
				service.hide()
				break
	world.set_process(true)
	pass

# Starts the battle scene on its own, waits for an ally's turn, and shoots it plain, loaded with
# marks and long pools, and with an action held.
func _shoot_battle() -> void:
	if not (_wanted.has("battle") or _wanted.has("loaded") or _wanted.has("banner")
			or _wanted.has("aim")):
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
	if _wanted.has("banner"):
		battle.hud.announce(tr("%s's Turn") % unit.title())
		await _shot_at_once("banner")
	if _wanted.has("aim"):
		var press: InputEventAction = InputEventAction.new()
		press.action = &"slot_1"
		press.pressed = true
		Input.parse_input_event(press)
		await _frames(WORLD_SETTLE)
		await _shot("aim")
	pass

# Walks every portrait of the Party page and prints which stars of each constellation the model
# or its flat copy hides (none should be), and then the sky they all leave open: a map of the
# chart's circle, a cell every `MAP_STEP` pixels, saying how many of the models cover it (a dot
# for none, a digit, a hash for ten or more). The chart's field and cover on that page are set
# from that map, and are set again from it when the models or their poses change.
func _check_stars(sheet: SheetTab, run: SaveData) -> void:
	var hidden: int = 0
	var reach: int = ceili(sheet.profile.chart.orbit_round / float(MAP_STEP))
	var covered: Dictionary[Vector2i, int] = {}
	var everyone: Array[Character] = [run.leader()]
	everyone.append_array(sheet.cells(run))
	for one: Character in everyone:
		sheet.show_member(one)
		await _frames(SETTLE)
		await RenderingServer.frame_post_draw
		var seen: Image = sheet.profile.figure.picture().get_image()
		var chart: SkyChart = sheet.profile.chart
		var middle: Vector2 = chart.global_position + chart.size * chart.anchor
		var behind: int = 0
		for star: Vector2 in sheet.profile.chart.stars():
			if _covers(seen, sheet, middle + star, SkyChart.STAR_SIDES[0] * 0.5):
				behind += 1
		hidden += behind
		var profile: CharacterProfile = sheet.profile
		print("NAME %s at %d points, %.0f wide in %.0f; cognomen %d points, %.0f wide" % [
				one.display_name, profile.signature.points(), profile.signature.drawn_wide(),
				profile.content.size.x * profile.naming.anchor_right,
				profile.epithet.get_theme_font_size(&"font_size"), profile.epithet.size.x])
		print("STARS %s (%s): %d stars, %d hidden" % [one.display_name, one.linger(),
				sheet.profile.chart.stars().size(), behind])
		for row: int in range(-reach, reach + 1):
			for column: int in range(-reach, reach + 1):
				var cell: Vector2i = Vector2i(column, row)
				if _covers(seen, sheet, middle + Vector2(cell * MAP_STEP), 0.0):
					covered[cell] = covered.get(cell, 0) + 1
	print("STARS hidden in all: %d" % hidden)
	for row: int in range(-reach, reach + 1):
		var line: String = ""
		for column: int in range(-reach, reach + 1):
			var count: int = covered.get(Vector2i(column, row), 0)
			var inside: bool = Vector2(column, row).length() * float(MAP_STEP) \
					<= sheet.profile.chart.orbit_round - SkyChart.STAR_CLEAR
			line += " " if not inside else ("." if count == 0 else ("#" if count > 9
					else str(count)))
		print("SKY %5d %s" % [row * MAP_STEP, line])
	sheet.show_member(run.leader())
	pass

# Whether the Party page's model or its flat copy covers a point of the screen, or any point so
# far round it.
func _covers(seen: Image, sheet: SheetTab, point: Vector2, reach: float) -> bool:
	for over: Control in [sheet.profile.figure, sheet.profile.silhouette]:
		for step: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP,
				Vector2.DOWN]:
			var spot: Vector2 = (point + step * reach - over.global_position) / over.size
			if spot.x < 0.0 or spot.y < 0.0 or spot.x >= 1.0 or spot.y >= 1.0:
				continue
			if seen.get_pixel(int(spot.x * float(seen.get_width())),
					int(spot.y * float(seen.get_height()))).a > COVERED:
				return true
	return false

# Lets a view settle, for so many frames and for as long as its lines take to draw themselves
# (a fast display runs the frames out before a tween is through), and saves the screen under its
# name, when that view was asked for.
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

# Saves the screen under a view's name once what was just put up has faded in, without waiting
# for the view to settle, for what stays up only a moment (the news, the turn's banner).
func _shot_at_once(view: String) -> void:
	if not _wanted.has(view):
		return
	await get_tree().create_timer(BattleHud.BANNER_FADE + 0.25).timeout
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
