class_name MotionJump
extends MotionState

# A spring into the air. Three nodes are this one script: `Jump` off the ground, free;
# `AirJump`, the second one a walker has in the air (`aloft`), for a charge; and `DashJump`,
# taken late in a dash, which keeps the dash's speed and costs a charge more.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var rise: float = 9.0
@export var cut: float = 0.5
@export var mount_scale: float = 1.25
@export var aloft: bool = false

# -------------------------------------------------------------------------------------------------

var _cut_short: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Rising, a walker answers what one in the air does, and then what jump held on leads to.
func react() -> State:
	var asked: State = air_table()
	return asked if asked != null else hover_table()

# A jump is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# A jump is a burst.
func bursts() -> bool:
	return true

# A jump is in the air.
func aerial() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Springs up, higher on a mount, letting go of the floor it was held to; one in the air is the
# one the walker has before it lands, starts its rise afresh however fast the walker was
# falling, and leaves a ring where the air was pushed off.
func enter() -> void:
	_cut_short = false
	walker.take_off()
	walker.velocity.y = rise * (mount_scale if walker.riding() else 1.0)
	if aloft:
		walker.air_jumped = true
		walker.show_ring()
	if clip.is_empty():
		walker.show_leap()
	else:
		walker.show_clip(clip)
	walker.play_move_sound(&"jump")
	pass

# Rises, steering a little, until the rise is spent and it falls; letting go of the jump early
# cuts the rise short, once.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	if not input.held_jump and not _cut_short and walker.velocity.y > 0.0:
		walker.velocity.y *= cut
		_cut_short = true
	step_in_air(delta)
	return fall if walker.velocity.y <= 0.0 else null
