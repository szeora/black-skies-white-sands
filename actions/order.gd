class_name Order
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var actor: Entity = null
var action: Action = null
var target: Entity = null
var free: bool = false
var readying: bool = false
var option: StringName = &""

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

# An order that costs nothing, for an ambush or a granted action.
static func gratis(who: Entity, what: Action, whom: Entity) -> Order:
	var made: Order = Order.on(who, what, whom) if whom != null else Order.everyone(who, what)
	made.free = true
	return made

# An order to hold a Defiance ready for an enemy's move, which aims at nobody yet.
static func hold(who: Entity, what: Action) -> Order:
	var made: Order = Order.on(who, what, who)
	made.readying = true
	return made

# -------------------------------------------------------------------------------------------------

# A copy of this order carrying a chosen option, such as which item to use.
func with_option(chosen: StringName) -> Order:
	var made: Order = Order.new()
	made.actor = actor
	made.action = action
	made.target = target
	made.free = free
	made.readying = readying
	made.option = chosen
	return made

# The same order aimed at someone else, for a blow a Defiance takes in an ally's place.
func turned_on(whom: Entity) -> Order:
	var made: Order = with_option(option)
	made.target = whom
	return made
