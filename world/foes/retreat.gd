class_name FoeRetreat
extends FoeState

# =================================================================================================
# ELEMENTS
# =================================================================================================

const REST: float = 6.0

# -------------------------------------------------------------------------------------------------

var _left: float = 0.0
var _again: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the foe may back off again: not within `REST` of the last time.
func ready() -> bool:
	return Engine.get_physics_frames() >= _again

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts backing off for its temper's time.
func enter() -> void:
	_left = foe.temper.retreat_time
	_again = Engine.get_physics_frames() + roundi(REST * float(Engine.physics_ticks_per_second))
	pass

# Backs away from its prey, facing them, for its time; then takes up the fight again.
func physics(delta: float) -> State:
	var prey: Walker = foe.target
	_left -= delta
	if _left <= 0.0 or prey == null or not is_instance_valid(prey) or not foe.fighting():
		return chase
	foe.face(prey.global_position, delta)
	foe.step(Walker.flat(foe.global_position - prey.global_position).normalized()
			* foe.band.walk_speed * 2.0, delta)
	return null
