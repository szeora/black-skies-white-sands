class_name Echo
extends Ability

# An Action that repeats another (Gwendolyn's Cysgodion, Perpetuity's Encore): the last Action
# anyone else on the user's side took this round (ActionRunner.last_action_beside()), or, when it
# repeats its user's `own`, the last the user took this fight (ActionRunner.last_action_of()),
# done again by the user, aimed afresh, at a share of itself (`share`), in its plain form or,
# when this `empowers`, in its empowered one (its own form, or the default one). It follows the
# item's precedent (Use): it offers the orders the repeated Action would be aimed as, with itself
# as the Action, and resolves by having the repeated one worked out for free and taking what it
# does as its own. Its form is the form of what it repeats. With nothing to repeat it offers
# nothing. It never repeats an item, Defend, or another Echo.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var empowers: bool = false
@export var own: bool = false
@export var share: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

# The Action this would repeat for a user now, as listed; null with none.
func source_of(actor: Entity) -> Ability:
	if actor == null or actor.battle == null:
		return null
	var runner: ActionRunner = actor.battle.runner
	var last: Action = runner.last_action_of(actor) if own else runner.last_action_beside(actor)
	return last as Ability

# The Action this would repeat for a user now, in the form it repeats it in; null with none.
func repeated(actor: Entity) -> Ability:
	var last: Ability = source_of(actor)
	if last == null:
		return null
	return last.empowered as Ability if empowers and last.empowered is Ability else last

# =================================================================================================
# HOOKS
# =================================================================================================

# Its form is the form of what it repeats.
func form_of(actor: Entity) -> Form:
	var played: Ability = repeated(actor)
	return played.form if played != null else form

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

# What repeating it does: everything the repeated Action does at that aim, at its share, at this
# one's price; empowered in the default way when that is how it repeats an Action with no form of
# its own.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var played: Ability = repeated(actor)
	if played == null or (not order.free and not affordable(actor, order.essence)):
		return Outcome.refused(order)
	var carried: Order = order.with_option(order.option)
	carried.scale = order.scale * share
	if empowers and played == source_of(actor) and played.empowered == null:
		carried.boosted = true
	return lent(carried, played, battle)
