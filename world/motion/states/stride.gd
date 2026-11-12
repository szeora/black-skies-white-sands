class_name MotionStride
extends MotionState

# A run over water (a skill of Convergence's): a walker that comes at a run to water too deep
# to wade runs on over its surface, for as long as it keeps running and its Energy lasts,
# which it spends all the while (`drain`, in charges a second); then it sinks into a swim, or
# stands where the bottom has risen under it. Every number is a placeholder for Roberto to
# rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var from_depth: float = 0.5
@export var least: float = 4.0
@export var drain: float = 0.5
@export var float_grip: float = 12.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the walker, as it moves now, would run on over the water under it: running, fast
# enough, over water past wading, with Energy to pay for it.
func can_begin() -> bool:
	return walker.running and not walker.riding() and walker.water.y > from_depth \
			and Walker.flat(walker.velocity).length() >= least \
			and walker.stamina.affords(drain * 0.25)

# Whether the walker, coming down out of the air, would run on over the water it has come
# down to: at its surface and no longer rising, still at a run, with Energy to pay for it.
func can_land() -> bool:
	return walker.velocity.y <= 0.0 and walker.water.x >= walker.global_position.y \
			and can_begin()

# Running over water, a walker can still jump off it.
func react() -> State:
	return jump if jump != null and input.buffer.consume(MotionInput.JUMP) else null

# A run over water is shown as a sprint.
func shown() -> Avatar.Motion:
	return Avatar.Motion.SPRINT

# A run over water keeps over it.
func over_water() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Leaves the floor it was held to, and counts as standing on something.
func enter() -> void:
	walker.floor_snap_length = 0.0
	walker.airborne = false
	walker.restore_air_moves()
	pass

# Holds the walker to the ground again.
func exit() -> void:
	walker.floor_snap_length = Walker.SNAP
	pass

# Runs on at the surface where it is steered, paying for every moment of it, until it stops
# running, the Energy runs out or the water shallows.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	if walker.water.y <= from_depth or walker.riding():
		return standing() if walker.is_on_floor() else fall
	if input.want.length() < 0.01 or not walker.stamina.spend(drain * delta):
		return fall
	walker.run_for(0.25)
	var goal: Vector3 = walker.paced(input.want)
	var level: Vector3 = Walker.flat(walker.velocity).lerp(goal, minf(input.grip * delta, 1.0))
	var rise: float = (walker.water.x - walker.global_position.y) * float_grip
	walker.velocity = Vector3(level.x, rise, level.z)
	return null
