class_name Spark
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ENDING: StringName = &"end"
const SPAN: int = 99

# =================================================================================================
# METHODS
# =================================================================================================

# The elements that have a field to lay, which are the ones this can kindle.
func elements() -> Array[StringName]:
	var found: Array[StringName] = []
	for key: StringName in Element.KEYS:
		var one: Element = Element.of(key)
		if one != null and one.field != null:
			found.append(key)
	return found

# Whether the actor is standing in a field they kindled themselves.
func burning(actor: Entity) -> bool:
	return actor.area != null and actor.area.hazard != null and actor.area.hazard_source == actor

# =================================================================================================
# HOOKS
# =================================================================================================

# One option per element that has a field.
func choices(_actor: Entity) -> Array[StringName]:
	return elements()

# Snuffing your own field is free; kindling one costs.
func price(actor: Entity) -> int:
	return 0 if burning(actor) else super(actor)

# Aimed at the actor's own area: kindle a field, or snuff the one already there.
func targets(actor: Entity, _battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if actor.area == null:
		return found
	if burning(actor):
		found.append(Order.at(actor, self, actor.area).with_option(ENDING))
	if affordable(actor):
		found.append(Order.at(actor, self, actor.area))
	return found

# Kindles the chosen element's field underfoot, or clears the actor's own.
func resolve(order: Order, _battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != null or order.area != actor.area:
		return Outcome.refused(order)
	if order.option == ENDING:
		if not burning(actor):
			return Outcome.refused(order)
		var ended: Outcome = Outcome.granted(order, 0)
		ended.weathers.append(HazardChange.cleared(actor.area))
		return ended
	elif not order.free and not affordable(actor):
		return Outcome.refused(order)
	var key: StringName = order.option if elements().has(order.option) else elements().front()
	var element: Element = Element.of(key)
	if element == null or element.field == null:
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var sky: HazardChange = HazardChange.over(actor.area, element.field, SPAN)
	sky.source = actor
	made.weathers.append(sky)
	return made
