class_name MotionRun
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# Running answers every press a walker on its feet does.
func react() -> State:
	return ground_table()

# A runner is shown sprinting once it is under way.
func shown() -> Avatar.Motion:
	if Walker.flat(walker.velocity).length() > Walker.STIR:
		return Avatar.Motion.SPRINT
	return Avatar.Motion.GROUND

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs where it is asked for as long as it is asked to run, until it is pressed into a move or
# loses the ground.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	if is_falling():
		return fall
	step_on_ground(delta)
	return standing()
