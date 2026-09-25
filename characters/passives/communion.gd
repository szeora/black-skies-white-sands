class_name Communion
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var mend: int = 2

# =================================================================================================
# HOOKS
# =================================================================================================

# Closes a little of every wounded ally's wounds where the bearer stands.
func on_turn_start(bearer: Entity, battle: Battle) -> Outcome:
	var made: Outcome = Outcome.natural()
	for one: Entity in battle.formation.within(bearer.area):
		var missing: int = one.vitals().life - one.life
		if one != bearer and not bearer.hostile(one) and missing > 0:
			made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE, mini(mend, missing)))
	return made if not made.barren() else null
