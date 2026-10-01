class_name Echo
extends Ability

# An Action that repeats another: the last one anyone else on the user's side took this round
# (ActionRunner.last_deed_beside()), done again by the user, aimed afresh, in its plain form or,
# when this `empowers`, in its empowered one. It follows the item's precedent (Use): it offers
# the orders the repeated Action would be aimed as, with itself as the Action, and resolves by
# having the repeated one worked out for free and taking what it does as its own. With nothing
# to repeat it offers nothing. It never repeats an item or another Echo.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var empowers: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The Action this would repeat for a user now, in the form it repeats it in; null with none.
func repeated(actor: Entity) -> Ability:
	if actor == null or actor.battle == null:
		return null
	var last: Ability = actor.battle.runner.last_deed_beside(actor) as Ability
	if last == null:
		return null
	return last.empowered as Ability if empowers and last.empowered is Ability else last

# =================================================================================================
# HOOKS
# =================================================================================================

# How it is delivered: as the Action it repeats is.
func delivered(order: Order = null) -> Delivery:
	var played: Ability = repeated(order.actor) if order != null else null
	return played.delivered() if played != null else super.delivered(order)

# Whom it is aimed at: whatever the Action it repeats is aimed at.
func aim_text() -> String:
	return tr("As what it repeats")

# Every order the repeated Action could be aimed as, with this as the Action that pays.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	var played: Ability = repeated(actor)
	if played == null or not affordable(actor):
		return found
	for order: Order in played.aims(actor, battle):
		order.action = self
		found.append(order)
	return found

# What repeating it does: everything the repeated Action does at that aim, at this one's price.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var played: Ability = repeated(actor)
	if played == null or (not order.free and not affordable(actor, order.essence)):
		return Outcome.refused(order)
	var inner: Order = Order.everyone(actor, played) if played.sweeping() \
			else Order.on(actor, played, order.target)
	inner.free = true
	var done: Outcome = played.resolve(inner, battle)
	if not done.valid:
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.blows = done.blows
	made.flows = done.flows
	made.doses = done.doses
	made.effects = done.effects
	return made
