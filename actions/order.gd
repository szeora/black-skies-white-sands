class_name Order
extends RefCounted

# One action given: who does it, which Action (the empowered form itself when Essence is spent on
# one, with the Action it is the empowered form of as `base` and the Essence it costs), and whom
# it is aimed at, or nobody for an action that sweeps a whole side. An Action with no empowered
# form of its own is empowered in the default way (SOURCE.md, Empowering): it is its own form,
# `boosted`, half again as strong and laying a stack of one of its user's affinities. Anything
# done at a share of its strength (an echo at half) carries that share as `scale`.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var actor: Entity = null
var action: Action = null
var target: Entity = null
var free: bool = false
var option: StringName = &""
var base: Action = null
var essence: int = 0
var boosted: bool = false
var scale: float = 1.0
var struck_out: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# An order aimed at one unit.
static func on(who: Entity, what: Action, whom: Entity) -> Order:
	var made: Order = Order.new()
	made.actor = who
	made.action = what
	made.target = whom
	return made

# An order aimed at a whole side, which the action's own target kind decides.
static func everyone(who: Entity, what: Action) -> Order:
	var made: Order = Order.new()
	made.actor = who
	made.action = what
	return made

# -------------------------------------------------------------------------------------------------

# A copy of this order carrying a chosen option, such as which item to use.
func with_option(chosen: StringName) -> Order:
	var made: Order = Order.new()
	made.actor = actor
	made.action = action
	made.target = target
	made.free = free
	made.base = base
	made.essence = essence
	made.boosted = boosted
	made.scale = scale
	made.option = chosen
	return made

# This order as the empowered form of another Action, costing that much Essence on top: the
# default form when the Action has no form of its own.
func empowered_from(original: Action, spend: int) -> Order:
	var made: Order = with_option(option)
	made.base = original
	made.essence = spend
	made.boosted = original.empowered == null
	return made

# How strong what this order does lands: its share, and half again for the default empowered
# form.
func strength() -> float:
	return scale * (Action.EMPOWER_SCALE if boosted else 1.0)

# Whether Essence is spent on this, as an Action's empowered form.
func empowered() -> bool:
	return base != null

# The Action as the player picked it off the list: the base of an empowered form, else itself.
func listed() -> Action:
	return base if base != null else action
