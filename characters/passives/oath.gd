class_name Oath
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var sworn: Condition = null
@export var forsworn: Condition = null
@export var vow: int = 2

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeping the oath: essence back, and the sworn mark in place of the forsworn one.
func on_protect(bearer: Entity, _ally: Entity, _battle: Battle) -> Outcome:
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.restore(bearer, Vitals.Pool.ESSENCE, vow))
	if bearer.wears(forsworn):
		made.effects.append(ConditionChange.off(bearer, forsworn))
	made.effects.append(ConditionChange.upon(bearer, sworn))
	return made

# Breaking it: essence lost, and the forsworn mark in place of the sworn one.
func on_ally_fell(bearer: Entity, _fallen: Entity, _battle: Battle) -> Outcome:
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.drain(bearer, Vitals.Pool.ESSENCE, vow))
	if bearer.wears(sworn):
		made.effects.append(ConditionChange.off(bearer, sworn))
	made.effects.append(ConditionChange.upon(bearer, forsworn))
	return made
