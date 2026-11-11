class_name MotionSlide
extends MotionState

# =================================================================================================
# ELEMENTS
# =================================================================================================

var way: Vector3 = Vector3.FORWARD
var speed: float = 0.0
var age: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Says along which way and how fast the slide about to begin sets off.
func begin(along: Vector3, at_speed: float) -> void:
	way = along
	speed = at_speed
	pass

# Sliding, a walker can still jump out of it.
func react() -> State:
	if walker.is_on_floor() and input.buffer.consume(MotionInput.JUMP):
		return jump
	return null

# A slide is shown as one.
func shown() -> Avatar.Motion:
	return Avatar.Motion.SLIDE

# =================================================================================================
# HOOKS
# =================================================================================================

# Drops into the slide along its way, the sand hissing under it.
func enter() -> void:
	age = 0.0
	walker.sliding = true
	walker.face(way)
	walker.start_hiss()
	pass

# Gets up again.
func exit() -> void:
	walker.sliding = false
	pass

# Runs on down its way: turning only slowly toward where it is steered, pulled faster by ground
# falling away ahead and worn down by the ground's grip, up to the fastest a slide goes. It ends
# on stairs, off the ground, and of itself once it slows to a walk.
func physics(delta: float) -> State:
	var asked: State = react()
	if asked != null:
		return asked
	if is_falling():
		return fall
	if walker.on_stairs():
		return standing()
	age += delta
	if input.want.length() > 0.01:
		way = way.slerp(input.want.normalized(), minf(Walker.SLIDE_STEER * delta, 1.0))
	var descent: float = -walker.grade_along(way)
	speed = clampf(speed + (descent * Walker.SLIDE_PULL - Walker.SLIDE_FRICTION) * delta, 0.0,
			Walker.SLIDE_MOST)
	walker.velocity = Vector3(way.x * speed, walker.drop_on_ground(delta), way.z * speed)
	return standing() if speed < Walker.SLIDE_LEAST else null
