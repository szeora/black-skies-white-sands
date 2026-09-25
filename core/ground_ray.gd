class_name GroundRay
extends RefCounted

# Finds the ground under a point, for anything that has to stand on it without knowing what it
# is: the world's terrain, the flat sand a battle stands on when it runs alone, or nothing.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const REACH: float = 64.0

# =================================================================================================
# METHODS
# =================================================================================================

# Where a ray straight down through a point meets the ground, or the point itself when nothing
# is under it.
static func point_below(world: World3D, point: Vector3) -> Vector3:
	return GroundRay._hit(world, point).get("position", point) as Vector3

# The ground's facing under a point, straight up when nothing is under it.
static func normal_below(world: World3D, point: Vector3) -> Vector3:
	return GroundRay._hit(world, point).get("normal", Vector3.UP) as Vector3

# =================================================================================================
# OPERATIONS
# =================================================================================================

# What a ray from high above a point to far below it first meets on the Ground layer.
static func _hit(world: World3D, point: Vector3) -> Dictionary:
	if world == null:
		return {}
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			point + Vector3.UP * REACH, point + Vector3.DOWN * REACH)
	query.collision_mask = PhysicsLayers.GROUND
	return world.direct_space_state.intersect_ray(query)
