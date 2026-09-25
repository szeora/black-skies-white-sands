class_name Rift
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var condition: Condition = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Any area with room, and any unit elsewhere who is not steadfast enough to resist a swap.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or actor.area == null:
		return found
	for there: BattleArea in battle.formation.areas():
		if there != actor.area and battle.formation.has_room(there, actor):
			found.append(Order.at(actor, self, there))
	for one: Entity in battle.units():
		if one != actor and one.area != actor.area and not one.steadfast():
			found.append(Order.on(actor, self, one))
	return found

# Steps the actor across the field, or swaps places with a unit who cannot hold their ground.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	if order.target != null:
		if order.target == actor or order.target.area == actor.area or order.target.steadfast():
			return Outcome.refused(order)
		made.steps.append(Step.across(actor, order.target.area))
		made.steps.append(Step.shove(order.target, actor.area))
	elif order.area != actor.area and battle.formation.has_room(order.area, actor):
		made.steps.append(Step.across(actor, order.area))
	else:
		return Outcome.refused(order)
	if condition != null:
		made.effects.append(ConditionChange.upon(actor, condition))
	return made
