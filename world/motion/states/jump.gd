class_name MotionJump
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# Rising, a walker answers what one in the air does.
func react() -> State:
	return air_table()

# A jump is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# =================================================================================================
# HOOKS
# =================================================================================================

# Springs off the ground, higher on a mount, letting go of the floor it was held to.
func enter() -> void:
	walker.airborne = true
	walker.floor_snap_length = 0.0
	walker.velocity.y = Walker.JUMP_SPEED * (Walker.MOUNT_JUMP if walker.riding() else 1.0)
	walker.show_leap()
	walker.play_move_sound(&"jump")
	pass

# Rises, steering a little, until the rise is spent and it falls.
func physics(delta: float) -> State:
	var asked: State = react()
	if asked != null:
		return asked
	step_in_air(delta)
	return fall if walker.velocity.y <= 0.0 else null
