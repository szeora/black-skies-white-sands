class_name BattleCamera
extends Camera3D

# The battle's one camera, always tied to a character: over an acting ally's shoulder with the
# commands round them, turned aside and drawn back while a command's page is open or a deed is
# aimed, so the enemies stand clear of the cards on the left of the frame; in front of an acting
# foe with the party still in view; out wide for the walk-on and the victory. It leans toward
# whatever is aimed at, pushes in on a fall and shakes on a critical.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Shot { FIELD, SHOULDER }

# -------------------------------------------------------------------------------------------------

const EASE: float = 5.0
const SHAKE_FALL: float = 1.2
const SHAKE_RATE: float = 30.0
const SHAKE_MOST: float = 0.15
const FOE_SHARE: float = 0.3
const NEAR_HALF: float = 0.5
const BLOCK_WIDE: float = 1.6
const BLOCK_LIFT: float = 0.6
const MARK_SHARE: float = 0.3
const ENTER_REACH: float = 24.0
const PUNCH_TIME: float = 0.5
const PUNCH_SHARE: float = 0.35
const GROUND_CLEARANCE: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var focus: Vector3 = Vector3.ZERO
@export var yaw: float = -0.7
@export var pitch: float = 0.42
@export var distance: float = 50.0
@export var near_limit: float = 8.0
@export var far_limit: float = 64.0

# -------------------------------------------------------------------------------------------------

@export var over_back: float = 5.0
@export var over_high: float = 2.25
@export var over_side: float = 2.75
@export var over_ahead: float = 10.0
@export var over_aim: float = 1.5
@export var front_away: float = 16.0
@export var front_behind: float = 12.0
@export var front_high: float = 7.0
@export var browse_back: float = 6.5
@export var browse_high: float = 2.25
@export var browse_side: float = 2.5
@export var browse_turn: float = 18.0

# -------------------------------------------------------------------------------------------------

var shot: Shot = Shot.FIELD
var subject: Entity = null
var toward: Vector3 = Vector3.INF
var marked: Vector3 = Vector3.INF
var browsing: bool = false

var _eye: Vector3 = Vector3.ZERO
var _aim: Vector3 = Vector3.ZERO
var _power: float = 0.0
var _clock: float = 0.0
var _punch_at: Vector3 = Vector3.INF
var _punch: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Rides one unit's shoulder, leaning toward what they are aimed at.
func follow(unit: Entity, at: Vector3 = Vector3.INF) -> void:
	if unit == null or not unit.alive():
		frame_field()
		return
	shot = Shot.SHOULDER
	subject = unit
	toward = _local(at) if at.is_finite() else Vector3.INF
	pass

# Snaps the camera to the world camera's seat, so a fight opens from where the party stood.
func enter_from(seat: Transform3D) -> void:
	var stage: Node3D = _stage()
	_eye = stage.to_local(seat.origin) if stage != null else seat.origin
	var ahead: Vector3 = seat.origin - seat.basis.z * ENTER_REACH
	_aim = stage.to_local(ahead) if stage != null else ahead
	_place()
	pass

# Puts the camera at its goal at once rather than easing there.
func snap() -> void:
	var aim: Vector3 = _aim_goal()
	_eye = _punched(_seat_goal(aim))
	_aim = _turned(_eye, aim)
	_place()
	pass

# Turns the shoulder shot aside and draws it back while the player reads a page of deeds or aims
# one, so the enemies stand right of the cards; or brings it back over the shoulder.
func browse(on: bool) -> void:
	browsing = on
	pass

# Leans the shot toward a point, for whatever is being hovered.
func mark(point: Vector3) -> void:
	marked = _local(point) if point.is_finite() else Vector3.INF
	pass

# Pulls back to the wide shot of the whole court.
func frame_field(at: Vector3 = Vector3.ZERO) -> void:
	shot = Shot.FIELD
	subject = null
	toward = Vector3.INF
	focus = Vector3(at.x, 0.0, at.z)
	pass

# Pushes the shot in toward a point for a moment, which is what a kill gets.
func punch(point: Vector3, time: float = PUNCH_TIME) -> void:
	if not point.is_finite():
		return
	_punch_at = _local(point)
	_punch = maxf(_punch, time)
	pass

# Shakes the camera, unless the player has turned shake off.
func jolt(power: float) -> void:
	if not Settings.screen_shake:
		return
	_power = minf(_power + power, SHAKE_MOST)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Puts the camera at its goal at once rather than easing in from nowhere.
func _ready() -> void:
	snap()
	pass

# Eases the seat and the aim toward their goals, and runs the shake and the punch down.
func _process(delta: float) -> void:
	var glide: float = clampf(EASE * delta, 0.0, 1.0)
	var aim: Vector3 = _aim_goal()
	var seat: Vector3 = _punched(_seat_goal(aim))
	_eye = _eye.lerp(seat, glide)
	_aim = _aim.lerp(_turned(seat, aim), glide)
	_power = maxf(_power - SHAKE_FALL * delta, 0.0)
	_punch = maxf(_punch - delta, 0.0)
	_clock += delta * SHAKE_RATE
	_place()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The aim swung round the seat by the browse turn while browsing an ally's deeds, which carries
# the whole frame across to the right.
func _turned(seat: Vector3, aim: Vector3) -> Vector3:
	if not _browsing_ally():
		return aim
	return seat + (aim - seat).rotated(Vector3.UP, deg_to_rad(browse_turn))

# Whether the shot is the browsing one: over an ally's shoulder with a page or an aim open.
func _browsing_ally() -> bool:
	return browsing and shot == Shot.SHOULDER and is_instance_valid(subject) \
			and subject.team == Entity.Team.ALLY

# A seat pulled part of the way toward a punched-at point.
func _punched(seat: Vector3) -> Vector3:
	if _punch <= 0.0 or not _punch_at.is_finite():
		return seat
	var share: float = PUNCH_SHARE * clampf(_punch / PUNCH_TIME, 0.0, 1.0)
	return seat.lerp(Vector3(_punch_at.x, seat.y, _punch_at.z), share)

# The seat itself: over an ally's shoulder, in front of a foe, or out on the wide shot. The aim
# is passed in because _process needs it too, and working it out twice a frame is wasted.
func _seat_goal(aim: Vector3) -> Vector3:
	if shot == Shot.SHOULDER and is_instance_valid(subject):
		var here: Vector3 = _local(subject.global_position)
		var way: Vector3 = _flat(aim - here)
		if way.length() < 0.01:
			way = _facing(subject)
		way = way.normalized()
		if subject.team != Entity.Team.ALLY:
			var span: float = _flat(toward - here).length() if toward.is_finite() \
					else front_away
			var back: float = clampf(span + front_behind, front_away, far_limit)
			var seat: Vector3 = here + way * back + Vector3.UP * front_high \
					+ way.cross(Vector3.UP) * over_side
			seat.y += _clearance(subject, seat, here)
			return seat
		if _browsing_ally():
			return here - way * browse_back + Vector3.UP * browse_high \
					+ way.cross(Vector3.UP) * browse_side
		return here - way * over_back + Vector3.UP * over_high \
				+ way.cross(Vector3.UP) * over_side
	var away: float = clampf(distance, near_limit, far_limit)
	return focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * away

# What the camera looks at: the subject, leaned toward their target and the hovered mark.
func _aim_goal() -> Vector3:
	var goal: Vector3 = focus
	if shot == Shot.SHOULDER and is_instance_valid(subject):
		var here: Vector3 = _local(subject.global_position) + Vector3.UP * over_aim
		if subject.team != Entity.Team.ALLY:
			goal = here.lerp(Vector3(toward.x, here.y, toward.z), FOE_SHARE) \
					if toward.is_finite() else here
		else:
			var aimed_at: Vector3 = toward if toward.is_finite() \
					else here + _facing(subject) * over_ahead
			var ahead: Vector3 = _flat(aimed_at - here)
			if ahead.length() < 0.01:
				ahead = _facing(subject)
			goal = here + ahead.normalized() * over_ahead
	if marked.is_finite():
		goal = goal.lerp(Vector3(marked.x, goal.y, marked.z), MARK_SHARE)
	return goal

# How far to lift the shot so a taller body between camera and subject does not block it.
func _clearance(body: Entity, eye: Vector3, aim: Vector3) -> float:
	var stage: Battle = _stage() as Battle
	if stage == null:
		return 0.0
	var from: Vector2 = Vector2(eye.x, eye.z)
	var span: Vector2 = Vector2(aim.x, aim.z) - from
	var reach: float = span.length()
	if reach < 0.01:
		return 0.0
	var way: Vector2 = span / reach
	var lift: float = 0.0
	for one: Entity in stage.units():
		if one == body or not one.visible:
			continue
		var at: Vector3 = _local(one.global_position)
		var along: float = (Vector2(at.x, at.z) - from).dot(way)
		if along <= reach * NEAR_HALF or along >= reach:
			continue
		var aside: float = (Vector2(at.x, at.z) - from - way * along).length()
		if aside > BLOCK_WIDE * one.stature():
			continue
		lift = maxf(lift, maxf(one.height() - body.height(), 0.0) + BLOCK_LIFT)
	return lift

# A direction with its height dropped.
func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)

# The direction a unit is facing.
func _facing(unit: Entity) -> Vector3:
	return Vector3(-sin(unit.rotation.y), 0.0, -cos(unit.rotation.y))

# A world point in the battle stage's own space, since the stage is rotated to the world.
func _local(point: Vector3) -> Vector3:
	var stage: Node3D = _stage()
	return stage.to_local(point) if stage != null else point

# Puts the camera at its eased seat with the shake applied, never under the ground, looking at
# its eased aim. A fight on the dunes can put a seat inside a rise behind the party.
func _place() -> void:
	var shake: Vector3 = Vector3(sin(_clock * 1.7), cos(_clock * 2.3), sin(_clock * 1.3)) * _power
	position = _eye + shake
	if is_inside_tree():
		var floor_height: float = GroundRay.point_below(get_world_3d(), global_position).y
		if global_position.y < floor_height + GROUND_CLEARANCE:
			global_position.y = floor_height + GROUND_CLEARANCE
	var stage: Node3D = _stage()
	var aim: Vector3 = _aim + shake * 0.5
	look_at(stage.to_global(aim) if stage != null else aim, Vector3.UP)
	pass

# The battle node this camera sits under.
func _stage() -> Node3D:
	return get_parent_node_3d()
