class_name Adapt
extends Action

# =================================================================================================
# METHODS
# =================================================================================================

# The banes on the actor that are not curses, which are the ones this can shake off.
func clinging(actor: Entity) -> Array[Condition]:
	var found: Array[Condition] = []
	for one: Condition in actor.worn():
		if one.bane and not one.curse:
			found.append(one)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Aimed at the actor, and only while something is clinging to them.
func targets(actor: Entity, _battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if affordable(actor) and not clinging(actor).is_empty():
		found.append(Order.on(actor, self, actor))
	return found

# Sheds every bane the actor is carrying that is not a curse.
func resolve(order: Order, _battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var held: Array[Condition] = clinging(actor)
	if order.target != actor or held.is_empty() or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	for one: Condition in held:
		made.effects.append(ConditionChange.off(actor, one))
	return made
