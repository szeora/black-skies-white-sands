class_name MotionCrouch
extends MotionState

# Low on its feet for as long as crouch is held, standing or creeping at a share of its pace
# (`share`). Crouch is one key with the slide: where the ground falls away under a walker on the
# move it slides, and anywhere else it crouches. A walker already crouching does not drop into
# a slide by walking onto a descent; that takes a fresh press.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var share: float = 0.5

# =================================================================================================
# METHODS
# =================================================================================================

# Crouching, a walker can still jump, and dash for its charge.
func react() -> State:
	if not walker.is_on_floor():
		return null
	if jump != null and input.buffer.consume(MotionInput.JUMP):
		return jump
	var burst: MotionDash = dash_now()
	if input.buffer.has(MotionInput.DASH) and _pays_for(burst):
		input.buffer.consume(MotionInput.DASH)
		return burst
	return null

# A crouch is shown as one.
func shown() -> Avatar.Motion:
	return Avatar.Motion.CROUCH

# =================================================================================================
# HOOKS
# =================================================================================================

# Creeps where it is asked, low, until crouch is let go, it is pressed into a move or it loses
# the ground.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	if is_falling():
		return fall
	if not input.held_crouch:
		return standing()
	var held: Vector3 = input.want
	input.want = held * share
	step_on_ground(delta)
	input.want = held
	return null
