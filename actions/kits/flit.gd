class_name Flit
extends Action

# =================================================================================================
# HOOKS
# =================================================================================================

# Every area but the actor's own that still has room.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or actor.area == null:
		return found
	for there: BattleArea in battle.formation.areas():
		if there != actor.area and battle.formation.has_room(there, actor):
			found.append(Order.at(actor, self, there))
	return found

# Steps the actor to any area on the field, adjacent or not.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != null or order.area == actor.area:
		return Outcome.refused(order)
	elif not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif not battle.formation.has_room(order.area, actor):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.steps.append(Step.across(actor, order.area))
	return made
