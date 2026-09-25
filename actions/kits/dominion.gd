class_name Dominion
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var condition: Condition = null
@export var growth: Condition = null

# =================================================================================================
# METHODS
# =================================================================================================

# Everyone allied standing in the actor's area.
func sheltered(actor: Entity, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	for one: Entity in battle.formation.within(actor.area):
		if not actor.hostile(one):
			found.append(one)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Aimed at the actor, wherever they stand.
func targets(actor: Entity, _battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if affordable(actor) and actor.area != null:
		found.append(Order.on(actor, self, actor))
	return found

# Shelters everyone in the area and grows the actor's own hold over it.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif order.target != actor or actor.area == null:
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	for one: Entity in sheltered(actor, battle):
		made.effects.append(ConditionChange.upon(one, condition))
	made.effects.append(ConditionChange.upon(actor, growth))
	return made
