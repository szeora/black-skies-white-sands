class_name Move
extends Action

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the actor may step into that area: adjacent, and with room left in it.
func can_enter(actor: Entity, there: BattleArea, battle: Battle) -> bool:
	if there == null or actor.area == null or not actor.area.adjacent(there):
		return false
	return battle.formation.has_room(there, actor)

# =================================================================================================
# HOOKS
# =================================================================================================

# Moving is free for some, and taxed for others; otherwise it costs the action's own price.
func price(actor: Entity) -> int:
	return 0 if actor.stride_free() else super(actor) + actor.stride_tax()

# Every adjacent area the actor could step into.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or actor.area == null or actor.rooted():
		return found
	for there: BattleArea in actor.area.near():
		if can_enter(actor, there, battle):
			found.append(Order.at(actor, self, there))
	return found

# One step into the chosen area, refused if anything roots the actor or bars the way.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif order.target != null or actor.rooted() or not can_enter(actor, order.area, battle):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.steps.append(Step.across(actor, order.area))
	return made
