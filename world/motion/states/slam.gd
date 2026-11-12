class_name MotionSlam
extends MotionState

# A dive at the ground (a skill of Calamity's): crouch pressed in the air, for a charge, sends
# the walker straight down fast, and where it lands a blow bursts round it (`blow`: its
# damage, and a box as wide and deep as the burst reaches, about the walker), sending whatever
# it strikes reeling. It stands a moment where it landed. Every number is a placeholder for
# Roberto to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var dive: float = 32.0
@export var blow: AttackMove = null
@export var stand: float = 0.25

# -------------------------------------------------------------------------------------------------

var _landed: float = -1.0

# =================================================================================================
# METHODS
# =================================================================================================

# A dive is a burst.
func bursts() -> bool:
	return true

# A dive is shown in the air until it lands.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR if _landed < 0.0 else Avatar.Motion.GROUND

# A dive is in the air until it lands.
func aerial() -> bool:
	return _landed < 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Turns its whole speed downward.
func enter() -> void:
	_landed = -1.0
	walker.take_off()
	walker.velocity = Vector3(0.0, -dive, 0.0)
	pass

# Closes the blow whatever ends the dive.
func exit() -> void:
	walker.hit_box.close(self)
	pass

# Dives until it lands, bursts where it does, and stands there a moment.
func physics(delta: float) -> State:
	if _landed >= 0.0:
		_landed += delta
		walker.velocity = Vector3(0.0, walker.drop_on_ground(delta), 0.0)
		return standing() if _landed >= stand else null
	if walker.airborne:
		walker.velocity = Vector3(0.0, -dive, 0.0)
		return null
	_landed = 0.0
	walker.play_move_sound(&"land")
	if blow != null:
		walker.hit_box.open(blow.damage, blow.box, walker, true, true, self)
	return null
