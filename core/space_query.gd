class_name SpaceQuery
extends RefCounted

# Asks the physics what lies along a ray, at a point, under a shape or along its sweep, for
# everything in the game that looks before it moves: the ground under a foot, a wall ahead, the
# camera's arm, a court's clear ground. It goes through Godot 4.8's queries that write into a
# result kept for reuse (`intersect_ray_into()` and its kin) rather than build a Dictionary and an
# Array every call, so the answers are typed and a query a frame allocates nothing.
#
# One query and one result of each kind serve the whole game. That holds because every query runs
# on the main thread and none runs inside another: a result is read at once, before the next query
# writes over it, and never kept.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EVERYTHING: int = 0xFFFFFFFF
const SHAPE_HITS_MOST: int = 32

# -------------------------------------------------------------------------------------------------

static var _ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()
static var _ray_found: PhysicsIntersectRayResult3D = PhysicsIntersectRayResult3D.new()
static var _point: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
static var _point_found: PhysicsIntersectPointResult3D = SpaceQuery._one_point()
static var _shape: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
static var _shape_found: PhysicsIntersectShapeResult3D = SpaceQuery._shape_hits()
static var _sweep_found: PhysicsCastMotionResult3D = PhysicsCastMotionResult3D.new()
static var _skipped: Array[RID] = []
static var _skipping: Array[RID] = []

# =================================================================================================
# METHODS
# =================================================================================================

# What a ray between two points first meets on the layers of a mask, past up to two bodies left
# out, or null where it meets nothing. Read it at once: the next query writes over it.
static func ray(world: World3D, from: Vector3, to: Vector3, mask: int = EVERYTHING,
		skipping: RID = RID(), skipping_too: RID = RID()) -> PhysicsIntersectRayResult3D:
	if world == null:
		return null
	_ray.from = from
	_ray.to = to
	_ray.collision_mask = mask
	_ray.exclude = SpaceQuery._left_out(skipping, skipping_too)
	if not world.direct_space_state.intersect_ray_into(_ray, _ray_found):
		return null
	return _ray_found

# Whether anything on the layers of a mask stands between two points, past up to two bodies.
static func blocked(world: World3D, from: Vector3, to: Vector3, mask: int = EVERYTHING,
		skipping: RID = RID(), skipping_too: RID = RID()) -> bool:
	return SpaceQuery.ray(world, from, to, mask, skipping, skipping_too) != null

# Whether a point lies inside something solid on the layers of a mask.
static func inside(world: World3D, point: Vector3, mask: int = EVERYTHING) -> bool:
	if world == null:
		return false
	_point.position = point
	_point.collision_mask = mask
	return world.direct_space_state.intersect_point_into(_point, _point_found)

# Whether a shape set down at a place overlaps anything on the layers of a mask, past one body.
static func overlaps(world: World3D, shape: Shape3D, place: Transform3D,
		mask: int = EVERYTHING, skipping: RID = RID()) -> bool:
	if world == null:
		return false
	SpaceQuery._set_shape(shape, place, Vector3.ZERO, mask, skipping)
	return world.direct_space_state.intersect_shape_into(_shape, _shape_found)

# The bodies a shape set down at a place overlaps on the layers of a mask, each once, at most
# `SHAPE_HITS_MOST` of them.
static func overlapped(world: World3D, shape: Shape3D, place: Transform3D,
		mask: int = EVERYTHING) -> Array[Node3D]:
	var found: Array[Node3D] = []
	if world == null:
		return found
	SpaceQuery._set_shape(shape, place, Vector3.ZERO, mask, RID())
	if not world.direct_space_state.intersect_shape_into(_shape, _shape_found):
		return found
	for index: int in range(_shape_found.get_intersection_count()):
		var thing: Node3D = _shape_found.get_collider(index) as Node3D
		if thing != null and not found.has(thing):
			found.append(thing)
	return found

# The areas a shape set down at a place overlaps on the layers of a mask, each once, at most
# `SHAPE_HITS_MOST` of them: what a hit box asks, since what it strikes are areas and no bodies.
static func areas_under(world: World3D, shape: Shape3D, place: Transform3D,
		mask: int = EVERYTHING) -> Array[Area3D]:
	var found: Array[Area3D] = []
	if world == null:
		return found
	SpaceQuery._set_shape(shape, place, Vector3.ZERO, mask, RID())
	_shape.collide_with_areas = true
	_shape.collide_with_bodies = false
	var any: bool = world.direct_space_state.intersect_shape_into(_shape, _shape_found)
	_shape.collide_with_areas = false
	_shape.collide_with_bodies = true
	if not any:
		return found
	for index: int in range(_shape_found.get_intersection_count()):
		var thing: Area3D = _shape_found.get_collider(index) as Area3D
		if thing != null and not found.has(thing):
			found.append(thing)
	return found

# How much of a sweep a shape makes from a place, from 0 to 1, before it would touch anything on
# the layers of a mask; all of it where nothing is in the way. What the shape touches where it
# starts does not stop it, as with the engine's own sweep.
static func sweep(world: World3D, shape: Shape3D, place: Transform3D, motion: Vector3,
		mask: int = EVERYTHING) -> float:
	if world == null:
		return 1.0
	SpaceQuery._set_shape(shape, place, motion, mask, RID())
	if not world.direct_space_state.cast_motion_into(_shape, _sweep_found):
		return 1.0
	return _sweep_found.get_safe_fraction()

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Sets the one shape query to a shape at a place, swept or not, on a mask, past one body.
static func _set_shape(shape: Shape3D, place: Transform3D, motion: Vector3, mask: int,
		skipping: RID) -> void:
	_shape.shape = shape
	_shape.transform = place
	_shape.motion = motion
	_shape.collision_mask = mask
	_shape.exclude = SpaceQuery._left_out(skipping, RID())
	pass

# The bodies a query leaves out, as the list it was handed last time when they are the same, so
# a walker asking about itself every step builds the list once.
static func _left_out(first: RID, second: RID) -> Array[RID]:
	_skipping.clear()
	if first.is_valid():
		_skipping.append(first)
	if second.is_valid():
		_skipping.append(second)
	if _skipping != _skipped:
		_skipped = _skipping.duplicate()
	return _skipped

# A point result that stops at the first body, since a point query here only asks whether there
# is one.
static func _one_point() -> PhysicsIntersectPointResult3D:
	var made: PhysicsIntersectPointResult3D = PhysicsIntersectPointResult3D.new()
	made.max_intersections = 1
	return made

# A shape result that holds as many bodies as a court's ground is asked about.
static func _shape_hits() -> PhysicsIntersectShapeResult3D:
	var made: PhysicsIntersectShapeResult3D = PhysicsIntersectShapeResult3D.new()
	made.max_intersections = SHAPE_HITS_MOST
	return made
