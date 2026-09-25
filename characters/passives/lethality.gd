class_name Lethality
extends Passive

# =================================================================================================
# HOOKS
# =================================================================================================

# A second free strike on a critical with a light blade.
func on_critical(bearer: Entity, blow: Hit, battle: Battle) -> Outcome:
	var blade: Attack = blow.deed as Attack
	if blade == null or not blade.is_light() or blow.reflex:
		return null
	elif blow.target == null or not blow.target.alive() or not bearer.alive():
		return null
	var made: Outcome = blade.outcome(Order.gratis(bearer, blade, blow.target), battle)
	if not made.valid:
		return null
	_unveil(bearer, blade, made)
	return made

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Keeps the bearer hidden through the free strike, and takes back its guaranteed critical.
func _unveil(bearer: Entity, blade: Attack, made: Outcome) -> void:
	var lifting: Array[Condition] = bearer.fleeting()
	if lifting.is_empty():
		return
	var kept: Array[ConditionChange] = []
	for one: ConditionChange in made.effects:
		if not (one.lifted and one.unit == bearer and lifting.has(one.condition)):
			kept.append(one)
	made.effects = kept
	if _assured(bearer):
		return
	for one: Hit in made.blows:
		if not one.missed and blade.harm > 0:
			one.chance = blade.crit + one.target.exposed()
	pass

# Whether something other than hiding already assures the bearer's criticals.
func _assured(bearer: Entity) -> bool:
	for one: Rule in bearer.rules():
		if one.sure_crit and not one.fleeting:
			return true
	return false
