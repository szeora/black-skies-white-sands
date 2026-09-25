class_name ReadyState
extends Condition

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var mend: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# Gives a little Power back on an attack that badly outmatched the target's guard.
func on_hit_landed(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	if not blow.deed is Attack or blow.raw < blow.guard * 2:
		return null
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.restore(bearer, Vitals.Pool.POWER, mend))
	return made
