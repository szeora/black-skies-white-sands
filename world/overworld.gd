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
const CLEAR_STEP: float = 4.0
const CLEAR_RINGS: int = 12
const CLEAR_WAYS: int = 8
const CLEAR_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.ROAMERS
const CLEAR_HIGH: float = 64.0
const COURT_SIZE: Vector2 = Vector2(Battle.FOOTPRINT.x, Battle.FOOTPRINT.z)
const COURT_RELIEF: float = 1.5
const STAGE_STEEP: float = 35.0
const SHORE_MARGIN: float = 0.3
const HOME_TINT: Color = Color(0.72, 0.66, 0.9)
const PARTY_TINT: Color = Palette.PARTY
const FOE_TINT: Color = Palette.FOE
const RELIC_TINT: Color = Palette.GOLD
const PARTY_WIDE: float = 5.0
const MARK_WIDE: float = 4.0
const SEA_FLOOR: Vector3 = Vector3(96.0, 1.0, 96.0)
const ASHORE_STEP: float = 1.0
const ASHORE_DEPTH: float = 0.3
const APPROACH_STEP: float = PI / 16.0
const APPROACH_STEPS: int = 4
const BED_CHECK: float = 0.5
const BEDS: Array[StringName] = [&"forest", &"mountains", &"sands"]
const TALK_REACH: float = 2.5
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

var _engaged: bool = false
var _at_gate: bool = false
var _foe: EnemyGroup = null
var _arena: Vector3 = Vector3.ZERO
var _bearing: float = 0.0
var _hidden: Array[Node3D] = []
var _groups: Array[EnemyGroup] = []
var _shards: Array[Pickup] = []
var _npcs: NpcHost = null
var _sea_floor: StaticBody3D = null
var _bed: StringName = &""
var _bed_clock: float = 0.0
var _company: Follower = null
var _bantering: bool = false
var _banters_told: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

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
	AudioManager.play_music(&"world")
	_play_region_bed(true)
	_reveal(true)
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

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Offers a talk with a companion who lingers within reach of the leader, when nothing else (the
# tower's door, an NPC) has the prompt.
func _offer_banter() -> void:
	if player.is_frozen() or _at_gate or _npcs.guest != null:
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
	hud.prompt("Talk with %s" % near.record.display_name if near != null else "")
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
# and forth; at once, whatever was playing, when `now`.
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
		_bed = wanted
		AudioManager.play_ambience(_bed)
	pass

# Tells every piece of dressing where the camera looks at the leader from, and how far the view
# of them is clouded (WorldCamera.clouded), so crags and trees open round the party only while
# something solid hides most of them (dressing.gdshaderinc); nothing opens while a fight stands.
func _open_sight(open: bool) -> void:
	RenderingServer.global_shader_parameter_set(&"sight_eye", camera.global_position)
	RenderingServer.global_shader_parameter_set(&"sight_subject",
			player.global_position + Vector3.UP * Terrain.SIGHT_CHEST)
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

# The corner map's marks: the tower, the packs (but not those lying in wait as rocks), the relics
# and the party.
func _map_marks() -> Array[MapMark]:
	var roll: Array[MapMark] = [MapMark.of(Vector2.ZERO, "Tower", HOME_TINT, MARK_WIDE)]
	for group: EnemyGroup in _groups:
		if is_instance_valid(group) and not group.lurking():
			roll.append(MapMark.of(Vector2(group.global_position.x, group.global_position.z),
					"", FOE_TINT, MARK_WIDE))
	for shard: Pickup in _shards:
		if is_instance_valid(shard) and not shard.is_queued_for_deletion():
			roll.append(MapMark.of(Vector2(shard.global_position.x, shard.global_position.z),
					"", RELIC_TINT, MARK_WIDE))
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
		shard.gathered.connect(_on_gathered)
		_shards.append(shard)
	pass

# Re-forms the trail behind the leader and sets how far the party sees.
func _rally() -> void:
	var party: Array[Character] = save_data.party()
	if not party.is_empty():
		player.dress(party[0])
	followers.form(player, party)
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

# The nearest ground a battlefield can stand on, searched in rings outward. The fight is never
# given flattened ground: its court lies over the land as it is, so the search wants the whole
# court dry and clear of props, within COURT_RELIEF of its own level, and nothing under it
# steeper than STAGE_STEEP. With no spot that good, it takes the gentlest dry and clear
# one it saw, and with none of those either, the spot itself. Only a pack standing somewhere no
# court fits needs it; the spot a pack stands on is otherwise the fight's.
func _clearing(near: Vector3, yaw: float) -> Vector3:
	var gentlest: Vector3 = Vector3.INF
	var least: float = INF
	for ring: int in range(CLEAR_RINGS + 1):
		var ways: int = CLEAR_WAYS if ring > 0 else 1
		for way: int in range(ways):
			var turn: float = TAU * float(way) / float(ways)
			var at: Vector3 = _staged(near + Vector3(cos(turn), 0.0, sin(turn)) * CLEAR_STEP
					* float(ring), yaw)
			if not _dry(at, yaw) or not _blockers(at, yaw).is_empty():
				continue
			var rough: float = _roughness(at, yaw)
			if rough <= 1.0:
				return at
			if rough < least:
				least = rough
				gentlest = at
	return gentlest if gentlest.is_finite() else _staged(near, yaw)

# The bearing a fight at a pack's spot is staged on: the court turned so the party's side faces
# the way they came, or as little off that as the ground allows, a sixteenth of a turn at a time
# out to an eighth either way; the gentlest dry bearing when none is gentle enough.
func _approach(group: EnemyGroup) -> float:
	var way: Vector3 = Walker.flat(group.global_position - player.global_position)
	var straight: float = atan2(-way.z, way.x) if way.length() > 0.01 else camera.yaw()
	var best: float = straight
	var least: float = INF
	for step: int in range(APPROACH_STEPS * 2 + 1):
		@warning_ignore("integer_division")
		var turn: float = straight + APPROACH_STEP * float((step + 1) / 2) \
				* (1.0 if step % 2 == 1 else -1.0)
		var at: Vector3 = _staged(group.global_position, turn)
		if not _dry(at, turn):
			continue
		var rough: float = _roughness(at, turn)
		if rough <= 1.0:
			return turn
		if rough < least:
			least = rough
			best = turn
	return best

# Where each of the party stands, the leader first, which is where each walks on to the court from.
func _party_spots() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array([player.global_position])
	for one: Follower in followers.walkers():
		found.append(one.global_position)
	return found

# Whether a court at a spot stands clear of every water, the sea and each pool, by a margin. Only
# the court: everyone walks on from where they stood, so no lane beyond it is ever walked.
func _dry(at: Vector3, yaw: float) -> bool:
	for body: WaterBody in waters():
		if not body.is_dry(at, yaw, COURT_SIZE, SHORE_MARGIN):
			return false
	return true

# The same spot raised or lowered to the mean height of the ground its court would cover.
func _staged(at: Vector3, yaw: float) -> Vector3:
	return Vector3(at.x, terrain.mean_height(at, yaw, COURT_SIZE), at.z)

# How rough the ground under a court at this spot is, as a share of what a fight tolerates: at
# or under 1 its relief and its slopes are both within their limits.
func _roughness(at: Vector3, yaw: float) -> float:
	var relief: float = terrain.unevenness(at, yaw, COURT_SIZE, at.y) / COURT_RELIEF
	var steep: float = terrain.steepest_under(at, yaw, COURT_SIZE) / STAGE_STEEP
	return maxf(relief, steep)

# Whether a point falls inside the staged battlefield.
func _on_stage(point: Vector3) -> bool:
	var local: Vector3 = Basis(Vector3.UP, _bearing).inverse() * (point - _arena)
	return absf(local.x) <= Battle.FOOTPRINT.x * 0.5 and absf(local.z) <= Battle.FOOTPRINT.z * 0.5

# Everything standing where a battlefield would go.
func _blockers(at: Vector3, yaw: float) -> Array[Node3D]:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(Battle.FOOTPRINT.x, CLEAR_HIGH, Battle.FOOTPRINT.z)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	query.collision_mask = CLEAR_MASK
	var found: Array[Node3D] = []
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 32):
		var thing: Node3D = hit.get("collider") as Node3D
		if thing != null and not found.has(thing):
			found.append(thing)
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

# Enters the tower at its door, or talks to whoever the party is standing by.
func _on_interacted() -> void:
	if _engaged or player.is_frozen():
		return
	if not _at_gate:
		if not _npcs.interact():
			_banter_with(_company)
		return
	_engaged = true
	player.freeze(PlayerBody.Hold.DOOR)
	save_data.in_world = false
	SceneManager.go_to(SceneManager.TOWER)
	pass

# Takes a relic into the bag, once, and plays it away.
func _on_gathered(shard: Pickup) -> void:
	if not save_data.stow(shard.key, shard.article):
		return
	_shards.erase(shard)
	shard.vanish()
	hud.refresh()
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
	_bearing = _approach(group)
	_arena = _staged(group.global_position, _bearing)
	if not _dry(_arena, _bearing):
		_arena = _clearing(group.global_position, _bearing)
	_hidden = _blockers(_arena, _bearing)
	for shard: Pickup in _shards:
		if is_instance_valid(shard) and _on_stage(shard.global_position):
			_hidden.append(shard)
	for other: EnemyGroup in _groups:
		if other != group and is_instance_valid(other) and _on_stage(other.global_position):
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
		GameState.save()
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
