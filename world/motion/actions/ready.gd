class_name ActionReady
extends ActionState

# =================================================================================================
# HOOKS
# =================================================================================================

# Does nothing but wait: an attack pressed begins a swing, if the way the walker moves has one.
func physics(_delta: float) -> State:
	if attack != null and input.buffer.has(MotionInput.ATTACK) and attack.take_up(true):
		input.buffer.consume(MotionInput.ATTACK)
		return attack
	return null
