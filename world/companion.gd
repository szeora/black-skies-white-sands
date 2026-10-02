class_name Companion
extends Node3D

# The animal a Hunter keeps, out in the world (GAME.md, Archetypes; KITS.md, Companion): it walks
# beside whoever keeps it, a step to one side, at their pace, on the ground under it, swimming
# where the water is deeper than it can stand in, turning the way it goes. It is nobody's to
# talk with and takes no part in the trail; a Creature wearing its Beast is its body.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ASIDE: float = 1.25
const BACK: float = 0.5
const GRIP: float = 5.0
const PACE_MOST: float = 16.0
const REST: float = 0.3
const TURN_RATE: float = 8.0
const LOST: float = 28.0

# -------------------------------------------------------------------------------------------------

var master: Walker = null
var flank: float = 1.0
var creature: Creature = null

var _heading: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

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
# been left hopelessly far behind, turning the way it goes and, at rest, the way its keeper
# faces.
func _physics_process(delta: float) -> void:
	if master == null or not is_instance_valid(master):
		return
	var slot: Vector3 = _slot()
	var away: Vector3 = Walker.flat(slot - global_position)
	var facing: float = master.rotation.y
	if away.length() > LOST:
		global_position = _grounded(slot)
		reset_physics_interpolation()
	elif away.length() > REST:
		var step: float = minf(minf(away.length() * GRIP, PACE_MOST) * delta, away.length())
		global_position = _grounded(global_position + away.normalized() * step)
		facing = atan2(-away.x, -away.z)
	_heading = lerp_angle(_heading, facing, minf(TURN_RATE * delta, 1.0))
	rotation.y = _heading
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Where the companion keeps: beside its keeper on its own flank, a little behind.
func _slot() -> Vector3:
	var back: Vector3 = Vector3(sin(master.rotation.y), 0.0, cos(master.rotation.y))
	var aside: Vector3 = back.cross(Vector3.UP).normalized()
	return master.global_position + aside * ASIDE * flank + back * BACK

# A point set on the ground under it, or, where the water there is deeper than the animal can
# stand in, as deep under the surface as it swims; and the animal told which, so it paddles.
func _grounded(point: Vector3) -> Vector3:
	var found: Vector3 = GroundRay.point_below(get_world_3d(), point)
	var water: Vector2 = WaterBody.deepest_at(get_tree(), point.x, point.z)
	creature.afloat = water.y > creature.swim_depth()
	if creature.afloat:
		found.y = water.x - creature.swim_depth()
	return found
