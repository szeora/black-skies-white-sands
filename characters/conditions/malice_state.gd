class_name MaliceState
extends Condition

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var gloom: Hazard = null
@export var mend: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# Gives a little Power back on a critical with the bearer's own weapon.
func on_critical(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	if blow.deed != bearer.primary():
		return null
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.restore(bearer, Vitals.Pool.POWER, mend))
	return made

# Leaves a gloom over the area the bearer struck with their own weapon.
func apply_rider(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	if gloom == null or made.order.action != bearer.primary() or made.order.area == null:
		return
	var sky: HazardChange = HazardChange.over(made.order.area, gloom, gloom.rounds)
	sky.source = bearer
	made.weathers.append(sky)
	pass
