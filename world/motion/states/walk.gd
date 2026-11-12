class_name MotionWalk
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# Walking answers every press a walker on its feet does.
func react() -> State:
	return ground_table()

# A walker locked on a foe keeps facing it.
func squares_up() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Walks where it is asked at the pace asked, until it stops, runs, is pressed into a move or
# loses the ground.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	if is_falling():
		return fall
	step_on_ground(delta)
	return standing()
