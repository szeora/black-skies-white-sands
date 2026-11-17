class_name Overworld
extends ExplorationArea

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SORA_CACHE: PackedScene = preload("res://world/sora_cache.tscn")
const FADE_BAND: float = 8.0
const FADE_STEP: float = 0.05
const RESPITE: float = 2.0
const WADE_LIMIT: float = 0.2
const PACK_STEEP: float = 40.0
const ASHORE_STEP: float = 1.0
const ASHORE_DEPTH: float = 0.3
const BED_CHECK: float = 0.5
const BEDS: Array[StringName] = [&"forest", &"mountains", &"sands"]
const PLACES: Array[String] = ["The Forest", "The Mountains", "The White Desert"]
const TALK_REACH: float = 2.5
const ARRIVAL_LIFT: float = 0.1
const STAND_PROBE: float = 3.0
const SIGHT_BODY: Vector4 = Vector4(4.0, 1.0, 0.25, 0.5)
const BOARD_WAIT: float = 6.0
const DEFEAT_STAY: float = 2.5
const LIFT_TALKS: Array[String] = ["res://dialogue/library/lift_small_talk.tres",
		"res://dialogue/library/lift_silence.tres"]
const BANTERS: Array[String] = ["res://dialogue/library/banter_road.tres",
		"res://dialogue/library/banter_rest.tres"]

# -------------------------------------------------------------------------------------------------

@onready var tower: Tower = %Tower
@onready var party_panel: PartyPanel = %Muster
@onready var tower_panel: TowerPanel = %Forge
@onready var rest_panel: RestPanel = %Berth
@onready var recruit_panel: RecruitPanel = %Recruit
@onready var lift_panel: LiftPanel = %Lift
@onready var terrain: Terrain = %Terrain
@onready var sea: WaterBody = %Sea
@onready var ripples: WaterRipples = %Ripples
@onready var deep_guard: DeepSeaGuard = %DeepSeaGuard
@onready var sand_marks: SandMarks = %SandMarks
@onready var grass_bend: GrassBend = %GrassBend
@onready var scatter: Scatter = %Scatter
@onready var night_calls: NightCalls = %NightCalls
@onready var wildlife: Wildlife = %Wildlife

var riding: PartyRiding = null
var aggro: AggroWatch = null
var quests: QuestWatch = null

var sight_eye: Vector3 = Vector3.ZERO

var _indoors: bool = false
var _open: Control = null
var _resident: Resident = null
var _groups: Array[EnemyGroup] = []
var _shards: Array[Pickup] = []
var _relic: Pickup = null
var _bed: StringName = &""
var _bed_clock: float = 0.0
var _company: Follower = null
var _bantering: bool = false
var _banters_told: int = 0
var _lift_talks_told: int = 0
var _bound_for: int = -1
var _boarding: float = 0.0
var _beacons: Node3D = null
var _someone_down: bool = false
var _sites: Array[RestSite] = []
var _site: RestSite = null
var _leaving: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Where the party stands, the way a save names it: the Tower while they are inside it, the volcano
# on its ground, otherwise the region whose ambience plays (PLACES holds placeholder names, one per
# region, in BEDS' order; VOLCANO_PLACE is a placeholder too).
func place() -> String:
	if _indoors:
		return tr(GameState.TOWER_PLACE)
	var region: int = BEDS.find(_bed)
	return tr(PLACES[region]) if region >= 0 else tr(PLACES[BEDS.size() - 1])

# The colour of the dust the ground gives up at a point: the ground's own there.
func dust_colour(at: Vector3) -> Color:
	return terrain.colour_at(at.x, at.z)

# The active world has one shared sea.
func waters() -> Array[WaterBody]:
	return [sea]

# Travels to a site found, as the Map asks (Roberto, November 2026, after Elden Ring): refused
# while a fight is on; otherwise the party stands there (in the Tower, for the Tower) once the
# world is loaded anew behind a fade. Says whether it set off.
func travel_to(site: StringName) -> bool:
	if _leaving or aggro.on or SceneManager.busy() or not save_data.knows_site(site):
		return false
	if site == SaveData.TOWER_SITE:
		save_data.in_world = false
	else:
		var there: RestSite = _site_named(site)
		if there == null:
			return false
		save_data.in_world = true
		save_data.world_position = there.arrival()
	_reload()
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets everything down on the ground, stands the party where they left off (inside the Tower by
# its south door for a run not yet out, or come home), adopts the packs, the relics and the Tower's
# NPCs, wires the Tower's stations, lift and residents, keeps a hidden copy of every effect so
# none is made ready in the middle of play, and starts the music and the bed.
func _ready() -> void:
	_take_run()
	for child: Node in actors.get_children():
		_stand(child)
	if save_data.in_world:
		player.global_position = _standing_at(save_data.world_position)
		player.rotation.y = save_data.world_heading
	else:
		var arrival: Transform3D = tower.arrival()
		player.global_position = arrival.origin + Vector3.UP * ARRIVAL_LIFT
		player.rotation.y = arrival.basis.get_euler().y
	player.reset_physics_interpolation()
	_indoors = tower.holds(player.global_position)
	save_data.in_world = not _indoors
	player.travel_mode = true
	_muster(not _indoors)
	riding = PartyRiding.new()
	riding.name = "Riding"
	add_child(riding)
	riding.setup(player, followers, tower, save_data)
	camera.follow(player)
	ripples.watch(waters(), player)
	deep_guard.watch(player, ripples)
	sand_marks.follow(player)
	grass_bend.follow(player)
	scatter.follow(player)
	night_calls.follow(player)
	wildlife.follow(player)
	deep_guard.struck.connect(_on_struck_at_sea)
	player.interacted.connect(_on_interacted)
	_host_npcs(false)
	npcs.set_offer(recruit_panel)
	quests = QuestWatch.new()
	quests.name = "Quests"
	add_child(quests)
	quests.advanced.connect(_on_quest_advanced)
	quests.setup(save_data)
	npcs.set_quests(quests)
	npcs.sent_home.connect(_on_sent_home)
	npcs.recruited.connect(func(_one: Character) -> void: _muster(not _indoors))
	conversation.closed.connect(_on_banter_closed)
	conversation.closed.connect(_on_resident_talked)
	for child: Node in actors.get_children():
		_adopt(child)
	_wire_tower()
	_beacons = Node3D.new()
	_beacons.name = "Beacons"
	add_child(_beacons)
	_raise_beacons()
	PauseMenu.shown.connect(_on_menu_shown)
	PauseMenu.travel_wanted.connect(_on_travel_wanted)
	PauseMenu.station_page_closed.connect(_on_station_page_closed)
	save_data.step_opened.connect(_on_step_opened)
	save_data.site_found.connect(_on_site_found)
	aggro = AggroWatch.new()
	aggro.name = "Aggro"
	add_child(aggro)
	aggro.began.connect(_on_fight_began)
	aggro.ended.connect(_on_fight_ended)
	var warmup: EffectWarmup = EffectWarmup.new()
	warmup.name = "Warmup"
	add_child(warmup)
	_mark_dropped_sora()
	_play_place(true)
	_reveal(true)
	_watch()
	pass

# Keeps summoned mounts consistent when the party or its equipment changes.
func _muster(afield: bool = false) -> void:
	super._muster(afield)
	if riding != null:
		riding.sync()
	pass

# Fades what is out of sight in or out, keeps the leader in view through the trees, and sends the
# lift off once the party has boarded it.
func _process(delta: float) -> void:
	_reveal(false)
	_open_sight()
	_board(delta)
	_offer_banter()
	_show_prompt()
	_bed_clock += delta
	if _bed_clock >= BED_CHECK and not _indoors:
		_bed_clock = 0.0
		_play_region_bed(false)
	pass

# Remembers where the party stands and which way its leader faces; and once the packs have
# given up a fight that left a companion fallen, they get up.
func _physics_process(_delta: float) -> void:
	if _leaving:
		return
	save_data.world_position = Vector2(player.global_position.x, player.global_position.z)
	save_data.world_heading = player.rotation.y
	_site = _site_near()
	if _site != null:
		save_data.find_site(_site.key)
	var inside: bool = tower.holds(player.global_position)
	if inside != _indoors:
		_cross_threshold(inside)
	if _someone_down and not player.down and not _fighting():
		_after_fight()
	pass

# Takes the world's monitors back as it leaves, and lets go of the pause menu.
func _exit_tree() -> void:
	for called: String in ["walkers", "grass_tiles", "scatter_instances", "scatter_waiting"]:
		DevMonitors.unwatch(called)
	if PauseMenu.shown.is_connected(_on_menu_shown):
		PauseMenu.shown.disconnect(_on_menu_shown)
	if PauseMenu.travel_wanted.is_connected(_on_travel_wanted):
		PauseMenu.travel_wanted.disconnect(_on_travel_wanted)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Graphs what the world is carrying in the editor's monitors: the walkers, the grass tiles
# drawn, the scattered instances laid and the cells still to lay.
func _watch() -> void:
	DevMonitors.watch("walkers", func() -> int:
			return get_tree().get_nodes_in_group(Walker.GROUP).size())
	DevMonitors.watch("grass_tiles", _grass_tiles)
	DevMonitors.watch("scatter_instances", scatter.placed)
	DevMonitors.watch("scatter_waiting", scatter.waiting)
	pass

# How many grass tiles every field draws now, in all its rings.
func _grass_tiles() -> int:
	var total: int = 0
	for child: Node in get_children():
		var field: GrassField = child as GrassField
		if field != null:
			total += field.drawn.x + field.drawn.y + field.drawn.z
	return total

# Finds the companion lingering nearest within reach of the leader, whom a banter is offered with
# when nothing else (something to take, the Tower, an NPC) has the prompt.
func _offer_banter() -> void:
	if player.is_frozen():
		return
	_company = null
	var nearest: float = TALK_REACH
	for one: Follower in followers.walkers():
		var span: float = Walker.flat(one.global_position - player.global_position).length()
		if one.lingering and span < nearest:
			nearest = span
			_company = one
	pass

# Shows what pressing interact would do where the leader stands, nothing while the party is held:
# the one writer of the prompt, so nothing it offers ever clears another's offer.
func _show_prompt() -> void:
	var said: String = "" if player.is_frozen() else _offered()
	if said != hud.prompt_text():
		hud.prompt(said)
	pass

# What pressing interact would do where the leader stands, in the order `_on_interacted()` does
# it: take a relic, rest at a site, use the Tower, talk to an NPC, banter with a companion;
# empty for nothing.
func _offered() -> String:
	if _relic != null and is_instance_valid(_relic) and _relic.takeable():
		return _relic.cue()
	if _site != null:
		return _site.cue()
	if not tower.cue().is_empty():
		return tower.cue()
	if not npcs.cue().is_empty():
		return npcs.cue()
	if _company != null and is_instance_valid(_company):
		if _riding_lift():
			return tr("Make Small Talk with %s") % _company.record.display_name
		return tr("Talk with %s") % _company.record.display_name
	return ""

# Talks with a lingering companion, the two turning to each other: the next of the placeholder
# banters, in turn; or, riding the Tower's lift, elevator talk (Roberto, October 2026): the next of
# the placeholder lift talks, the lift riding on through it and the floor it passes shown over it.
func _banter_with(one: Follower) -> void:
	if one == null or not is_instance_valid(one) or not one.lingering:
		return
	_bantering = true
	player.freeze(PlayerBody.Hold.BANTER)
	player.face(one.global_position - player.global_position)
	one.face(player.global_position - one.global_position)
	if _riding_lift():
		var small: Dialogue = load(LIFT_TALKS[_lift_talks_told % LIFT_TALKS.size()]) as Dialogue
		_lift_talks_told += 1
		conversation.open(save_data.leader(), one.record, small, _lift_floor)
		return
	var told: Dialogue = load(BANTERS[_banters_told % BANTERS.size()]) as Dialogue
	_banters_told += 1
	conversation.open(save_data.leader(), one.record, told)
	pass

# Whether the leader rides the Tower's lift between floors.
func _riding_lift() -> bool:
	return tower.lift.moving() and tower.lift.carries(player)

# The floor the lift passes as it carries the leader, and which way it rides, for elevator talk.
func _lift_floor() -> String:
	var at: String = LiftPanel.floor_name(tower.floor_of(player.global_position))
	if not tower.lift.moving():
		return at
	return (tr("Going Up: %s") if tower.lift.rising() else tr("Going Down: %s")) % at

# A banter is over: the party walks on, and the talk is offered again if they still stand by.
func _on_banter_closed() -> void:
	if not _bantering:
		return
	_bantering = false
	player.thaw(PlayerBody.Hold.BANTER)
	pass

# Plays the ambience of the region the leader stands in (the sands, the mountains or the forest),
# changing only once they are well inside another, so walking along a border never flips it back
# and forth; at once, whatever was playing, when `now`. Walking into another region saves on its
# own (GameState.autosave(), which keeps a gap between two).
func _play_region_bed(now: bool) -> void:
	var region: float = terrain.region_at(player.global_position.x, player.global_position.z)
	var wanted: StringName = _bed
	if region > 0.8:
		wanted = BEDS[2]
	elif region > 0.3 and region < 0.7:
		wanted = BEDS[1]
	elif region < 0.2:
		wanted = BEDS[0]
	elif _bed.is_empty():
		wanted = BEDS[2] if region >= 0.5 else BEDS[0]
	if wanted != _bed or now:
		var crossed: bool = not now and not _bed.is_empty()
		_bed = wanted
		AudioManager.play_ambience(_bed)
		if crossed:
			GameState.autosave()
	pass

# Tells the trees where the camera looks at the leader from (where it is drawn from this frame)
# and the circle round the leader, so a tree that covers them on screen is opened there
# (sight.gdshaderinc). Nothing else is ever seen through.
func _open_sight() -> void:
	sight_eye = camera.get_camera_transform().origin
	RenderingServer.global_shader_parameter_set(&"sight_eye", sight_eye)
	RenderingServer.global_shader_parameter_set(&"sight_feet",
			player.get_global_transform_interpolated().origin)
	RenderingServer.global_shader_parameter_set(&"sight_body", SIGHT_BODY)
	pass

# Wires one pack, relic, NPC or site to rest at, or deletes it outright if this run already
# cleared, gathered or recruited it. A boss a save cleared before bosses were kept for good
# is kept now (a save of 16), so a rest never brings it back.
func _adopt(child: Node) -> void:
	var site: RestSite = child as RestSite
	if site != null:
		_sites.append(site)
		return
	var group: EnemyGroup = child as EnemyGroup
	if group != null:
		if group.boss and save_data.encounters_cleared.has(group.key):
			save_data.keep_beaten(group.key)
		if save_data.encounters_cleared.has(group.key):
			actors.remove_child(group)
			group.queue_free()
			return
		group.watch(player, terrain, _walkable)
		group.foe_fell.connect(_on_foe_fell)
		group.fallen.connect(_on_pack_fallen)
		_groups.append(group)
		return
	var npc: Npc = child as Npc
	if npc != null:
		npcs.adopt(npc)
		return
	var shard: Pickup = child as Pickup
	if shard != null:
		if save_data.relics_found.has(shard.key):
			actors.remove_child(shard)
			shard.queue_free()
			return
		shard.neared.connect(_on_relic_neared)
		shard.left.connect(_on_relic_left)
		_shards.append(shard)
	pass

# Sets a prop, a pack, a relic or a marker down on the ground under where it was placed, and
# each of a pack's figures under where it stands. The scene only authors where things stand on
# the map; the terrain decides how high that is.
func _stand(child: Node) -> void:
	var prop: Node3D = child as Node3D
	if prop == null or prop is PlayerBody or prop is FollowerGroup:
		return
	prop.global_position = terrain.ground_at(prop.global_position)
	prop.reset_physics_interpolation()
	if prop is EnemyGroup:
		(prop as EnemyGroup).settle(terrain)
	pass

# Where the party stands at a spot of the map coming back to it: on whatever is built there (the
# Tower's steps, its base, its floor) or else on the ground, never inside either, and moved out of
# the Tower's wall or columns should the spot lie in them. A save keeps only the spot, and the
# Tower's floors stand over the sand.
func _standing_at(spot: Vector2) -> Vector3:
	var clear: Vector2 = tower.clear_of_stone(spot)
	var ground: Vector3 = terrain.ground_at(Vector3(clear.x, 0.0, clear.y))
	var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(),
			ground + Vector3.UP * STAND_PROBE, ground + Vector3.DOWN * 0.5, PhysicsLayers.WORLD)
	return hit.get_position() if hit != null else ground

# Whether a pack may walk onto a point: dry enough to stand on, and not a cliff.
func _walkable(point: Vector3) -> bool:
	for body: WaterBody in waters():
		if body.depth_at(point.x, point.z) > WADE_LIMIT:
			return false
	return terrain.slope_at(point.x, point.z) < PACK_STEEP

# Fades relics by how close they are, snapping on the first frame. Packs are never faded: they
# are seen from as far as anything is (Roberto, October 2026).
func _reveal(snap: bool) -> void:
	for shard: Pickup in _shards:
		if is_instance_valid(shard) and not shard.is_queued_for_deletion():
			shard.set_alpha(_seen(shard.global_position, shard.faded(), snap))
	pass

# How visible something at that distance should be, eased unless snapping.
func _seen(at: Vector3, was: float, snap: bool) -> float:
	var gap: float = Walker.flat(at - player.global_position).length()
	var seen: float = clampf((player.sight + FADE_BAND - gap) / FADE_BAND, 0.0, 1.0)
	return seen if snap else move_toward(was, seen, FADE_STEP)

# -------------------------------------------------------------------------------------------------

# Takes what lies within reach, rests at the site the party stands by, uses whatever of the
# Tower they stand by (a station, the lift, a resident), or talks to whoever they are standing
# by.
func _on_interacted() -> void:
	if player.is_frozen():
		return
	if _relic != null and is_instance_valid(_relic) and _relic.takeable():
		_take(_relic)
		return
	if _site != null:
		_show(rest_panel)
		rest_panel.open(save_data, _site.key, tr(_site.display_name), _site.arrival())
		return
	if tower.interact():
		return
	if not npcs.interact():
		_banter_with(_company)
	pass

# Stands a beam of light on every pin the player set on the map (Beacon), on the ground there.
func _raise_beacons() -> void:
	Widgets.clear(_beacons)
	for pin: Vector2 in save_data.map_pins:
		var beam: Beacon = Beacon.new()
		_beacons.add_child(beam)
		beam.global_position = terrain.ground_at(Vector3(pin.x, 0.0, pin.y))
	pass

# The pause menu opening or closing: every pack and the sea's guard hold still while it is up,
# so opening it is a pause though the air of the world goes on moving, and the beacons are raised
# again as it closes, since its map is where pins are set.
func _on_menu_shown(open: bool) -> void:
	for group: EnemyGroup in _groups:
		if is_instance_valid(group):
			group.hold(open)
	deep_guard.hold(open)
	if not open:
		_raise_beacons()
	pass

# Remembers what lies within reach, to take on the interact key.
func _on_relic_neared(shard: Pickup) -> void:
	_relic = shard
	pass

# Takes the offer back once the party walks out of reach.
func _on_relic_left(shard: Pickup) -> void:
	if shard != _relic:
		return
	_relic = null
	pass

# Takes what a pickup holds into the bag, once, plays it away, and says what came in, a notice
# an article down the left of the screen.
func _take(shard: Pickup) -> void:
	var held: Dictionary[Article, int] = shard.contents()
	_relic = null
	if not save_data.stow(shard.key, held):
		return
	_shards.erase(shard)
	shard.vanish()
	for article: Article in held:
		hud.notice_item(article, held[article])
	if shard.opens_step:
		save_data.open_step(StringName("find/%s" % shard.key))
	AudioManager.play_sound(&"gather")
	pass

# -------------------------------------------------------------------------------------------------

# A foe fell: the Sora it leaves comes into the purse at once, which the counter ticking up
# is the only word of (Roberto, November 2026).
func _on_foe_fell(foe: Foe) -> void:
	save_data.earn_bounty(foe.bounty())
	pass

# A companion gave up their place to someone just met: they leave for the Tower in mist,
# from where they stand, before the party is mustered anew without them.
func _on_sent_home(one: Character) -> void:
	for walker: Follower in followers.walkers():
		if walker.record == one:
			walker.body.vanish(Npc.MIST_TIME)
	pass

# Something is after the party: the HUD comes up and stays, and the battle's music plays.
func _on_fight_began() -> void:
	hud.set_fighting(true)
	_play_place(false)
	pass

# Nothing has been after the party for a moment: the HUD may go again, and the place's own
# music comes back.
func _on_fight_ended() -> void:
	hud.set_fighting(false)
	_play_place(false)
	pass

# A step opened for the Grimoire's spells: says so across the top, with how many are open.
func _on_step_opened(open: int) -> void:
	hud.announce(tr("A Step Opens: %d of %d") % [open, Spell.STEPS_MOST])
	AudioManager.play_sound(&"raise")
	pass

# Every foe of a pack fell to the party's blows: the fight is won. The pack's own Sora and
# what its foes carried come into the run and the pack is recorded as cleared
# (`SaveData.reward()`), a notice for each thing taken; whoever lay fallen gets up. The pack
# itself stays until its last foe has gone in mist.
func _on_pack_fallen(group: EnemyGroup) -> void:
	_groups.erase(group)
	var loot: Array[Item] = []
	for beast: Nightmare in group.encounter.foes:
		for spoil: Item in beast.loot:
			loot.append(spoil.duplicate() as Item)
	save_data.reward(group.key, group.encounter.currency, loot, group.boss)
	for spoil: Item in loot:
		hud.notice_item(spoil.article, spoil.count)
	if group.encounter.opens_step:
		save_data.open_step(StringName("band/%s" % group.key))
	var leaving: Tween = group.create_tween()
	leaving.tween_interval(Foe.STAY)
	leaving.tween_callback(group.queue_free)
	_after_fight()
	pass

# Someone of the party fell. A companion lies where they fell until the fight is over. The
# leader falling is the fight lost: the Sora carried stays where they fell
# (`SaveData.fall()`), and the party wakes at the last site rested at.
func _on_party_fell(one: Walker) -> void:
	if one.record == null:
		return
	if one != player:
		_someone_down = true
		return
	_leaving = true
	player.freeze(PlayerBody.Hold.DEFEAT)
	save_data.fall(player.global_position)
	_someone_down = false
	hud.announce(tr("The party falls."))
	var waking: Tween = create_tween()
	waking.tween_interval(DEFEAT_STAY)
	waking.tween_callback(SceneManager.go_to.bind(SceneManager.WORLD))
	pass

# After a fight is over: whoever lay fallen gets up, and the HUD reads everyone anew.
func _after_fight() -> void:
	_someone_down = false
	for one: Follower in followers.walkers():
		one.rise()
	hud.refresh_party()
	pass

# Stands the Sora a fall left behind where the leader fell, until they walk back into it.
func _mark_dropped_sora() -> void:
	if save_data.dropped_sora <= 0:
		return
	var cache: SoraCache = SORA_CACHE.instantiate() as SoraCache
	cache.name = "SoraCache"
	actors.add_child(cache)
	cache.global_position = save_data.dropped_at
	cache.setup(save_data)
	pass

# Whether any pack has come to blows with the party, or is about to.
func _fighting() -> bool:
	for group: EnemyGroup in _groups:
		if is_instance_valid(group) and (group.mood == EnemyGroup.Mood.CHASE
				or group.mood == EnemyGroup.Mood.ALERT):
			return true
	return false

# The deep sea's guard struck a swimmer out too far: it carries the party back to the
# shallows, with a moment's shelter from the packs.
func _on_struck_at_sea() -> void:
	if SceneManager.busy():
		return
	_bring_ashore()
	followers.regroup()
	deep_guard.calm()
	player.shelter(RESPITE)
	pass

# Carries the party back from the deep sea to the nearest shallows toward the middle of the
# island.
func _bring_ashore() -> void:
	var toward: Vector3 = Walker.flat(-player.global_position).normalized()
	var spot: Vector3 = player.global_position
	while sea.depth_at(spot.x, spot.z) > ASHORE_DEPTH and Walker.flat(spot).length() > 1.0:
		spot += toward * ASHORE_STEP
	player.global_position = terrain.ground_at(spot)
	player.reset_physics_interpolation()
	save_data.world_position = Vector2(spot.x, spot.z)
	pass

# -------------------------------------------------------------------------------------------------

# Hands the Tower the run and the leader; adopts
# the NPCs who keep it, and answers what it asks for: its prompt, its stations' panels, the
# lift's floors, a talk with a resident, and the party carried up or down by the lift.
func _wire_tower() -> void:
	tower.setup(save_data, player)
	for keeper: Npc in tower.npcs():
		npcs.adopt(keeper)
	tower.station_used.connect(_on_station)
	tower.lift_wanted.connect(_on_lift_wanted)
	tower.talk_asked.connect(_converse)
	tower.lift_arrived.connect(_on_lift_arrived)
	for panel: Control in [party_panel, tower_panel, rest_panel, lift_panel]:
		panel.connect(&"closed", _shut)
	party_panel.changed.connect(_on_party_changed)
	rest_panel.rested.connect(_on_rested)
	rest_panel.page_asked.connect(_on_page_asked)
	lift_panel.chosen.connect(_on_floor_chosen)
	pass

# Walks the party over the Tower's threshold, in or out, with spectral mounts dismissed at the
# base and their shapes and animals keeping them company;
# the Tower's music and bed inside and the region's outside; and saved on its own, as crossing
# into another area is.
func _cross_threshold(inside: bool) -> void:
	_indoors = inside
	save_data.in_world = not inside
	_muster(not inside)
	_play_place(false)
	GameState.autosave()
	pass

# Plays the music and the bed of where the party stands: the Tower's, or the world's and its
# region's; the battle's while something is after the party out in the world.
func _play_place(now: bool) -> void:
	if aggro != null and aggro.on and not _indoors:
		AudioManager.play_music(&"battle")
		return
	if _indoors:
		AudioManager.play_music(&"hub")
		AudioManager.play_ambience(&"tower")
		_bed = &""
		return
	AudioManager.play_music(&"world")
	_play_region_bed(now or _bed.is_empty())
	pass

# Opens the panel a station of the Tower stands for; the lectern opens the Grimoire by itself
# (Roberto, November 2026: spells are written in the Tower, not anywhere); the mirror, a
# placeholder for changing how the Dreamer looks, only says that nothing happens.
func _on_station(kind: TowerStation.Kind) -> void:
	match kind:
		TowerStation.Kind.MUSTER:
			_show(party_panel)
			party_panel.open(save_data)
		TowerStation.Kind.FORGE:
			_show(tower_panel)
			tower_panel.open(save_data)
		TowerStation.Kind.BERTH:
			_show(rest_panel)
			rest_panel.open(save_data)
		TowerStation.Kind.MIRROR:
			hud.announce(tr("Nothing happens."))
			AudioManager.play_press(AudioManager.PRESS_SOUND)
		TowerStation.Kind.LECTERN:
			_show(null)
			PauseMenu.open_station_page(RestPanel.GRIMOIRE)
	pass

# The rest page asked for a page to be opened by itself (the Grimoire, the tree of skills): the
# party stays held behind it.
func _on_page_asked(key: StringName) -> void:
	PauseMenu.open_station_page(key)
	pass

# A page opened by itself was left: by back, the rest page that opened it comes back; by pause,
# or from the lectern, the party is let go.
func _on_station_page_closed(_key: StringName, by_back: bool) -> void:
	if by_back and _open == rest_panel:
		rest_panel.come_back()
		return
	_shut()
	pass

# Opens the lift's floors from its deck.
func _on_lift_wanted(at: int) -> void:
	_show(lift_panel)
	lift_panel.open(at)
	pass

# Seats the party on the lift for the floor picked, holding the leader on it while they board; it
# sets off once they have (`_board()`).
func _on_floor_chosen(index: int) -> void:
	_shut()
	_bound_for = index
	_boarding = 0.0
	player.freeze(PlayerBody.Hold.LIFT)
	followers.board(tower.lift, tower.lift.seats(followers.walkers().size()
			+ followers.summoned().size()))
	AudioManager.play_press(AudioManager.PRESS_SOUND)
	pass

# While the party boards the lift: once everyone stands at their seat, or `BOARD_WAIT` has passed
# (anyone still off it set there), it sets off with them all, and the leader may walk its deck.
func _board(delta: float) -> void:
	if _bound_for < 0:
		return
	_boarding += delta
	if not followers.seated() and _boarding < BOARD_WAIT:
		return
	followers.seat_stragglers()
	tower.send_lift(_bound_for)
	_bound_for = -1
	player.thaw(PlayerBody.Hold.LIFT)
	pass

# The lift has stopped: if it carried the leader, the party it carried with them gets off and
# follows them again.
func _on_lift_arrived(_index: int) -> void:
	if tower.lift.carries(player):
		followers.alight(player)
	pass

# A rest is over: the Tower's folk settle again, and if bands beaten came back the world is
# loaded anew behind a fade, the party standing where they rested.
func _on_rested(returning: bool) -> void:
	tower.settle_folk()
	if returning:
		_reload()
	pass

# A quest moved on: the news says it was begun or done; a stage between is the Journal's.
func _on_quest_advanced(quest: Quest, stage: int) -> void:
	if stage == 1:
		hud.announce(tr("Quest Begun: %s") % tr(quest.title))
	elif quest.done_at(stage):
		hud.announce(tr("Quest Done: %s") % tr(quest.title))
		AudioManager.play_sound(&"raise")
	pass

# The Map asked to travel to a site.
func _on_travel_wanted(site: StringName) -> void:
	travel_to(site)
	pass

# A site to rest at was found: the news says so across the top.
func _on_site_found(key: StringName) -> void:
	var site: RestSite = _site_named(key)
	if site == null:
		return
	hud.announce(tr("Rest Site Found: %s") % tr(site.display_name))
	AudioManager.play_sound(&"raise")
	pass

# The site to rest at the leader stands within reach of, or none.
func _site_near() -> RestSite:
	for site: RestSite in _sites:
		if site.within(player.global_position):
			return site
	return null

# The site to rest at a key names in this world, or none.
func _site_named(key: StringName) -> RestSite:
	for site: RestSite in _sites:
		if site.key == key:
			return site
	return null

# Leaves the world for itself again, behind a fade: what the save says now (where the party
# stands, which bands are beaten) is what the world is loaded with. Nothing more of where the
# party walks is kept in the meantime.
func _reload() -> void:
	_leaving = true
	_shut()
	player.freeze(PlayerBody.Hold.PANEL)
	SceneManager.go_to(SceneManager.WORLD)
	pass

# Opens a panel and holds the party still behind it.
func _show(panel: Control) -> void:
	_open = panel
	player.freeze(PlayerBody.Hold.PANEL)
	hud.step_aside(true)
	pass

# Closes the open panel and hands the party back their feet.
func _shut() -> void:
	if _open != null:
		_open.hide()
	_open = null
	player.thaw(PlayerBody.Hold.PANEL)
	hud.step_aside(false)
	pass

# Re-forms the trail and re-seats the residents after the marching party changed.
func _on_party_changed() -> void:
	_muster(not _indoors)
	tower.settle_folk()
	pass

# Talks with a resident of the Tower: holds both still and turns them to face the leader.
func _converse(one: Resident) -> void:
	player.freeze(PlayerBody.Hold.RESIDENT)
	one.hold(true, player.global_position)
	_resident = one
	conversation.open(save_data.leader(), one.record, one.record.talk())
	pass

# Ends a talk with a resident and frees everyone; an NPC's or a companion's talk is another's.
func _on_resident_talked() -> void:
	if _resident == null:
		return
	if is_instance_valid(_resident):
		_resident.hold(false)
	_resident = null
	player.thaw(PlayerBody.Hold.RESIDENT)
	pass
