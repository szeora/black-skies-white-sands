class_name Companion
extends Node3D

# The animal a Hunter keeps, out in the world and indoors alike (GAME.md, Archetypes; KITS.md,
# Companion): it walks beside whoever keeps it, a step to one side, at their pace, on whatever
# floor or ground is under it, swimming where the water is deeper than it can stand in, turning
# the way it goes. It is nobody's to talk with and takes no part in the trail; a Creature wearing
# its Beast is its body.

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

# -------------------------------------------------------------------------------------------------

var master: Walker = null
var flank: float = 1.0
var creature: Creature = null

var _heading: float = 0.0
var _walking: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Stands the companion at its place beside its keeper at once, on the floor there.
func rejoin() -> void:
	global_position = _grounded(_slot())
	reset_physics_interpolation()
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
	global_position = _grounded(_slot())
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
	var slot: Vector3 = _slot()
	var away: Vector3 = Walker.flat(slot - global_position)
	var facing: float = master.rotation.y
	if away.length() > SET_OFF:
		_walking = true
	elif away.length() < REST:
		_walking = false
	if away.length() > LOST or absf(master.global_position.y - global_position.y) > HEIGHT_GAP:
		rejoin()
	elif _walking:
		var step: float = minf(minf(away.length() * GRIP, PACE_MOST) * delta, away.length())
		global_position = _grounded(global_position + away.normalized() * step)
		facing = atan2(-away.x, -away.z) if away.length() > FACE_FROM else _heading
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

# Where the companion keeps: beside its keeper on its own flank, a little behind.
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
