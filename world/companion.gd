class_name Companion
extends Node3D

# The animal a Hunter keeps, out in the world and indoors alike (GAME.md, Archetypes; KITS.md,
# Companion): it walks beside whoever keeps it, a step to one side, at their pace, on whatever
# floor or ground is under it, swimming where the water is deeper than it can stand in, turning
# the way it goes. It walks through no wall: wherever one stands between it and its place (a
# doorway's sides, the lift's shaft), it follows its keeper's own steps instead (`_trail`). It is
# nobody's to talk with and takes no part in the trail; a Creature wearing its Beast is its body.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ASIDE: float = 1.25
const BACK: float = 0.5
const GRIP: float = 5.0
const PACE_MOST: float = 16.0
const REST: float = 0.3
const SET_OFF: float = 0.8
const FACE_FROM: float = 0.5
const TURN_RATE: float = 8.0
const LOST: float = 28.0
const GROUND_LIFT: float = 1.5
const HEIGHT_GAP: float = 3.0
const GROUND_DROP: float = 3.0
const TRAIL_STEP: float = 0.5
const TRAIL_MOST: int = 48
const TRAIL_LOOKS: int = 16
const SIGHT_HIGH: float = 0.6
const BODY_HALF: float = 0.4
const STUCK_TIME: float = 2.0

# -------------------------------------------------------------------------------------------------

var master: Walker = null
var flank: float = 1.0
var creature: Creature = null

var _heading: float = 0.0
var _walking: bool = false
var _trail: PackedVector3Array = PackedVector3Array()
var _stuck: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Stands the companion at its place beside its keeper at once, on the floor there.
func rejoin() -> void:
	global_position = _grounded(_place())
	reset_physics_interpolation()
	_trail.clear()
	_stuck = 0.0
	pass

# Gives the companion whom it keeps beside, on which side, and the Beast it is.
func setup(keeper: Walker, kind: Beast, side: float) -> void:
	master = keeper
	flank = side
	creature = Creature.new()
	creature.name = "Body"
	add_child(creature)
	creature.wear(kind)
	_heading = keeper.rotation.y
	rotation.y = _heading
	global_position = _grounded(_place())
	reset_physics_interpolation()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeps beside its keeper: toward its place at a pace that closes the gap, at once when it has
# been left hopelessly far behind or far above or below (its keeper carried up by the lift),
# turning the way it goes and, at rest, the way its keeper faces, kept to the ground under it even
# then, so it rides whatever its keeper rides (the Tower's lift). It sets off only once its place
# is `SET_OFF` away and stops once within `REST`, so it never flicks between walking and resting
# (and between their two ways) when its place hovers at the edge, and turns toward its place only
# while it is `FACE_FROM` or further, so its place passing close by never swings it round.
func _physics_process(delta: float) -> void:
	if master == null or not is_instance_valid(master):
		return
	_lay_trail()
	var place: Vector3 = _place()
	var away: Vector3 = Walker.flat(place - global_position)
	var facing: float = master.rotation.y
	if away.length() > SET_OFF:
		_walking = true
	elif away.length() < REST:
		_walking = false
	if away.length() > LOST or absf(master.global_position.y - global_position.y) > HEIGHT_GAP \
			or _stuck > STUCK_TIME:
		rejoin()
	elif _walking:
		var toward: Vector3 = Walker.flat(_goal_toward(place, delta) - global_position)
		var step: float = minf(minf(away.length() * GRIP, PACE_MOST) * delta, toward.length())
		if step > 0.0:
			global_position = _grounded(global_position + toward.normalized() * step)
		facing = atan2(-toward.x, -toward.z) if toward.length() > FACE_FROM else _heading
	else:
		global_position = _grounded(global_position)
	_heading = lerp_angle(_heading, facing, minf(TURN_RATE * delta, 1.0))
	rotation.y = _heading
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The floor under a point near its keeper's height (a floor of the Tower, a step, the lift), cast
# from a little over their head; with nothing there (a gap round the lift, a drop) it keeps to
# their height rather than falling through to whatever lies far below.
func _floor_under(point: Vector3) -> Vector3:
	var top: Vector3 = Vector3(point.x, master.global_position.y + GROUND_LIFT, point.z)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top,
			top + Vector3.DOWN * (GROUND_LIFT + GROUND_DROP))
	query.collision_mask = Walker.FLOOR_MASK
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return Vector3(point.x, master.global_position.y, point.z)
	return hit.get("position") as Vector3

# Where the companion keeps: its place beside its keeper, or, where a wall stands between them and
# that place (the keeper at a doorway's side, or the lift's wall), just behind them, or on their
# heels.
func _place() -> Vector3:
	var slot: Vector3 = _slot()
	if _clear(master.global_position, slot):
		return slot
	var behind: Vector3 = master.global_position + Vector3(sin(master.rotation.y), 0.0,
			cos(master.rotation.y)) * BACK * 2.0
	return behind if _clear(master.global_position, behind) else master.global_position

# Where to head for a place: straight there with no wall between; otherwise the newest step of its
# keeper's it can see, walking their way round; and nowhere, counting how long it has been stuck,
# with none in sight.
func _goal_toward(place: Vector3, delta: float) -> Vector3:
	if _clear(global_position, place):
		_stuck = 0.0
		return place
	for index: int in range(_trail.size() - 1, maxi(_trail.size() - 1 - TRAIL_LOOKS, -1), -1):
		var step: Vector3 = _trail[index]
		if Walker.flat(step - global_position).length() > REST and _clear(global_position, step):
			_stuck = 0.0
			return step
	_stuck += delta
	return global_position

# Remembers where its keeper has walked, a step every `TRAIL_STEP`, the newest `TRAIL_MOST`.
func _lay_trail() -> void:
	var at: Vector3 = master.global_position
	if _trail.is_empty() or _trail[_trail.size() - 1].distance_to(at) > TRAIL_STEP:
		_trail.append(at)
		if _trail.size() > TRAIL_MOST:
			_trail.remove_at(0)
	pass

# Whether nothing solid stands between two spots a little over the ground, across a strip as wide
# as the animal (`BODY_HALF` either side of the line), so it never cuts a doorway's corner.
func _clear(from: Vector3, to: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var along: Vector3 = Walker.flat(to - from)
	var aside: Vector3 = along.cross(Vector3.UP).normalized() * BODY_HALF \
			if along.length() > 0.01 else Vector3.ZERO
	for side: float in [0.0, 1.0, -1.0]:
		var lift: Vector3 = Vector3.UP * SIGHT_HIGH + aside * side
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from + lift,
				to + lift)
		query.collision_mask = PhysicsLayers.WORLD
		if not space.intersect_ray(query).is_empty():
			return false
	return true

# Where the companion keeps beside its keeper: on its own flank, a little behind.
func _slot() -> Vector3:
	var back: Vector3 = Vector3(sin(master.rotation.y), 0.0, cos(master.rotation.y))
	var aside: Vector3 = back.cross(Vector3.UP).normalized()
	return master.global_position + aside * ASIDE * flank + back * BACK

# A point set on the floor or the ground under it, or, where the water there is deeper than the
# animal can stand in, as deep under the surface as it swims; and the animal told which, so it
# paddles.
func _grounded(point: Vector3) -> Vector3:
	var found: Vector3 = _floor_under(point)
	var water: Vector2 = WaterBody.deepest_at(get_tree(), point.x, point.z)
	creature.afloat = water.y > creature.swim_depth()
	if creature.afloat:
		found.y = water.x - creature.swim_depth()
	return found
