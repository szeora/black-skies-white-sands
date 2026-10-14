class_name CoverPassive
extends Passive

# Guard for standing in an ally's place (Aeron's Identity Passive): the first blow each round the
# bearer takes in an ally's place, drawn onto them or guarding them, gives them so many barriers.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const COVERED: StringName = &"covered_round"

# -------------------------------------------------------------------------------------------------

@export var guard_gain: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# A blow taken in an ally's place, the first this round, gives the bearer Guard.
func on_struck(bearer: Entity, blow: Hit, battle: Battle) -> Outcome:
	if blow.instead_of == null or blow.instead_of == bearer or not bearer.alive() \
			or bearer.counter(COVERED) == battle.cycle.round_number:
		return null
	bearer.set_counter(COVERED, battle.cycle.round_number)
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.restore(bearer, Vitals.Pool.GUARD, guard_gain,
			tr(display_name)))
	return made
