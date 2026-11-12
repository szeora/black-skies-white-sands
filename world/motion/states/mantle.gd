class_name MotionMantle
extends MotionState

# A pull up over a ledge, free: a walker in the air with jump held and a ledge just ahead of it,
# its top no higher than it can reach, climbs onto it. After Deadlock's mantle, and as there,
# crouch held through the climb comes out of it in a slide along the top.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var time: float = 0.3
@export var exit_speed: float = 4.0
@export var glide: float = 10.0
@export var slide_after: float = 0.4

# -------------------------------------------------------------------------------------------------

var _from: Vector3 = Vector3.ZERO
var _to: Vector3 = Vector3.ZERO
var _clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Says where the top of the ledge about to be climbed is.
func begin(top: Vector3) -> void:
	_to = top
	pass

# A climb is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# A climb is in the air.
func aerial() -> bool:
	return true

# A climb is a burst.
func bursts() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes hold of the ledge, turned to it.
func enter() -> void:
	_from = walker.global_position
	_clock = 0.0
	walker.take_off()
	walker.velocity = Vector3.ZERO
	walker.face(_to - _from)
	walker.show_clip(clip)
	pass

# Whatever ends the climb, a slide may be begun for a moment after it.
func exit() -> void:
	walker.slide_window = slide_after
	pass

# Carries the walker up the ledge's face and then in over its top, and sets it down there
# walking on, or sliding on with crouch held.
func physics(delta: float) -> State:
	_clock += delta
	var share: float = clampf(_clock / time, 0.0, 1.0)
	var over: float = smoothstep(0.4, 1.0, share)
	var up: float = minf(share * 2.0, 1.0)
	walker.global_position = Vector3(lerpf(_from.x, _to.x, over),
			lerpf(_from.y, _to.y + 0.05, 1.0 - (1.0 - up) * (1.0 - up)),
			lerpf(_from.z, _to.z, over))
	walker.velocity = Vector3.ZERO
	if share < 1.0:
		return null
	walker.velocity = walker.heading * exit_speed
	var onward: MotionSlide = slide_now()
	if onward != null and input.held_crouch:
		onward.begin(walker.heading, glide)
		return onward
	return fall
