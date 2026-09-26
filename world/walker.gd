class_name Walker
extends CharacterBody3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TURN_RATE: float = 12.0
const STIR: float = 0.25
const FALL: float = 24.0
const SNAP: float = 0.5
const STRIDE: float = 2.0
const FOOT_REACH: float = 24.0
const FOOT_DROP: float = 1.5
const FOOT_SIZE: float = 3.0
const FOOT_LIFT: float = 0.5
const FLOOR_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.GROUND
const GROUP: StringName = &"walkers"
const WADE_SLOW: float = 0.55
const WADE_HEARD: float = 0.08
const SWIM_FROM: float = 1.45
const WET_FROM: float = 0.03
const WET_SPLASH: float = 0.2
const WET_WHOLE: float = 2.4
const DRY_TIME: float = 45.0
const SWIM_UNTIL: float = 1.3
const SWIM_PACE: float = 0.55
const FLOAT_DEPTH: float = 0.4
const FLOAT_GRIP: float = 4.0
const FLOAT_RATE: float = 4.0
const LOOK_AHEAD: float = 0.75

# -------------------------------------------------------------------------------------------------

@export var ground: StringName = &"sand"
@export var wade_limit: float = INF

# -------------------------------------------------------------------------------------------------

var heading: Vector3 = Vector3.FORWARD
var swimming: bool = false
var water: Vector2 = Vector2(-INF, -INF)

var _tread: float = 0.0
var _treads: int = 0
var _foot: AudioStreamPlayer3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# A direction with its height dropped, for reasoning on the ground plane.
static func flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)

# Steers toward a wanted velocity with a grip, turns and lays footfalls. On land and in the
# shallows gravity holds it to the ground, and the deeper the water the slower it wades; past
# chest deep it swims, floating at the surface at a swimmer's pace, until the bottom rises under
# it again. It never walks into water deeper than its `wade_limit`.
func move(want: Vector3, grip: float, delta: float) -> void:
	water = WaterBody.deepest_at(get_tree(), global_position.x, global_position.z)
	_set_swimming(water.y > (SWIM_UNTIL if swimming else SWIM_FROM))
	var pace: Vector3 = _held_back(Walker.flat(want))
	if swimming:
		pace *= SWIM_PACE
	elif water.y > 0.0:
		pace *= lerpf(1.0, WADE_SLOW, clampf(water.y / SWIM_FROM, 0.0, 1.0))
	var glide: Vector3 = Walker.flat(velocity).lerp(pace, minf(grip * delta, 1.0))
	var drop: float = 0.0 if is_on_floor() else velocity.y - FALL * delta
	if swimming:
		drop = clampf((water.x - FLOAT_DEPTH - global_position.y) * FLOAT_GRIP, -FLOAT_RATE,
				FLOAT_RATE)
	velocity = Vector3(glide.x, drop, glide.z)
	move_and_slide()
	_turn(delta)
	_pace(delta)
	_soak(delta)
	pass

# The ground material underfoot, rayed for below the walker, falling back to the export; water
# once the walker is wading deep enough to splash. On the terrain it is whatever the ground map
# says lies there (Terrain.footing_at()): sand, stone or grass.
func footing() -> StringName:
	if water.y > WADE_HEARD:
		return &"water"
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = global_position + Vector3.UP * FOOT_LIFT
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from,
			from + Vector3.DOWN * FOOT_DROP)
	query.exclude = [get_rid()]
	var found: Node = space.intersect_ray(query).get("collider", null) as Node
	var land: Terrain = found.get_parent() as Terrain if found != null else null
	if land != null:
		return land.footing_at(global_position.x, global_position.z)
	if found != null:
		for kind: StringName in AudioManager.GROUNDS:
			if found.is_in_group(kind):
				return kind
	return ground

# Points the walker along a direction at once, without easing.
func face(way: Vector3) -> void:
	var level: Vector3 = Walker.flat(way)
	if level.length() < 0.001:
		return
	heading = level.normalized()
	rotation.y = atan2(-heading.x, -heading.z)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets the floor snap so walking down a slope does not leave the ground, keeps the pace the same
# up a slope as down it, and joins the walkers the water ripples round.
func _ready() -> void:
	floor_snap_length = SNAP
	floor_constant_speed = true
	add_to_group(GROUP)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Counts distance walked and lays a footfall every stride.
func _pace(delta: float) -> void:
	if not is_on_floor():
		_tread = 0.0
		return
	_tread += Walker.flat(velocity).length() * delta
	if _tread < STRIDE:
		return
	_tread = 0.0
	_footfall()
	pass

# Plays the next footfall for the ground underfoot, in 3D where the walker stands.
func _footfall() -> void:
	var stream: AudioStream = AudioManager.get_footstep(footing(), _treads)
	_treads += 1
	if stream == null:
		return
	if _foot == null:
		_foot = AudioStreamPlayer3D.new()
		_foot.name = "Foot"
		_foot.bus = AudioManager.SOUND_BUS
		_foot.unit_size = FOOT_SIZE
		_foot.max_distance = FOOT_REACH
		add_child(_foot)
	_foot.stream = stream
	_foot.pitch_scale = 0.94 + 0.04 * float(posmod(_treads, 3))
	_foot.play()
	pass

# Starts or stops swimming, laying the body along the water or standing it up again.
func _set_swimming(on: bool) -> void:
	if on == swimming:
		return
	swimming = on
	floor_snap_length = 0.0 if on else SNAP
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.set_swimming(on)
	pass

# Wets the body as high as the water reaches it (all of it while swimming, a splash over the
# waterline while wading), and lets it dry out over `DRY_TIME` once it is back on land.
func _soak(delta: float) -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown == null:
		return
	var line: float = shown.wet_line
	var amount: float = shown.wetness
	if water.y > WET_FROM:
		line = maxf(line, WET_WHOLE if swimming else water.y + WET_SPLASH)
		amount = 1.0
	elif amount > 0.0:
		amount = maxf(amount - delta / DRY_TIME, 0.0)
		line = line if amount > 0.0 else 0.0
	else:
		return
	shown.set_wet(line, amount)
	pass

# A wanted walk, stopped short where it would carry the walker into water deeper than it goes.
func _held_back(want: Vector3) -> Vector3:
	if wade_limit == INF or want.length_squared() < 0.0001:
		return want
	var ahead: Vector3 = global_position + want.normalized() * LOOK_AHEAD
	var there: float = WaterBody.deepest_at(get_tree(), ahead.x, ahead.z).y
	if there > wade_limit and there > water.y:
		return Vector3.ZERO
	return want

# Eases the walker around to face the way it is actually moving.
func _turn(delta: float) -> void:
	var motion: Vector3 = Walker.flat(velocity)
	if motion.length() < STIR:
		return
	heading = motion.normalized()
	var goal: float = atan2(-heading.x, -heading.z)
	rotation.y = lerp_angle(rotation.y, goal, minf(TURN_RATE * delta, 1.0))
	pass
