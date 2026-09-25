class_name Balance
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var poise: Condition = null
@export var unbroken: Condition = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Aimed at the actor, and only while they are not already poised.
func targets(actor: Entity, _battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if affordable(actor) and poise != null and not actor.wears(poise):
		found.append(Order.on(actor, self, actor))
	return found

# Poises the actor and steadies every ally standing with them.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != actor or poise == null or actor.wears(poise):
		return Outcome.refused(order)
	elif not order.free and not affordable(actor):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.effects.append(ConditionChange.upon(actor, poise))
	for one: Entity in battle.formation.within(actor.area):
		if not actor.hostile(one):
			made.effects.append(ConditionChange.upon(one, unbroken))
	return made
