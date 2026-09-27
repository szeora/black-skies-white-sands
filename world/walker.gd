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
const JUMP_SPEED: float = 7.0
const AIR_GRIP: float = 0.35
const SLIDE_BOOST: float = 1.25
const SLIDE_PULL: float = 30.0
const SLIDE_FRICTION: float = 2.5
const SLIDE_MOST: float = 16.0
const SLIDE_LEAST: float = 1.5
const SLIDE_STEER: float = 1.5
const CLIMB_FROM: float = 0.2
const CLIMB_SLOW: float = 0.6
const DESCENT_SLOW: float = 0.8

# -------------------------------------------------------------------------------------------------

@export var ground: StringName = &"sand"
@export var wade_limit: float = INF

# -------------------------------------------------------------------------------------------------

var heading: Vector3 = Vector3.FORWARD
var swimming: bool = false
var sliding: bool = false
var airborne: bool = false
var grade: float = 0.0
var water: Vector2 = Vector2(-INF, -INF)

var _tread: float = 0.0
var _treads: int = 0
var _foot: AudioStreamPlayer3D = null
var _slide_speed: float = 0.0
var _slide_way: Vector3 = Vector3.ZERO

# =================================================================================================
# METHODS
# =================================================================================================

# A direction with its height dropped, for reasoning on the ground plane.
static func flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)

# Steers toward a wanted velocity with a grip, turns and lays footfalls. On land and in the
# shallows gravity holds it to the ground, the deeper the water the slower it wades, and a steep
# climb or descent slows it; past chest deep it swims, floating at the surface at a swimmer's
# pace, until the bottom rises under it again. In the air it keeps its way, steering only a
# little; sliding, it runs on down its way, pulled faster down a slope and slowed by the ground
# on the level. It never walks into water deeper than its `wade_limit`.
func move(want: Vector3, grip: float, delta: float) -> void:
	water = WaterBody.deepest_at(get_tree(), global_position.x, global_position.z)
	_set_swimming(water.y > (SWIM_UNTIL if swimming else SWIM_FROM))
	if swimming:
		sliding = false
	var pace: Vector3 = _held_back(Walker.flat(want))
	grade = _grade_along(Walker.flat(velocity) if Walker.flat(velocity).length() > STIR
			else pace)
	if swimming:
		pace *= SWIM_PACE
	elif water.y > 0.0:
		pace *= lerpf(1.0, WADE_SLOW, clampf(water.y / SWIM_FROM, 0.0, 1.0))
	elif not sliding:
		pace *= lerpf(1.0, CLIMB_SLOW, smoothstep(CLIMB_FROM, 0.7, grade)) \
				* lerpf(1.0, DESCENT_SLOW, smoothstep(CLIMB_FROM, 0.7, -grade))
	var glide: Vector3 = Walker.flat(velocity).lerp(pace, minf(grip * delta
			* (AIR_GRIP if airborne else 1.0), 1.0))
	if sliding:
		glide = _slid(pace, delta)
	var drop: float = 0.0 if is_on_floor() and not airborne else velocity.y - FALL * delta
	if swimming:
		drop = clampf((water.x - FLOAT_DEPTH - global_position.y) * FLOAT_GRIP, -FLOAT_RATE,
				FLOAT_RATE)
	velocity = Vector3(glide.x, drop, glide.z)
	move_and_slide()
	_land()
	_turn(delta)
	_pace(delta)
	_soak(delta)
	_show_motion()
	pass

# Springs into the air, from the ground only, and not while swimming; whether it did.
func jump() -> bool:
	if airborne or swimming or not is_on_floor():
		return false
	airborne = true
	sliding = false
	floor_snap_length = 0.0
	velocity.y = JUMP_SPEED
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.leap()
	return true

# Starts a slide along the way it is going, a little faster than it was going, from the ground
# only and never from a standstill; whether it did.
func slide() -> bool:
	var moving: Vector3 = Walker.flat(velocity)
	if sliding or airborne or swimming or not is_on_floor() or moving.length() < SLIDE_LEAST:
		return false
	sliding = true
	_slide_way = moving.normalized()
	_slide_speed = moving.length() * SLIDE_BOOST
	return true

# Ends a slide, getting up again.
func stop_sliding() -> void:
	sliding = false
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

# The velocity of a slide this step: its way turning only slowly toward where it is steered, its
# speed pulled up by the ground falling away ahead and worn down by the ground's grip, up to
# `SLIDE_MOST`; it ends of itself once it slows to a walk.
func _slid(pace: Vector3, delta: float) -> Vector3:
	if pace.length() > 0.01:
		_slide_way = _slide_way.slerp(pace.normalized(), minf(SLIDE_STEER * delta, 1.0))
	var fall: float = -_grade_along(_slide_way)
	_slide_speed = clampf(_slide_speed + (fall * SLIDE_PULL - SLIDE_FRICTION) * delta, 0.0,
			SLIDE_MOST)
	if _slide_speed < SLIDE_LEAST:
		sliding = false
	return _slide_way * _slide_speed

# How steeply the ground rises along a way on the level, as rise over run, below zero falling;
# nothing off the ground or with no way.
func _grade_along(way: Vector3) -> float:
	if not is_on_floor() or way.length() < 0.001:
		return 0.0
	var normal: Vector3 = get_floor_normal()
	return -Walker.flat(normal).dot(way.normalized()) / maxf(normal.y, 0.2)

# Comes down from a jump or a fall: the floor under it again, falling, it lands and holds to the
# ground once more; and walking off an edge sets it falling.
func _land() -> void:
	if airborne and is_on_floor() and velocity.y <= 0.0:
		airborne = false
		floor_snap_length = 0.0 if swimming else SNAP
	elif not airborne and not swimming and not is_on_floor() and velocity.y < -FALL * 0.25:
		airborne = true
	pass

# Tells the body how it moves, so it plays the clip for it.
func _show_motion() -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown == null or swimming:
		return
	var state: StringName = &"ground"
	if airborne:
		state = &"air"
	elif sliding:
		state = &"slide"
	shown.set_motion(state, grade)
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
