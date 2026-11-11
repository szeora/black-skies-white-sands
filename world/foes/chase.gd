class_name FoeChase
extends FoeState

# =================================================================================================
# HOOKS
# =================================================================================================

# Closes on whoever of the party is nearest, on its own feet and clear of the rest of its pack,
# and strikes once they are in reach, its last blow is far enough behind it and a token is
# free; back to the wedge when the pack stops fighting or nobody stands.
func physics(delta: float) -> State:
	var prey: Walker = foe.pick_target()
	if prey == null or not foe.fighting():
		return keep
	foe.target = prey
	var gap: float = foe.gap_to(prey)
	foe.face(prey.global_position, delta)
	if gap > foe.blow.reach:
		foe.step_toward(prey.global_position, delta)
		return null
	if foe.rested() and AttackTokens.take(foe):
		return strike
	return null
