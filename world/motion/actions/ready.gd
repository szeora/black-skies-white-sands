class_name ActionReady
extends ActionState

# =================================================================================================
# HOOKS
# =================================================================================================

# Does nothing but wait: an attack pressed begins a swing, if the way the walker moves has
# one; a spell pressed begins its cast, if the walker has it ready.
func physics(_delta: float) -> State:
	if cast != null:
		for press: StringName in MotionInput.SPELLS:
			if input.buffer.has(press) and cast.take_up(press):
				input.buffer.consume(press)
				return cast
	if attack != null and input.buffer.has(MotionInput.ATTACK) and attack.take_up(true):
		input.buffer.consume(MotionInput.ATTACK)
		return attack
	return null
