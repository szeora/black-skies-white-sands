class_name EchoPassive
extends Passive

# Actions that sound again (Neserettia's Identity Passive): the last Action of the bearer's of a
# form (`form`, Aid) happens again at the start of their next turn, at a share of itself (`share`),
# for nothing, aimed as it was, if it still can be.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var form: Action.Form = Action.Form.AID
@export var share: float = 0.5

# =================================================================================================
# HOOKS
# =================================================================================================

# Remembers the last Action of the form, never one that was itself an echo.
func on_acted(bearer: Entity, done: Outcome, _battle: Battle) -> Outcome:
	var order: Order = done.order
	if order == null or order.free or order.listed().form_of(bearer) != form:
		return null
	bearer.echo_order = order
	return null

# Plays the remembered Action again, at its share, and forgets it.
func on_turn_opened(bearer: Entity, battle: Battle) -> Outcome:
	var order: Order = bearer.echo_order
	bearer.echo_order = null
	if order == null:
		return null
	var again: Order = order.with_option(order.option)
	again.free = true
	again.scale = order.scale * share
	if again.target != null and not again.target.alive():
		return null
	var made: Outcome = again.action.outcome(again, battle)
	if not made.valid:
		return null
	made.order = null
	return made
