class_name CriticalPowerPassive
extends Passive

# Power back for every critical hit the bearer lands (Astrarós's Identity Passive).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var power_gain: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# Gives the Power back.
func on_critical(bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.restore(bearer, Vitals.Pool.POWER, power_gain,
			tr(display_name)))
	return made
