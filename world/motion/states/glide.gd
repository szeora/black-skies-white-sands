class_name MotionGlide
extends MotionState

# A slow fall (a skill of Equilibrium's): jump held on while falling (`hold` seconds of it)
# keeps the walker from falling faster than `sink`, free, for as long as it is held. Let go,
# it falls as anything does; a walker that also flies takes to flight again the moment its
# Energy pays for it. Every number is a placeholder for Roberto to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var hold: float = 0.25
@export var sink: float = 2.0

# =================================================================================================
# METHODS
# =================================================================================================

# Gliding, a walker answers what one in the air does, and takes to flight when it can.
func react() -> State:
	var asked: State = air_table()
	if asked != null:
		return asked
	return fly if _open(fly) and input.held_jump and walker.stamina.affords(fly.least) \
			else null

# A glide is shown in the air.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR

# A glide is in the air.
func aerial() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Falls no faster than its sink, steering as a fall does, until it lands or jump is let go.
func physics(delta: float) -> State:
	if not walker.airborne:
		return standing()
	if not input.held_jump:
		return fall
	var asked: State = answer()
	if asked != null:
		return asked
	step_in_air(delta)
	walker.velocity.y = maxf(walker.velocity.y, -sink)
	return null
