class_name MotionDash
extends MotionState

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var aloft: bool = false

# -------------------------------------------------------------------------------------------------

var _left: float = 0.0
var _way: Vector3 = Vector3.FORWARD

# =================================================================================================
# METHODS
# =================================================================================================

# A dash is shown as its burst.
func shown() -> Avatar.Motion:
	return Avatar.Motion.DASH

# =================================================================================================
# HOOKS
# =================================================================================================

# Bursts off along the way asked, or the way faced; one begun in the air hangs there, and is the
# one dash the walker has before it lands.
func enter() -> void:
	_way = _asked_way()
	_left = Walker.DASH_TIME
	walker.dash_rest = Walker.DASH_REST
	if aloft:
		walker.air_dashed = true
		walker.velocity.y = 0.0
	walker.face(_way)
	walker.play_move_sound(&"dash")
	pass

# Carries the walker along its way at the dash's speed for as long as the burst lasts, then
# hands it back to its feet or to its fall.
func physics(delta: float) -> State:
	_left -= delta
	var drop: float = 0.0 if aloft else walker.drop_on_ground(delta)
	walker.velocity = Vector3(_way.x * Walker.DASH_SPEED, drop, _way.z * Walker.DASH_SPEED)
	if _left > 0.0:
		return null
	return fall if aloft or not walker.is_on_floor() else standing()
