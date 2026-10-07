class_name Walker
extends CharacterBody3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TURN_RATE: float = 12.0
const STIR: float = 0.25
const TURN_FROM: float = 0.75
const FALL: float = 24.0
const STAIRS_LIFT: float = 0.3
const STAIRS_DROP: float = 0.6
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
const JUMP_SPEED: float = 9.0
const AIR_GRIP: float = 0.35
const DASH_SPEED: float = 16.0
const DASH_TIME: float = 0.25
const DASH_REST: float = 0.5
const DASH_SLIDE_FROM: float = -0.15
const SLIDE_HOLD: float = 0.5
const RUN_SCALE: float = 1.5
const LAND_HEARD: float = 3.0
const HISS_QUIET: float = -18.0
const SLIDE_BOOST: float = 1.25
const SLIDE_PULL: float = 30.0
const SLIDE_FRICTION: float = 2.5
const SLIDE_MOST: float = 16.0
const SLIDE_LEAST: float = 1.5
const SLIDE_STEER: float = 1.5
const CLIMB_FROM: float = 0.2
const CLIMB_SLOW: float = 0.6
const DESCENT_SLOW: float = 0.8
const GLANCE_STEP: float = 0.25
const GLANCE_REACH: float = 10.0
const MOUNT_PACE: float = 1.25
const MOUNT_STEER: float = 2.0
const MOUNT_SURGE: float = 12.0
const MOUNT_REIN: float = 16.0
const MOUNT_TURN: float = 4.0
const MOUNT_JUMP: float = 1.25

# -------------------------------------------------------------------------------------------------

@export var ground: StringName = &"sand"
@export var wade_limit: float = INF

# -------------------------------------------------------------------------------------------------

var heading: Vector3 = Vector3.FORWARD
var swimming: bool = false
var sliding: bool = false
var airborne: bool = false
var running: bool = false
var grade: float = 0.0
var water: Vector2 = Vector2(-INF, -INF)
var steed: Beast = null
var guise: Shape = null
var mount_kept: Beast = null
var shape_kept: Shape = null
var indoors: bool = false

var _tread: float = 0.0
var _treads: int = 0
var _foot: AudioStreamPlayer3D = null
var _slide_speed: float = 0.0
var _slide_way: Vector3 = Vector3.ZERO
var _slide_age: float = 0.0
var _dash_left: float = 0.0
var _dash_rest: float = 0.0
var _dash_way: Vector3 = Vector3.ZERO
var _air_dashed: bool = false
var _falling: float = 0.0
var _moves: AudioStreamPlayer3D = null
var _hiss: AudioStreamPlayer3D = null
var _glance_clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Says what this walker's archetypes give it to cross the world with (GAME.md, Archetypes): the
# mount a Knight rides, which it starts on (but indoors, where it is kept outside for later), and
# the shape a Druid may take, which it starts out of. With neither it walks. Told the same again,
# it stays as it is: whoever got down from their mount, or took their shape, is not put back by
# the trail re-forming after a fight.
func ways(mount: Beast, shape: Shape) -> void:
	if mount == mount_kept and shape == shape_kept:
		return
	mount_kept = mount
	shape_kept = shape
	take_shape(null)
	saddle(null if indoors else mount)
	pass

# Puts the walker on a mount, or back on its feet with none. Mounted it goes faster and jumps
# higher, but is steered like a horse: it comes round in an arc, gathers its pace and gives it up
# over a moment, and neither dashes nor slides.
func saddle(kind: Beast) -> void:
	steed = kind
	sliding = false
	_dash_left = 0.0
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.ride(kind)
	pass

# Climbs down from the mount over a time (Avatar.alight()), keeping it as theirs to get back on
# later, and hands the mount over to whoever keeps it meanwhile; null when not riding.
func alight(time: float) -> Creature:
	if steed == null:
		return null
	steed = null
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	return shown.alight(time) if shown != null else null

# Climbs onto a mount standing beside them over a time (Avatar.board()).
func board(horse: Creature, time: float) -> void:
	if horse == null:
		return
	steed = horse.beast
	sliding = false
	_dash_left = 0.0
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.board(horse, time)
	pass

# Whether the walker is on a mount.
func riding() -> bool:
	return steed != null

# Changes the walker into a beast's shape, or back into its own with none: faster on land, and
# as fast in the water as out of it.
func take_shape(worn: Shape) -> void:
	guise = worn
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.shift(worn.beast if worn != null else null)
	pass

# Whether the walker wears a beast's shape.
func shaped() -> bool:
	return guise != null

# How much faster than on its own feet the walker goes as it is: on a mount (but not swimming,
# when the mount swims no faster than a person), or in a shape.
func gait() -> float:
	if riding() and not swimming:
		return MOUNT_PACE
	return guise.pace_scale if guise != null else 1.0

# A direction with its height dropped, for reasoning on the ground plane.
static func flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)

# Steers toward a wanted velocity with a grip (or, mounted, as a horse is reined), turns and
# lays footfalls. On land and in the shallows gravity holds it to the ground, the deeper the
# water the slower it wades, and a steep climb or descent slows it (but never stairs, walked at
# full pace and never slid down); past chest deep it swims, floating at the surface at a
# swimmer's pace, until the bottom rises under it again. In the air it keeps its way, steering
# only a little; dashing, it bursts along its way, hanging in the air while it lasts; sliding, it
# runs on down its way, pulled faster down a slope and slowed by the ground on the level. It
# never walks into water deeper than its `wade_limit`.
func move(want: Vector3, grip: float, delta: float) -> void:
	water = WaterBody.deepest_at(get_tree(), global_position.x, global_position.z)
	_set_swimming(water.y > (SWIM_UNTIL if swimming else SWIM_FROM))
	_dash_rest = maxf(_dash_rest - delta, 0.0)
	if swimming:
		sliding = false
		_dash_left = 0.0
	var pace: Vector3 = _held_back(Walker.flat(want))
	grade = _grade_along(Walker.flat(velocity) if Walker.flat(velocity).length() > STIR
			else pace)
	if swimming:
		pace *= 1.0 if shaped() else SWIM_PACE
	elif water.y > 0.0:
		pace *= lerpf(1.0, WADE_SLOW, clampf(water.y / SWIM_FROM, 0.0, 1.0))
	elif not sliding and not on_stairs():
		pace *= lerpf(1.0, CLIMB_SLOW, smoothstep(CLIMB_FROM, 0.7, grade)) \
				* lerpf(1.0, DESCENT_SLOW, smoothstep(CLIMB_FROM, 0.7, -grade))
	if sliding and on_stairs():
		stop_sliding()
	var glide: Vector3 = Walker.flat(velocity).lerp(pace, minf(grip * delta
			* (AIR_GRIP if airborne else 1.0), 1.0))
	if riding() and not swimming and not airborne:
		glide = _reined(pace, delta)
	if sliding:
		_slide_age += delta
		glide = _slid(pace, delta)
	elif _dash_left > 0.0:
		_dash_left -= delta
		glide = _dash_way * DASH_SPEED
	var drop: float = 0.0 if is_on_floor() and not airborne else velocity.y - FALL * delta
	if _dash_left > 0.0 and airborne:
		drop = 0.0
	if swimming:
		drop = clampf((water.x - FLOAT_DEPTH - global_position.y) * FLOAT_GRIP, -FLOAT_RATE,
				FLOAT_RATE)
		_float_body()
	_falling = maxf(-velocity.y, 0.0)
	velocity = Vector3(glide.x, drop, glide.z)
	move_and_slide()
	_land()
	_turn(delta)
	_pace(delta)
	_soak(delta)
	_hush_slide()
	_show_motion()
	pass

# Springs into the air, from the ground only, and not while swimming; whether it did.
func jump() -> bool:
	if airborne or swimming or not is_on_floor():
		return false
	airborne = true
	sliding = false
	floor_snap_length = 0.0
	velocity.y = JUMP_SPEED * (MOUNT_JUMP if riding() else 1.0)
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.leap()
	_move_sound(&"jump")
	return true

# Bursts along a way (the way it faces, given none), on the ground or once in the air; on ground
# that falls away along that way it drops into a slide instead, which carries it on down the
# slope (but on stairs it dashes: stairs are run and dashed, slopes slid). Never while swimming,
# sliding, or too soon after the last one; whether it did.
func dash(way: Vector3) -> bool:
	if swimming or sliding or riding() or _dash_rest > 0.0 or (airborne and _air_dashed):
		return false
	var level: Vector3 = Walker.flat(way)
	level = level.normalized() if level.length() > 0.01 else heading
	_dash_rest = DASH_REST
	if not airborne and is_on_floor() and _grade_along(level) < DASH_SLIDE_FROM \
			and not on_stairs():
		_begin_slide(level, maxf(Walker.flat(velocity).length(), DASH_SPEED * 0.5))
		return true
	_dash_way = level
	_dash_left = DASH_TIME
	if airborne:
		_air_dashed = true
		velocity.y = 0.0
	face(level)
	_move_sound(&"dash")
	return true

# Whether it is bursting along a dash right now.
func dashing() -> bool:
	return _dash_left > 0.0

# Starts a slide along the way it is going, a little faster than it was going, from the ground
# only, never on stairs and never from a standstill; whether it did.
func slide() -> bool:
	var moving: Vector3 = Walker.flat(velocity)
	if sliding or airborne or swimming or riding() or not is_on_floor() or on_stairs() \
			or moving.length() < SLIDE_LEAST:
		return false
	_begin_slide(moving.normalized(), moving.length() * SLIDE_BOOST)
	return true

# How long the slide under way has lasted, which is what lets a slide begun by a dash run a moment
# before letting go of the button ends it.
func slide_age() -> float:
	return _slide_age if sliding else 0.0

# Whether it stands on built stone (the Tower's stairs, its stepped base, its floors) rather than
# on the ground: what lies just under its feet is in the group `stone`. Rayed for, not read off
# what it touched last step, since a walker standing still touches nothing.
func on_stairs() -> bool:
	if not is_on_floor():
		return false
	var from: Vector3 = global_position + Vector3.UP * STAIRS_LIFT
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from,
			from + Vector3.DOWN * (STAIRS_LIFT + STAIRS_DROP))
	query.collision_mask = FLOOR_MASK
	query.exclude = [get_rid()]
	var found: Node = get_world_3d().direct_space_state.intersect_ray(query).get("collider",
			null) as Node
	return found != null and found.is_in_group(TowerBuilding.STONE)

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

# Every so often turns the head toward the nearest thing of interest close by — a Nightmare, a
# relic, someone to talk to (Avatar.INTERESTS) — or lets it settle when there is none.
func _process(delta: float) -> void:
	_glance_clock -= delta
	if _glance_clock > 0.0:
		return
	_glance_clock = GLANCE_STEP
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.look_toward(_interest(shown))
	pass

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

# Counts distance walked and lays a footfall every stride; a slide or a dash lays none, since
# nobody is stepping.
func _pace(delta: float) -> void:
	if not is_on_floor() or sliding or dashing():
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
		_foot = _sound_player("Foot")
	_foot.stream = stream
	_foot.pitch_scale = 0.94 + 0.04 * float(posmod(_treads, 3))
	_foot.play()
	pass

# Sets off on a slide along a way at a speed, the sand hissing under it for as long as it lasts.
func _begin_slide(way: Vector3, speed_now: float) -> void:
	sliding = true
	_slide_age = 0.0
	_slide_way = way
	_slide_speed = speed_now
	_dash_left = 0.0
	face(way)
	var hiss: AudioStream = AudioManager.get_sound(&"slide")
	if hiss == null:
		return
	if _hiss == null:
		_hiss = _sound_player("Hiss")
	_hiss.stream = hiss
	_hiss.play()
	pass

# Keeps the slide's hiss as loud as the slide is fast, and lets it go once the slide ends.
func _hush_slide() -> void:
	if _hiss == null or not _hiss.playing:
		return
	if not sliding or airborne:
		_hiss.stop()
		return
	_hiss.volume_db = lerpf(HISS_QUIET, 0.0, clampf(_slide_speed / SLIDE_MOST, 0.0, 1.0))
	pass

# Plays one of the moves' own sounds (a jump, a landing, a dash) in 3D where the walker is.
func _move_sound(key: StringName) -> void:
	var stream: AudioStream = AudioManager.get_sound(key)
	if stream == null:
		return
	if _moves == null:
		_moves = _sound_player("Moves")
	_moves.stream = stream
	_moves.play()
	pass

# A 3D voice on the walker for its steps and moves, made the first time one is needed.
func _sound_player(called: String) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.name = called
	voice.bus = AudioManager.SOUND_BUS
	voice.unit_size = FOOT_SIZE
	voice.max_distance = FOOT_REACH
	add_child(voice)
	return voice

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

# Comes down from a jump or a fall: the floor under it again, falling, it lands, heard if it came
# down hard enough, and holds to the ground once more, a dash in the air its own again; and
# walking off an edge sets it falling.
func _land() -> void:
	if airborne and is_on_floor() and velocity.y <= 0.0:
		airborne = false
		_air_dashed = false
		floor_snap_length = 0.0 if swimming else SNAP
		if _falling > LAND_HEARD:
			_move_sound(&"land")
	elif not airborne and not swimming and not is_on_floor() and velocity.y < -FALL * 0.25:
		airborne = true
	pass

# Where the nearest thing of interest within `GLANCE_REACH` is looked at, INF for nothing near;
# what is hidden, a boulder a pack lies as for one, draws no look.
func _interest(shown: Avatar) -> Vector3:
	var best: Vector3 = Vector3.INF
	var nearest: float = GLANCE_REACH
	for node: Node in get_tree().get_nodes_in_group(Avatar.INTERESTS):
		var spot: Node3D = node as Node3D
		if spot == null or spot == shown or not spot.is_visible_in_tree():
			continue
		var gap: float = spot.global_position.distance_to(global_position)
		if gap < nearest:
			nearest = gap
			best = spot.call(&"gaze_point") if spot.has_method(&"gaze_point") \
					else spot.global_position + Vector3.UP * Avatar.INTEREST_HEIGHT
	return best

# Tells the body how it moves, so it plays the clip for it.
func _show_motion() -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown == null or swimming:
		return
	var state: Avatar.Motion = Avatar.Motion.GROUND
	if dashing():
		state = Avatar.Motion.DASH
	elif airborne:
		state = Avatar.Motion.AIR
	elif sliding:
		state = Avatar.Motion.SLIDE
	elif running and Walker.flat(velocity).length() > STIR:
		state = Avatar.Motion.SPRINT
	shown.set_motion(state, grade)
	pass

# Tells a swimming body where the surface stands, so it keeps its shoulders over it.
func _float_body() -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.surface = water.x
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

# Eases the walker around to face the way it is actually moving, once it moves at something like a
# walk (`TURN_FROM`): never round to a shove from the crowd or a shuffle into place, which turn
# every way in a moment and would set it twitching.
func _turn(delta: float) -> void:
	var motion: Vector3 = Walker.flat(velocity)
	if motion.length() < TURN_FROM:
		return
	heading = motion.normalized()
	var goal: float = atan2(-heading.x, -heading.z)
	var rate: float = MOUNT_TURN if riding() and not swimming else TURN_RATE
	rotation.y = lerp_angle(rotation.y, goal, minf(rate * delta, 1.0))
	pass

# A mounted walker's way along the ground this step: it cannot turn on the spot, so its way comes
# round toward where it is asked to go at `MOUNT_STEER`, and its pace gathers at `MOUNT_SURGE`
# and is given up at `MOUNT_REIN`, never at once.
func _reined(pace: Vector3, delta: float) -> Vector3:
	var now: Vector3 = Walker.flat(velocity)
	var way: Vector3 = now.normalized() if now.length() > STIR else heading
	var asked: float = pace.length()
	if asked > 0.01:
		way = way.slerp(pace / asked, minf(MOUNT_STEER * rein() * delta, 1.0)).normalized()
	var gain: float = (MOUNT_SURGE if asked > now.length() else MOUNT_REIN) * rein()
	return way * move_toward(now.length(), asked, gain * delta)

# How much more readily than the leader's this walker's mount answers the rein: as readily, for
# anyone but a follower, who has a place to keep.
func rein() -> float:
	return 1.0
