class_name MotionWallKick
extends MotionState

# A kick off a wall, free: a jump pressed in the air with a wall within `reach` pushes the walker
# off it and up. Each one before it lands again rises less (`fade`), so a wall is a way onward
# and up, never a ladder.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var reach: float = 0.75
@export var push: float = 8.0
@export var rise: float = 8.0
@export var fade: float = 0.75

# -------------------------------------------------------------------------------------------------

var _off: Vector3 = Vector3.BACK

# =================================================================================================
# METHODS
# =================================================================================================

# Says which way the wall about to be kicked faces, which is the way the walker is pushed.
func begin(wall_normal: Vector3) -> void:
	_off = Walker.flat(wall_normal).normalized()
	pass

# Kicked off, a walker answers what one in the air does.
func react() -> State:
	return air_table()

# A kick is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# A kick is a burst.
func bursts() -> bool:
	return true

# A kick is in the air.
func aerial() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Pushes off the wall and up, less high for every kick since it last stood, turned the way it
# goes.
func enter() -> void:
	var up: float = rise * pow(fade, float(walker.wall_kicks))
	walker.wall_kicks += 1
	walker.take_off()
	walker.velocity = _off * push + Vector3.UP * up
	walker.face(_off)
	walker.show_clip(clip)
	walker.play_move_sound(&"jump")
	pass

# Rises, steering a little, until the rise is spent and it falls.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	step_in_air(delta)
	return fall if walker.velocity.y <= 0.0 else null
