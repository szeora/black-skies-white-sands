class_name MotionSwim
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# A swimmer is shown swimming.
func shown() -> Avatar.Motion:
	return Avatar.Motion.SWIM

# =================================================================================================
# HOOKS
# =================================================================================================

# Lies along the water, held to no floor.
func enter() -> void:
	walker.swimming = true
	walker.airborne = false
	walker.restore_air_moves()
	walker.floor_snap_length = 0.0
	walker.show_swimming(true)
	pass

# Stands up again, held to the ground.
func exit() -> void:
	walker.swimming = false
	walker.floor_snap_length = Walker.SNAP
	walker.show_swimming(false)
	pass

# Floats at the surface at a swimmer's pace (a beast's shape swims as fast as it walks), until
# the bottom rises under it again.
func physics(delta: float) -> State:
	if walker.water.y <= Walker.SWIM_UNTIL:
		return standing()
	var pace: Vector3 = input.want * (1.0 if walker.shaped() else Walker.SWIM_PACE)
	var glide: Vector3 = Walker.flat(walker.velocity).lerp(pace, minf(input.grip * delta, 1.0))
	var rise: float = clampf((walker.water.x - Walker.FLOAT_DEPTH - walker.global_position.y)
			* Walker.FLOAT_GRIP, -Walker.FLOAT_RATE, Walker.FLOAT_RATE)
	walker.velocity = Vector3(glide.x, rise, glide.z)
	walker.float_body()
	return null
