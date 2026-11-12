class_name MotionFall
extends MotionState

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var coyote: float = 0.125

# -------------------------------------------------------------------------------------------------

var _grace: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Falling, a walker answers what one in the air does; and one that only just walked off an edge
# may still jump as if from the ground.
func react() -> State:
	if _grace > 0.0 and jump != null and input.buffer.consume(MotionInput.JUMP):
		return jump
	var asked: State = air_table()
	return asked if asked != null else hover_table()

# A fall is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# A fall is in the air.
func aerial() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# The walker is in the air: with a moment's grace to jump when it walked off an edge, none when
# it comes down from a jump, a kick or a dash in the air.
func enter() -> void:
	var before: MotionState = machine.previous_state as MotionState
	_grace = coyote if before != null and not before.aerial() else 0.0
	walker.take_off()
	pass

# Falls, steering a little, until the walker has touched down.
func physics(delta: float) -> State:
	if not walker.airborne:
		return standing()
	var asked: State = answer()
	if asked != null:
		return asked
	_grace -= delta
	step_in_air(delta)
	return null
