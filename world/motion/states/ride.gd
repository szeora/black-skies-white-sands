class_name MotionRide
extends MotionState

# Riding: the walker goes as their mount does. The mount is reined (it comes round in an arc
# and gathers its pace), jumps free and dashes the way it faces. Its rider fights from the
# saddle (Roberto, November 2026, after Elden Ring): an attack is a sweep down one side of the
# mount, the side a foe is on (`sweep()`: the foe locked on, else the nearest within
# `sweep_reach`, else the right), which the mount runs on through; and a spell is cast as on
# foot, taking `cast_share` times as long. The two sweeps are swings like any other
# (`world/damage/library/`), placeholders of Roberto's to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var sweep_right: AttackMove = null
@export var sweep_left: AttackMove = null
@export var sweep_reach: float = 5.0

# =================================================================================================
# METHODS
# =================================================================================================

# The sweep a rider makes now: down the side a foe is on.
func sweep() -> AttackMove:
	return sweep_left if _foe_side() < 0.0 else sweep_right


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

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Which side of the mount a foe is on: more than nothing to its right, less to its left. The
# foe locked on, else the nearest on its feet within the sweep's reach; the right for none.
func _foe_side() -> float:
	var right: Vector3 = walker.heading.cross(Vector3.UP)
	if is_instance_valid(walker.quarry):
		return Walker.flat(walker.quarry.global_position - walker.global_position).dot(right)
	var nearest: float = sweep_reach
	var side: float = 1.0
	for node: Node in walker.get_tree().get_nodes_in_group(Foe.GROUP):
		var foe: Foe = node as Foe
		if foe == null or not foe.lockable():
			continue
		var off: Vector3 = Walker.flat(foe.global_position - walker.global_position)
		if off.length() < nearest:
			nearest = off.length()
			side = off.dot(right)
	return side
