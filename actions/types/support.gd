class_name SupportAction
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var condition: Condition = null
@export var hazard: Hazard = null
@export var whole_area: bool = false
@export var exclusive: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the actor may help that unit: allied, alive, reachable, and not already carrying it.
func can_bless(actor: Entity, mark: Entity, battle: Battle) -> bool:
	if mark == null or not mark.alive() or actor.hostile(mark):
		return false
	elif exclusive and condition != null and mark.wears(condition):
		return false
	elif reach == Reach.SELF:
		return mark == actor
	return battle.formation.reaches(actor, reach, mark.area)

# Whether the actor may lay this over that area.
func can_hallow(actor: Entity, there: BattleArea, battle: Battle) -> bool:
	return there != null and battle.formation.reaches(actor, reach, there)

# =================================================================================================
# HOOKS
# =================================================================================================

# Every ally or area this could be aimed at.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	if whole_area:
		for there: BattleArea in battle.formation.areas():
			if can_hallow(actor, there, battle):
				found.append(Order.at(actor, self, there))
		return found
	for one: Entity in battle.units():
		if can_bless(actor, one, battle):
			found.append(Order.on(actor, self, one))
	return found

# The condition on everyone helped, and any hazard laid over the area.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)

	var blessed: Array[Entity] = []
	if whole_area:
		if order.target != null or not can_hallow(actor, order.area, battle):
			return Outcome.refused(order)
		blessed = battle.formation.crew(order.area, actor.team)
	elif can_bless(actor, order.target, battle):
		blessed.append(order.target)
	else:
		return Outcome.refused(order)

	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	if condition != null:
		for one: Entity in blessed:
			made.effects.append(ConditionChange.upon(one, condition))
	if hazard != null:
		var sky: HazardChange = HazardChange.over(order.area, hazard, hazard.rounds)
		sky.source = actor
		made.weathers.append(sky)
	return made if not made.barren() else Outcome.refused(order)
