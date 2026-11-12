class_name MotionFly
extends MotionState

# Flight (Roberto, November 2026: a skill of Revocation's, the walker revoking gravity): jump
# held on in the air (`hold` seconds of it) lifts the walker and carries it where it is
# steered, for as long as jump is held and its Energy lasts, which it spends all the while
# (`drain`, in charges a second). Let go, or spent, it falls, or falls slowly if it knows how
# (MotionGlide). Every number is a placeholder for Roberto to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var hold: float = 0.5
@export var least: float = 0.25
@export var drain: float = 0.75
@export var lift: float = 3.0
@export var easing: float = 4.0
@export var pace: float = 1.25

# =================================================================================================
# METHODS
# =================================================================================================

# Flight is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# Flight is in the air.
func aerial() -> bool:
	return true

# Flight keeps over water.
func over_water() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Leaves the ground it may still have been held to.
func enter() -> void:
	walker.take_off()
	pass

# Rises toward its lift and goes where it is steered, a little faster than a walk, paying for
# every moment of it; until jump is let go, the Energy runs out, or it comes down on the
# ground.
func physics(delta: float) -> State:
	if not walker.airborne:
		return standing()
	if not input.held_jump or not walker.stamina.spend(drain * delta):
		return slow_fall if _open(slow_fall) and input.held_jump else fall
	var goal: Vector3 = walker.paced(input.want) * pace
	var level: Vector3 = Walker.flat(walker.velocity).lerp(goal, minf(input.grip * delta
			* Walker.AIR_GRIP, 1.0))
	var rise: float = lerpf(walker.velocity.y, lift, minf(easing * delta, 1.0))
	walker.velocity = Vector3(level.x, rise, level.z)
	return null
