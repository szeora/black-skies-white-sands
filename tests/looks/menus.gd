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
# (`named`), on another `member`'s, and its `deck`; the `inventory`, a `ring` someone wears and
# the Swords pocket with the sword in hand (`swords`); the
# `journal` (every quest begun, so its entries show); the `grimoire`, opened by itself as a site
# to rest at opens it, and a spell being written there (`drafting`: a new draft, its price
# and Write); the `map` (the party stood off the Tower
# and turned, so its arrow shows apart from the Tower's star, and every site to rest at found,
# so their rows and marks show); and the `system` page. Each is saved as SHOTS/name.png and
# prints a "SHOT" line; `SHOT_PSEUDO=1` writes every translated word pseudolocalised, longer and
# accented, to judge room for translations, and names every control in sight that translates
# words handed to it translated already (a "SHOT twice" line each, once); `SHOT_TIER` sets the
# graphics tier (0 Low to 3 Ultra, "keep" for the player's own; Low by default). Asked for
# `stars` (never by default), it
# walks every portrait of the Party page and prints, for each, whether any star of their
# constellation stands behind their model or its flat copy, and a map of the sky the models
# leave open, which only a window can tell (a model is not drawn headless), and how large each
# name and cognomen is drawn against the room it has (a "NAME" line each). The run deletes its
# journey and quits.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIEWS: Array[String] = ["hud", "fight", "mist", "boss", "talk", "reply", "ride", "muster",
		"unmet", "recruit", "forge", "berth", "lift", "healer", "smith", "merchant", "overlay",
		"confirm", "party", "named", "member", "deck", "inventory", "ring", "swords", "journal",
		"grimoire", "drafting", "map", "skills", "growing", "listed", "system"]
const MAP_SPOT: Vector2 = Vector2(160.0, -120.0)
const MAP_FACING: float = PI * 0.75
const FIGHTS: Dictionary[String, String] = {"fight": "Pack1", "boss": "Boss1"}
const FIGHT_FROM: float = 7.0
const FIGHT_WAIT: int = 600
const MIST_AT: float = 0.4
const UNMET_FROM: int = 5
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
			&"creation/column_1", &"creation/column_2", &"creation/gift"],
}
const ARTICLES: Array[String] = ["ring_of_might", "life_potion", "rebirth_tonic", "moon_shard"]
const WORN: Array[String] = ["blaze", "spark", "crow", "night"]
const SETTLE: int = 45
const SETTLE_TIME: float = 0.75
const WORLD_SETTLE: int = 150
const PICTURES_MOST: int = 600
const DRAFT_PURSE: int = 60
const SOON: float = 0.75
const STARS_VIEW: String = "stars"
const COVERED: float = 0.05
const MAP_STEP: int = 12
const PSEUDO_PREFIX: String = "internationalization/pseudolocalization/prefix"
const PSEUDO_SUFFIX: String = "internationalization/pseudolocalization/suffix"
const REPORT_WORDS: int = 60

# -------------------------------------------------------------------------------------------------

var _wanted: PackedStringArray = []
var _journey: String = ""
var _reported: Dictionary[String, bool] = {}

# =================================================================================================
# HOOKS
# =================================================================================================

# Shoots the pause menu's views over the world, and quits.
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
	if OS.get_environment("SHOT_PSEUDO") == "1":
		TranslationServer.pseudolocalization_enabled = true
	await _shoot_pages()
	if not _journey.is_empty():
		SaveManager.delete_journey(_journey)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Counts the frames from the world coming up to the HUD's four spell pictures being drawn, and
# prints them (Roberto, November 2026: they took too long to appear on the HUD).
func _time_pictures() -> void:
	var bar: SpellBar = (get_tree().current_scene as Overworld).hud.spells
	var frames: int = 0
	while frames < PICTURES_MOST:
		await get_tree().process_frame
		frames += 1
		var drawn: bool = true
		for slot: int in range(SpellBook.SLOTS):
			var picture: Texture2D = bar.picture_of(slot)
			drawn = drawn and picture != null and SpellStudio.drawn(picture)
		if drawn:
			break
	print("SHOT pictures: the HUD's four spell pictures are drawn by frame %d after the world "
			% frames + "comes up")
	pass

# Walks into the world on a fresh journey and shoots the pause menu's views.
func _shoot_pages() -> void:
	GameState.start_run(GameState.new_run(true))
	var run: SaveData = GameState.save_data
	_journey = run.journey
	for id: StringName in WEB_WALKS:
		var walker: Character = run.member(id)
		if walker == null:
			continue
		for key: StringName in WEB_WALKS[id]:
			walker.take_node(key)
	for article: String in ARTICLES:
		run.inventory.add(load("res://items/library/%s.tres" % article) as Article)
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	while not get_tree().current_scene is Overworld:
		await get_tree().process_frame
	if _wanted.has("hud"):
		await _time_pictures()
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
	await _shoot_fight()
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
	if stores != null and _wanted.has("swords"):
		stores.filter = InventoryTab.Filter.WEAPON
		stores.refresh(run)
		stores.take_focus()
		await _shot("swords")
		stores.filter = InventoryTab.Filter.ALL
		stores.refresh(run)
	var asked: Dictionary[StringName, int] = run.quests.duplicate()
	for quest: Quest in QuestSet.every().quests:
		run.quests[quest.key] = maxi(run.quest_stage(quest.key), 1)
	PauseMenu.open_page(&"journal")
	await _shot("journal")
	run.quests = asked
	if _wanted.has("grimoire") or _wanted.has("drafting"):
		PauseMenu.open_station_page(&"grimoire")
		await _shot("grimoire")
		var book: GrimoireTab = PauseMenu.current() as GrimoireTab
		if book != null and _wanted.has("drafting"):
			var held: int = run.inventory.currency
			run.inventory.currency = DRAFT_PURSE
			book.begin_new()
			book.set_shape(&"circle")
			book.set_element(&"fire")
			book.apply(&"divergence")
			book.apply(&"calamity")
			book.refresh(run)
			await _shot("drafting")
			run.inventory.currency = held
		PauseMenu.close()
	var stood: Vector2 = run.world_position
	var faced: float = run.world_heading
	var found: Array[StringName] = run.sites_found.duplicate()
	run.world_position = MAP_SPOT
	run.world_heading = MAP_FACING
	for node: Node in get_tree().get_nodes_in_group(RestSite.GROUP):
		if not run.knows_site((node as RestSite).key):
			run.sites_found.append((node as RestSite).key)
	PauseMenu.open_page(&"map")
	await _shot("map")
	run.world_position = stood
	run.world_heading = faced
	run.sites_found = found
	if _wanted.has("skills") or _wanted.has("growing") or _wanted.has("listed"):
		PauseMenu.open_station_page(&"skills")
		await _shot("skills")
		var skills: SkillsTab = PauseMenu.current() as SkillsTab
		if skills != null and _wanted.has("growing"):
			skills.chart.focus_on(&"creation/n_centre")
			skills.chart.zoom_on_focus(2.5)
			await _shot("growing")
			skills.chart.show_whole()
		if skills != null and _wanted.has("listed"):
			PauseMenu._turn_panel()
			await _shot("listed")
			skills.chart.focus_on(&"creation/n_centre")
			skills.chart.zoom_on_focus(2.5)
			await _shot("listed_near")
			skills.chart.show_whole()
			PauseMenu._turn_panel()
		PauseMenu.close()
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
	for view: String in ["muster", "unmet", "recruit", "forge", "berth", "lift", "healer",
			"smith", "merchant"]:
		asked = asked or _wanted.has(view)
	if not asked:
		return
	world.set_process(false)
	world.hud.prompt("")
	if _wanted.has("muster"):
		world._show(world.party_panel)
		world.party_panel.open(run)
		await _shot("muster")
		world._shut()
	if _wanted.has("unmet"):
		var everyone: Array[Character] = run.roster.duplicate()
		run.roster.resize(UNMET_FROM)
		world._show(world.party_panel)
		world.party_panel.open(run)
		await _shot("unmet")
		world._shut()
		run.roster = everyone
	if _wanted.has("recruit"):
		world._show(world.recruit_panel)
		world.recruit_panel.open(run, GameState.cast()[UNMET_FROM])
		await _shot("recruit")
		world._shut()
	if _wanted.has("forge"):
		world._show(world.tower_panel)
		world.tower_panel.open(run)
		await _shot("forge")
		world._shut()
	if _wanted.has("berth"):
		world._show(world.rest_panel)
		world.rest_panel.open(run)
		await _shot("berth")
		world._shut()
	if _wanted.has("lift"):
		world._show(world.lift_panel)
		world.lift_panel.open(0)
		await _shot("lift")
		world._shut()
	var service: ServicePanel = world.get_node("Overlay/Service") as ServicePanel
	for view: String in KEEPERS:
		if not _wanted.has(view):
			continue
		for keeper: Node in world.tower.keepers.get_children():
			if keeper is Npc and (keeper as Npc).role == KEEPERS[view]:
				world._show(service)
				service.open(run, keeper as Npc)
				await _shot(view)
				world._shut()
				break
	world.set_process(true)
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
	_report_translations(view)
	pass

# Names, while the words are pseudolocalised, every control in sight that translates words it was
# handed translated already, which come out bracketed twice (architecture §17b); each once,
# under the first view that shows it.
func _report_translations(view: String) -> void:
	if not TranslationServer.pseudolocalization_enabled:
		return
	var opens: String = ProjectSettings.get_setting(PSEUDO_PREFIX, "[")
	var closes: String = ProjectSettings.get_setting(PSEUDO_SUFFIX, "]")
	for found: Node in get_tree().root.find_children("*", "Control", true, false):
		var control: Control = found as Control
		if not control.is_visible_in_tree() or not control.can_auto_translate():
			continue
		var words: String = _source_words(control)
		var path: String = String(get_tree().root.get_path_to(control))
		if words.length() <= 2 or _reported.has(path):
			continue
		if words.begins_with(opens) and words.ends_with(closes):
			print("SHOT twice in %s: %s \"%s\"" % [view, path, words.left(REPORT_WORDS)])
			_reported[path] = true
	pass

# The words a control looks up to translate: its text, or a line edit's placeholder.
func _source_words(control: Control) -> String:
	if control is LineEdit:
		return (control as LineEdit).placeholder_text
	if control is Label:
		return (control as Label).text
	if control is Button:
		return (control as Button).text
	if control is RichTextLabel:
		return (control as RichTextLabel).text
	return ""

# Shoots a fight out in the world: the party before a pack that is after it, a blow just landed on
# one of its foes (`fight`), that foe struck down and going in mist (`mist`), and before the
# placeholder boss, its bar at the foot of the screen (`boss`). Nobody of the party can be hurt,
# and the companions keep their hands still, so the picture is the same each time.
func _shoot_fight() -> void:
	var world: Overworld = get_tree().current_scene as Overworld
	for view: String in FIGHTS:
		var pack: EnemyGroup = world.actors.get_node_or_null(FIGHTS[view]) as EnemyGroup
		var asked: bool = _wanted.has(view) or (view == "fight" and _wanted.has("mist"))
		if not asked or pack == null:
			continue
		var hero: PlayerBody = world.player
		hero.safe_for(99999.0)
		for one: Follower in world.followers.walkers():
			one.safe_for(99999.0)
			one.fights = false
		hero.global_position = world.terrain.ground_at(pack.where()
				+ pack.facing() * FIGHT_FROM)
		hero.reset_physics_interpolation()
		world.followers.regroup()
		hero.shelter(0.0)
		var toward: Vector3 = Walker.flat(pack.where() - hero.global_position).normalized()
		world.camera.face(rad_to_deg(atan2(-toward.x, -toward.z)))
		var waited: int = 0
		while not pack.hunting() and waited < FIGHT_WAIT:
			await get_tree().physics_frame
			waited += 1
		await _frames(30)
		for index: int in range(mini(pack.foes.size(), 2)):
			var hit: HitBox = HitBox.new()
			hit.damage = 9 + index * 14
			hit.wielder = hero
			pack.foes[index].take_hit(hit)
			hit.free()
		await _shot_at_once(view)
		if view == "fight" and _wanted.has("mist"):
			var last: HitBox = HitBox.new()
			last.damage = 9999
			last.wielder = hero
			pack.foes[0].take_hit(last)
			last.free()
			await get_tree().create_timer(Foe.FALL_TIME + Foe.LIE + MIST_AT).timeout
			await RenderingServer.frame_post_draw
			var path: String = OS.get_environment("SHOTS").path_join("mist.png")
			get_viewport().get_texture().get_image().save_png(path)
			print("SHOT mist: %s" % path)
		if is_instance_valid(pack):
			pack.calm()
	pass

# Saves the screen under a view's name once what was just put up has faded in, without waiting
# for the view to settle, for what stays up only a moment (the news).
func _shot_at_once(view: String) -> void:
	if not _wanted.has(view):
		return
	await get_tree().create_timer(SOON).timeout
	await RenderingServer.frame_post_draw
	var path: String = OS.get_environment("SHOTS").path_join(view + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s: %s" % [view, path])
	_report_translations(view)
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass
