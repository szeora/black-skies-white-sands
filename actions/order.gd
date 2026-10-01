class_name Order
extends RefCounted

# One action given: who does it, which Action (the empowered form itself when Essence is spent on
# one, with the Action it is the empowered form of as `base` and the Essence it costs), and whom
# it is aimed at, or nobody for an action that sweeps a whole side.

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
	made.option = chosen
	return made

# This order as the empowered form of another Action, costing that much Essence on top.
func empowered_from(original: Action, spend: int) -> Order:
	var made: Order = with_option(option)
	made.base = original
	made.essence = spend
	return made

# Whether Essence is spent on this, as an Action's empowered form.
func empowered() -> bool:
	return base != null

# The Action as the player picked it off the list: the base of an empowered form, else itself.
func listed() -> Action:
	return base if base != null else action
