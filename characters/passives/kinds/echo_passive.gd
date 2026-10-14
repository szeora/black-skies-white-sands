class_name EchoPassive
extends Passive

# Actions that sound again (Neserettia's Identity Passive): the last Action of the bearer's of one
# form (`form`, Aid) happens again at the start of their next turn, at half, for nothing, aimed as
# it was, if it still can be (the turn cycle plays every echo a unit has waiting, TurnCycle).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var form: Action.Form = Action.Form.AID

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets the last Action of the form to sound again, in the place of one set before it.
func on_acted(bearer: Entity, done: Outcome, _battle: Battle) -> Outcome:
	var order: Order = done.order
	if order == null or order.free or order.listed().form_of(bearer) != form:
		return null
	for waiting: Order in bearer.echo_orders.duplicate():
		if waiting.listed().form_of(bearer) == form:
			bearer.echo_orders.erase(waiting)
	bearer.echo_orders.append(order)
	return null
