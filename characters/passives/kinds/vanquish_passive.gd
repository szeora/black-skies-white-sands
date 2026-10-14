class_name VanquishPassive
extends Passive

# Pools restored whenever the bearer puts an enemy down (the Dreamer's Identity Passive): so much
# Guard, standing even above the whole ("1 additional Guard"), and Essence, paid as many times as
# the Action that did it says (Ability.vanquish_times).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var guard_gain: int = 1
@export var essence_gain: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# Pays out for an enemy the bearer put down.
func on_vanquish(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	var times: int = 1
	if blow.action is Ability:
		times = maxi((blow.action as Ability).vanquish_times, 1)
	var made: Outcome = Outcome.natural()
	if guard_gain > 0:
		made.flows.append(PoolChange.shield(bearer, guard_gain * times, tr(display_name)))
	if essence_gain > 0:
		made.flows.append(PoolChange.restore(bearer, Vitals.Pool.ESSENCE, essence_gain * times,
				tr(display_name)))
	return made
