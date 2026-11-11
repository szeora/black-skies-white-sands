class_name MotionFall
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# Falling, a walker answers what one in the air does.
func react() -> State:
	return air_table()

# A fall is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# =================================================================================================
# HOOKS
# =================================================================================================

# The walker is in the air, whether it jumped there or walked off an edge.
func enter() -> void:
	walker.airborne = true
	pass

# Falls, steering a little, until the floor is under it again.
func physics(delta: float) -> State:
	if walker.is_on_floor() and walker.velocity.y <= 0.0:
		return land()
	var asked: State = react()
	if asked != null:
		return asked
	step_in_air(delta)
	return null
