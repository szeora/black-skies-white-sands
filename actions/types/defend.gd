class_name Defend
extends Action

# What everyone may do with their turn instead of an Action of their own (SOURCE.md, The turn):
# it costs nothing, is never empowered, and restores a barrier of Guard and a Power, each only as
# far as its whole, and the Essence the user's passives add to it (Still Water); one who trades
# (Exchange) takes an Essence in place of the Power whenever their Power is whole or their
# Essence the lower share.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var guard_gain: int = 1
@export var power_gain: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# Defend is never taken empowered.
func empowerable() -> bool:
	return false

# What it does, in plain words for its card.
func summary() -> String:
	return tr("Restores {guard} Guard and {power} Power.").format({"guard": guard_gain,
			"power": power_gain})

# The one order it can be given: on its user.
func targets(actor: Entity, _battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if actor.alive():
		found.append(Order.on(actor, self, actor))
	return found

# The barrier and the Power it gives back, each only while its pool is short of whole: with both
# whole it does nothing, and still takes the turn.
func resolve(order: Order, _battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var made: Outcome = Outcome.granted(order, 0)
	if guard_gain > 0 and actor.guard < actor.guard_whole():
		made.flows.append(PoolChange.restore(actor, Vitals.Pool.GUARD, guard_gain))
	var whole: Vitals = actor.vitals()
	var trades: bool = actor.gift().exchange and actor.essence < whole.essence \
			and (actor.power >= whole.power or float(actor.essence) / float(whole.essence)
					< float(actor.power) / float(maxi(whole.power, 1)))
	if trades:
		made.flows.append(PoolChange.restore(actor, Vitals.Pool.ESSENCE, power_gain))
	elif power_gain > 0 and actor.power < whole.power:
		made.flows.append(PoolChange.restore(actor, Vitals.Pool.POWER, power_gain))
	if actor.defend_essence() > 0 and actor.essence < whole.essence:
		made.flows.append(PoolChange.restore(actor, Vitals.Pool.ESSENCE, actor.defend_essence()))
	return made
