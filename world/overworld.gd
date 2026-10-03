class_name Overworld
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const FADE_BAND: float = 8.0
const FADE_STEP: float = 0.05
const RESPITE: float = 2.0
const WADE_LIMIT: float = 0.2
const PACK_STEEP: float = 40.0
const HOME_TINT: Color = Color(0.72, 0.66, 0.9)
const PARTY_TINT: Color = Palette.MOON
const PARTY_WIDE: float = 5.0
const MARK_WIDE: float = 4.0
const SEA_FLOOR: Vector3 = Vector3(96.0, 1.0, 96.0)
const ASHORE_STEP: float = 1.0
const ASHORE_DEPTH: float = 0.3
const BED_CHECK: float = 0.5
const BEDS: Array[StringName] = [&"forest", &"mountains", &"sands"]
const PLACES: Array[String] = ["The Forest", "The Mountains", "The White Desert"]
const TALK_REACH: float = 2.5
const SIGHT_BODY: Vector4 = Vector4(4.0, 1.0, 0.25, 0.5)
const BANTERS: Array[String] = ["res://dialogue/library/banter_road.tres",
		"res://dialogue/library/banter_rest.tres"]

# -------------------------------------------------------------------------------------------------

@onready var actors: Node3D = %Actors
@onready var player: PlayerBody = %Player
@onready var followers: FollowerGroup = %Followers
@onready var home: Marker3D = %Home
@onready var gate: TowerStation = %Gate
@onready var hud: WorldHud = %Hud
@onready var camera: WorldCamera = %Camera
@onready var terrain: Terrain = %Terrain
@onready var sea: WaterBody = %Sea
@onready var inland: Node3D = %Inland
@onready var ripples: WaterRipples = %Ripples
@onready var deep_guard: DeepSeaGuard = %DeepSeaGuard
@onready var sand_marks: SandMarks = %SandMarks
@onready var grass_bend: GrassBend = %GrassBend
@onready var scatter: Scatter = %Scatter
@onready var night_calls: NightCalls = %NightCalls
@onready var wildlife: Wildlife = %Wildlife
@onready var conversation: Conversation = %Conversation
@onready var service: ServicePanel = %Service

var save_data: SaveData = null
var battle: Battle = null
var site: BattleSite = null
var sight_eye: Vector3 = Vector3.ZERO

var _engaged: bool = false
var _at_gate: bool = false
var _foe: EnemyGroup = null
var _arena: Vector3 = Vector3.ZERO
var _bearing: float = 0.0
var _hidden: Array[Node3D] = []
var _groups: Array[EnemyGroup] = []
var _shards: Array[Pickup] = []
var _relic: Pickup = null
var _npcs: NpcHost = null
var _sea_floor: StaticBody3D = null
var _bed: StringName = &""
var _bed_clock: float = 0.0
var _company: Follower = null
var _bantering: bool = false
var _banters_told: int = 0
var _site_ms: float = 0.0
var _beacons: Node3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# Where the party stands, the way a save names it: the region whose ambience plays (PLACES holds
# placeholder names, one per region, in BEDS' order).
func place() -> String:
	var region: int = BEDS.find(_bed)
	return tr(PLACES[region]) if region >= 0 else tr(PLACES[BEDS.size() - 1])

# Every water in the world: the sea, then each pool and the river.
func waters() -> Array[WaterBody]:
	var found: Array[WaterBody] = [sea]
	for child: Node in inland.get_children():
		if child is WaterBody:
			found.append(child as WaterBody)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets everything down on the ground, stands the party where they left off, adopts the packs
# and relics, and starts the bed.
func _ready() -> void:
	if GameState.save_data == null:
		GameState.start_run(GameState.new_run())
	save_data = GameState.save_data
	site = BattleSite.over(terrain, waters(), get_world_3d())
	for child: Node in actors.get_children():
		_stand(child)
	if save_data.in_world:
		player.global_position = terrain.ground_at(Vector3(save_data.world_position.x, 0.0,
				save_data.world_position.y))
	else:
		player.global_position = home.global_position
		player.rotation.y = home.rotation.y
	player.reset_physics_interpolation()
	save_data.in_world = true
	_rally()
	camera.follow(player)
	ripples.watch(waters(), player)
	deep_guard.watch(player, ripples)
	sand_marks.follow(player)
	grass_bend.follow(player)
	scatter.follow(player)
	night_calls.follow(player)
	wildlife.follow(player)
	_mark_stage(false)
	deep_guard.struck.connect(_on_struck_at_sea)
	player.interacted.connect(_on_interacted)
	_npcs = NpcHost.new()
	_npcs.name = "Npcs"
	add_child(_npcs)
	_npcs.setup(save_data, player, hud, conversation, service)
	_npcs.recruited.connect(func(_one: Character) -> void: _rally())
	conversation.closed.connect(_on_banter_closed)
	gate.body_entered.connect(_on_neared)
	gate.body_exited.connect(_on_left)
	for child: Node in actors.get_children():
		_adopt(child)
	hud.setup(save_data)
	_beacons = Node3D.new()
	_beacons.name = "Beacons"
	add_child(_beacons)
	_raise_beacons()
	PauseMenu.shown.connect(_on_menu_shown)
	AudioManager.play_music(&"world")
	_play_region_bed(true)
	_reveal(true)
	_watch()
	pass

# Fades what is out of sight in or out, keeps the leader in view through the dunes, and redraws
# the corner map round the leader.
func _process(delta: float) -> void:
	_reveal(false)
	_open_sight(not _engaged)
	if not _engaged:
		terrain.see_through(camera.global_position, player.global_position, delta)
		_offer_banter()
		_bed_clock += delta
		if _bed_clock >= BED_CHECK:
			_bed_clock = 0.0
			_play_region_bed(false)
	hud.draw_map(_map_marks(), Vector2(player.global_position.x, player.global_position.z),
			camera.bearing)
	pass

# Remembers where the party stands, except while a fight is staged.
func _physics_process(_delta: float) -> void:
	if not _engaged:
		save_data.world_position = Vector2(player.global_position.x, player.global_position.z)
	pass

# Takes the world's monitors back as it leaves, and lets go of the pause menu.
func _exit_tree() -> void:
	for called: String in ["walkers", "grass_tiles", "scatter_instances", "scatter_waiting",
			"site_search_ms"]:
		DevMonitors.unwatch(called)
	if PauseMenu.shown.is_connected(_on_menu_shown):
		PauseMenu.shown.disconnect(_on_menu_shown)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Graphs what the world is carrying in the editor's monitors: the walkers, the grass tiles
# drawn, the scattered instances laid and the cells still to lay, and how long the last
# battle-site search took.
func _watch() -> void:
	DevMonitors.watch("walkers", func() -> int:
			return get_tree().get_nodes_in_group(Walker.GROUP).size())
	DevMonitors.watch("grass_tiles", _grass_tiles)
	DevMonitors.watch("scatter_instances", scatter.placed)
	DevMonitors.watch("scatter_waiting", scatter.waiting)
	DevMonitors.watch("site_search_ms", func() -> float: return _site_ms)
	pass

# How many grass tiles every field draws now, in all its rings.
func _grass_tiles() -> int:
	var total: int = 0
	for child: Node in get_children():
		var field: GrassField = child as GrassField
		if field != null:
			total += field.drawn.x + field.drawn.y + field.drawn.z
	return total

# Offers a talk with a companion who lingers within reach of the leader, when nothing else (the
# tower's door, an NPC, something to take) has the prompt.
func _offer_banter() -> void:
	if player.is_frozen() or _at_gate or _npcs.guest != null or _relic != null:
		return
	var near: Follower = null
	var nearest: float = TALK_REACH
	for one: Follower in followers.walkers():
		var span: float = Walker.flat(one.global_position - player.global_position).length()
		if one.lingering and span < nearest:
			nearest = span
			near = one
	if near == _company:
		return
	_company = near
	hud.prompt(tr("Talk with %s") % near.record.display_name if near != null else "")
	pass

# Talks with a lingering companion, the two turning to each other: the next of the placeholder
# banters, in turn.
func _banter_with(one: Follower) -> void:
	if one == null or not is_instance_valid(one) or not one.lingering:
		return
	_bantering = true
	player.freeze(PlayerBody.Hold.BANTER)
	hud.prompt("")
	player.face(one.global_position - player.global_position)
	one.face(player.global_position - one.global_position)
	var told: Dialogue = load(BANTERS[_banters_told % BANTERS.size()]) as Dialogue
	_banters_told += 1
	conversation.open(save_data.leader(), one.record, told)
	pass

# A banter is over: the party walks on, and the talk is offered again if they still stand by.
func _on_banter_closed() -> void:
	if not _bantering:
		return
	_bantering = false
	player.thaw(PlayerBody.Hold.BANTER)
	_company = null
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
		if crossed and not _engaged:
			GameState.autosave()
	pass

# Tells every piece of dressing and the ground where the camera looks at the leader from (where it
# is drawn from this frame), and the circle round the leader, so whatever covers them on screen is
# cut through (sight.gdshaderinc); and
# how far the view of them is clouded (WorldCamera.clouded), which thins the crowns between them
# and the camera (dressing.gdshaderinc). Nothing is cut while a fight stands.
func _open_sight(open: bool) -> void:
	var feet: Vector3 = player.get_global_transform_interpolated().origin
	sight_eye = camera.get_camera_transform().origin
	RenderingServer.global_shader_parameter_set(&"sight_eye", sight_eye)
	RenderingServer.global_shader_parameter_set(&"sight_feet", feet)
	RenderingServer.global_shader_parameter_set(&"sight_body", SIGHT_BODY if open
			else Vector4.ZERO)
	RenderingServer.global_shader_parameter_set(&"sight_subject",
			feet + Vector3.UP * Terrain.SIGHT_CHEST)
	RenderingServer.global_shader_parameter_set(&"sight_open", camera.clouded if open else 0.0)
	pass

# Tells every piece of dressing where a fight stands, so whatever grows on its stage folds away
# for as long as it lasts, or that none stands.
func _mark_stage(standing: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"stage_area", Vector4(_arena.x, _arena.z,
			_bearing, 1.0 if standing else 0.0))
	RenderingServer.global_shader_parameter_set(&"stage_half",
			Vector2(Battle.FOOTPRINT.x, Battle.FOOTPRINT.z) * 0.5)
	pass

# The corner map's marks, which are there to find one's way and nothing else: the tower and the
# party, never a pack or a relic (Roberto, October 2026).
func _map_marks() -> Array[MapMark]:
	var roll: Array[MapMark] = [MapMark.of(Vector2.ZERO, tr("Tower"), HOME_TINT, MARK_WIDE)]
	var ahead: Vector3 = Walker.flat(-player.global_basis.z)
	roll.append(MapMark.of(Vector2(player.global_position.x, player.global_position.z),
			"", PARTY_TINT, PARTY_WIDE).facing(Vector2(ahead.x, ahead.z)))
	return roll

# Wires one pack, relic or NPC, or deletes it outright if this run already cleared, gathered
# or recruited it.
func _adopt(child: Node) -> void:
	var group: EnemyGroup = child as EnemyGroup
	if group != null:
		if save_data.encounters_cleared.has(group.key):
			actors.remove_child(group)
			group.queue_free()
			return
		group.watch(player, terrain, _walkable)
		group.engaged.connect(_on_engaged)
		_groups.append(group)
		return
	var npc: Npc = child as Npc
	if npc != null:
		_npcs.adopt(npc)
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

# Re-forms the trail behind the leader, everyone with what their archetypes bring to the world
# (a mount, a shape, an animal, a summoned creature).
func _rally() -> void:
	var party: Array[Character] = save_data.party()
	if not party.is_empty():
		player.dress(party[0])
		player.ways(party[0].ridden(), party[0].worn_shape())
	followers.form(player, party, true)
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

# Whether a pack may walk onto a point: dry enough to stand on, and not a cliff.
func _walkable(point: Vector3) -> bool:
	for body: WaterBody in waters():
		if body.depth_at(point.x, point.z) > WADE_LIMIT:
			return false
	return terrain.slope_at(point.x, point.z) < PACK_STEEP

# Where each of the party stands, the leader first, which is where each walks on to the court from.
func _party_spots() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array([player.global_position])
	for one: Follower in followers.walkers():
		found.append(one.global_position)
	return found

# Fades packs and relics by how close they are, snapping on the first frame.
func _reveal(snap: bool) -> void:
	for group: EnemyGroup in _groups:
		if is_instance_valid(group):
			group.set_alpha(_seen(group.global_position, group.faded(), snap))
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

# Shows the tower door's prompt.
func _on_neared(body: Node3D) -> void:
	if body is PlayerBody:
		_at_gate = true
		hud.prompt(gate.cue())
	pass

# Clears the prompt.
func _on_left(body: Node3D) -> void:
	if body is PlayerBody:
		_at_gate = false
		hud.prompt("")
	pass

# Takes what lies within reach, enters the tower at its door, or talks to whoever the party is
# standing by.
func _on_interacted() -> void:
	if _engaged or player.is_frozen():
		return
	if _relic != null and is_instance_valid(_relic) and _relic.takeable():
		_take(_relic)
		return
	if not _at_gate:
		if not _npcs.interact():
			_banter_with(_company)
		return
	_engaged = true
	player.freeze(PlayerBody.Hold.DOOR)
	save_data.in_world = false
	GameState.cross_to(SceneManager.TOWER)
	pass

# Stands a beam of light on every pin the player set on the map (Beacon), on the ground there.
func _raise_beacons() -> void:
	Widgets.clear(_beacons)
	for pin: Vector2 in save_data.map_pins:
		var beam: Beacon = Beacon.new()
		_beacons.add_child(beam)
		beam.global_position = terrain.ground_at(Vector3(pin.x, 0.0, pin.y))
	pass

# Raises the beacons again as the pause menu closes, since its map is where pins are set.
func _on_menu_shown(open: bool) -> void:
	if not open:
		_raise_beacons()
	pass

# Offers to take what lies within reach, on the interact key.
func _on_relic_neared(shard: Pickup) -> void:
	_relic = shard
	_company = null
	hud.prompt(shard.cue())
	pass

# Takes the offer back once the party walks out of reach.
func _on_relic_left(shard: Pickup) -> void:
	if shard != _relic:
		return
	_relic = null
	hud.prompt("")
	pass

# Takes what a pickup holds into the bag, once, plays it away, and says what came in, a notice
# an article down the left of the screen.
func _take(shard: Pickup) -> void:
	var held: Dictionary[Article, int] = shard.contents()
	_relic = null
	hud.prompt("")
	if not save_data.stow(shard.key, held):
		return
	_shards.erase(shard)
	shard.vanish()
	hud.refresh()
	for article: Article in held:
		hud.notice_item(article, held[article])
	AudioManager.play_sound(&"gather")
	pass

# -------------------------------------------------------------------------------------------------

# The party and a pack touched: the fight is staged where the pack stands, the battlefield
# turned to face the way the party came, with what stands on it hidden and everyone walking on
# from where they stood.
func _on_engaged(group: EnemyGroup) -> void:
	if _engaged or group.encounter == null or SceneManager.busy():
		return
	_engaged = true
	_foe = group
	player.freeze(PlayerBody.Hold.BATTLE)
	terrain.close_view()
	var searching: int = Time.get_ticks_usec()
	_bearing = site.bearing_toward(group.global_position, player.global_position, camera.yaw())
	_arena = site.staged(group.global_position, _bearing)
	if not site.is_dry(_arena, _bearing):
		_arena = site.clearing(group.global_position, _bearing)
	_hidden = site.blockers(_arena, _bearing)
	_site_ms = float(Time.get_ticks_usec() - searching) / 1000.0
	for shard: Pickup in _shards:
		if is_instance_valid(shard) and BattleSite.covers(_arena, _bearing, shard.global_position):
			_hidden.append(shard)
	for other: EnemyGroup in _groups:
		if other != group and is_instance_valid(other) \
				and BattleSite.covers(_arena, _bearing, other.global_position):
			_hidden.append(other)
	actors.process_mode = Node.PROCESS_MODE_DISABLED
	var at: Vector3 = player.global_position
	GameState.start_battle(group.encounter, group.key, Vector2(at.x, at.z), _party_spots(),
			group.spots())
	SceneManager.swap(_host)
	pass

# The deep sea's guard struck a swimmer out too far: the fight is staged where they are, on the
# water itself, which a floor under the surface holds up for as long as it lasts.
func _on_struck_at_sea() -> void:
	if _engaged or SceneManager.busy():
		return
	_engaged = true
	_foe = null
	player.freeze(PlayerBody.Hold.BATTLE)
	terrain.close_view()
	_arena = Vector3(player.global_position.x, sea.level, player.global_position.z)
	_bearing = camera.yaw()
	_sea_floor = StaticBody3D.new()
	_sea_floor.name = "SeaFloor"
	_sea_floor.collision_layer = PhysicsLayers.GROUND
	_sea_floor.collision_mask = 0
	var hull: CollisionShape3D = CollisionShape3D.new()
	var slab: BoxShape3D = BoxShape3D.new()
	slab.size = SEA_FLOOR
	hull.shape = slab
	_sea_floor.add_child(hull)
	add_child(_sea_floor)
	_sea_floor.global_position = _arena - Vector3.UP * SEA_FLOOR.y * 0.5
	_hidden = []
	actors.process_mode = Node.PROCESS_MODE_DISABLED
	GameState.start_battle(deep_guard.encounter, DeepSeaGuard.KEY,
			Vector2(_arena.x, _arena.z))
	SceneManager.swap(_host)
	pass

# Carries the party back from the deep sea to the nearest shallows toward the middle of the
# island, where they come round after a fight out there.
func _bring_ashore() -> void:
	var toward: Vector3 = Walker.flat(-player.global_position).normalized()
	var spot: Vector3 = player.global_position
	while sea.depth_at(spot.x, spot.z) > ASHORE_DEPTH and Walker.flat(spot).length() > 1.0:
		spot += toward * ASHORE_STEP
	player.global_position = terrain.ground_at(spot)
	player.reset_physics_interpolation()
	save_data.world_position = Vector2(spot.x, spot.z)
	pass

# Builds the battle in place, turned to its bearing, and hides the world behind it.
func _host() -> void:
	battle = BATTLE.instantiate() as Battle
	battle.name = "Battle"
	battle.hosted = true
	battle.position = _arena
	battle.rotation.y = _bearing
	add_child(battle)
	battle.camera.enter_from(camera.global_transform)
	battle.dismissed.connect(_on_dismissed)
	_mark_stage(true)
	sand_marks.follow(battle)
	grass_bend.follow(battle)
	player.hide()
	followers.hide()
	if _foe != null:
		_foe.hide()
	hud.hide()
	for thing: Node3D in _hidden:
		thing.hide()
	pass

# Sends the party on from a finished fight: title, tower, a reload, or back to walking.
func _on_dismissed() -> void:
	var tale: BattleResult = GameState.result
	if tale != null and tale.perished:
		GameState.end_journey()
		SceneManager.go_to(SceneManager.TITLE)
	elif tale != null and tale.banished:
		SceneManager.go_to(SceneManager.TOWER)
	elif not save_data.in_world:
		SceneManager.go_to(SceneManager.WORLD)
	else:
		SceneManager.swap(_disband)
	pass

# Tears the battle down and hands the sands back, with a moment's shelter from the packs.
func _disband() -> void:
	if battle != null:
		remove_child(battle)
		battle.queue_free()
		battle = null
	_mark_stage(false)
	if _foe != null and save_data.encounters_cleared.has(_foe.key):
		_groups.erase(_foe)
		actors.remove_child(_foe)
		_foe.queue_free()
	elif _foe != null:
		_foe.show()
		_foe.calm()
	_foe = null
	for thing: Node3D in _hidden:
		if is_instance_valid(thing):
			thing.show()
	_hidden.clear()
	actors.process_mode = Node.PROCESS_MODE_INHERIT
	if _sea_floor != null:
		_sea_floor.queue_free()
		_sea_floor = null
		_bring_ashore()
		deep_guard.calm()
	player.show()
	followers.show()
	sand_marks.follow(player)
	grass_bend.follow(player)
	_rally()
	camera.make_current()
	hud.show()
	hud.refresh()
	player.thaw(PlayerBody.Hold.BATTLE)
	player.shelter(RESPITE)
	AudioManager.play_music(&"world")
	_play_region_bed(true)
	_engaged = false
	pass
