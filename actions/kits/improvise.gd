class_name Improvise
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var vigour: int = 2

# =================================================================================================
# HOOKS
# =================================================================================================

# Aimed at the actor, and only while they are short of energy.
func targets(actor: Entity, _battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if affordable(actor) and actor.energy < actor.vitals().energy:
		found.append(Order.on(actor, self, actor))
	return found

# Gets a little energy back.
func resolve(order: Order, _battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != actor or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	elif actor.energy >= actor.vitals().energy:
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.flows.append(PoolChange.restore(actor, Vitals.Pool.ENERGY, vigour))
	return made
