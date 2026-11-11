class_name MotionIdle
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# Standing answers every press a walker on its feet does.
func react() -> State:
	return ground_table()

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands, easing to a stop, until it is asked somewhere, pressed into a move, or loses the ground.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	if is_falling():
		return fall
	step_on_ground(delta)
	return standing()
