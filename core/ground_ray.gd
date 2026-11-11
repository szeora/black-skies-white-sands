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
	var found: PhysicsIntersectRayResult3D = GroundRay._hit(world, point)
	return found.get_position() if found != null else point

# The ground's facing under a point, straight up when nothing is under it.
static func normal_below(world: World3D, point: Vector3) -> Vector3:
	var found: PhysicsIntersectRayResult3D = GroundRay._hit(world, point)
	return found.get_normal() if found != null else Vector3.UP

# =================================================================================================
# OPERATIONS
# =================================================================================================

# What a ray from high above a point to far below it first meets on the Ground layer, or null.
static func _hit(world: World3D, point: Vector3) -> PhysicsIntersectRayResult3D:
	return SpaceQuery.ray(world, point + Vector3.UP * REACH, point + Vector3.DOWN * REACH,
			PhysicsLayers.GROUND)
