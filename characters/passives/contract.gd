class_name Contract
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var possessed: Condition = null
@export var toll: int = 1
@export var burst: int = 20

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes essence from whoever the bearer hits, and bursts them when the last of it goes.
func on_hit_landed(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	var mark: Entity = blow.target
	if blow.reflex or mark == null or not mark.alive() or mark.essence <= 0:
		return null
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.drain(mark, Vitals.Pool.ESSENCE, toll))
	if mark.essence <= toll:
		var pact: Hit = Hit.upon(mark, bearer, burst, mark.guard())
		pact.reflex = true
		made.blows.append(pact)
	return made

# The possession that breaks when the contract does.
func break_condition(_bearer: Entity) -> Condition:
	return possessed
