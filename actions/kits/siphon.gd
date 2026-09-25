class_name Siphon
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var draught: int = 2

# =================================================================================================
# HOOKS
# =================================================================================================

# The essence it drains, for the AI to weigh.
func power() -> int:
	return draught

# Every reachable, visible foe with essence left to take.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	for one: Entity in battle.units():
		if actor.hostile(one) and not one.hidden() and one.essence > 0 \
				and battle.formation.reaches(actor, reach, one.area):
			found.append(Order.on(actor, self, one))
	return found

# Draws essence out of the target and into the actor.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var mark: Entity = order.target
	if mark == null or not actor.hostile(mark) or mark.essence <= 0 or mark.hidden():
		return Outcome.refused(order)
	elif not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif not battle.formation.reaches(actor, reach, mark.area):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.flows.append(PoolChange.drain(mark, Vitals.Pool.ESSENCE, draught))
	made.flows.append(PoolChange.restore(actor, Vitals.Pool.ESSENCE, draught))
	return made
