class_name MotionRide
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# A rider's mount jumps, and does nothing else a walker on foot does.
func react() -> State:
	if walker.is_on_floor() and input.buffer.consume(MotionInput.JUMP):
		return jump
	return null

# A rider at a run is shown sprinting; the body keeps its seat either way.
func shown() -> Avatar.Motion:
	if walker.running and Walker.flat(walker.velocity).length() > Walker.STIR:
		return Avatar.Motion.SPRINT
	return Avatar.Motion.GROUND

# =================================================================================================
# HOOKS
# =================================================================================================

# Goes as a horse is reined: its way comes round in an arc and its pace is gathered and given
# up over a moment, until the rider gets down, the mount jumps or the ground is lost.
func physics(delta: float) -> State:
	if not walker.riding():
		return standing()
	var asked: State = answer()
	if asked != null:
		return asked
	if is_falling():
		return fall
	var glide: Vector3 = walker.reined(walker.paced(input.want), delta)
	walker.velocity = Vector3(glide.x, walker.drop_on_ground(delta), glide.z)
	return null
