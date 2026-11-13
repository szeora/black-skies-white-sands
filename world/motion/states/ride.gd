class_name MotionRide
extends MotionState

# =================================================================================================
# METHODS
# =================================================================================================

# A rider's mount jumps, free, and dashes the way it faces for a charge; it does nothing else a
# walker on foot does: it neither slides nor crouches.
func react() -> State:
	if not walker.is_on_floor():
		return null
	if input.buffer.consume(MotionInput.JUMP):
		return jump
	if input.buffer.has(MotionInput.DASH) and _pays_for(dash_now()):
		input.buffer.consume(MotionInput.DASH)
		return dash_now()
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
