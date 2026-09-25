class_name Cognition
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var insight: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# A little Power back on a critical.
func on_critical(bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return _restore(bearer)

# A little Power back on a check won.
func on_check_won(bearer: Entity, _check: SkillCheck, _battle: Battle) -> Outcome:
	return _restore(bearer)

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The Power it gives back, or nothing if the bearer is down or already full.
func _restore(bearer: Entity) -> Outcome:
	if not bearer.alive() or bearer.power >= bearer.vitals().power:
		return null
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.restore(bearer, Vitals.Pool.POWER, insight))
	return made
