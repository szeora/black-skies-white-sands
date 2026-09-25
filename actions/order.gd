class_name Order
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var actor: Entity = null
var action: Action = null
var target: Entity = null
var area: BattleArea = null
var free: bool = false
var option: StringName = &""

# =================================================================================================
# METHODS
# =================================================================================================

# An order aimed at one entity, standing wherever it stands.
static func on(who: Entity, what: Action, whom: Entity) -> Order:
	var made: Order = Order.at(who, what, whom.area)
	made.target = whom
	return made

# An order aimed at an area.
static func at(who: Entity, what: Action, where: BattleArea) -> Order:
	var made: Order = Order.new()
	made.actor = who
	made.action = what
	made.area = where
	return made

# An order that costs nothing, for a reaction or a granted action.
static func gratis(who: Entity, what: Action, whom: Entity) -> Order:
	var made: Order = Order.on(who, what, whom)
	made.free = true
	return made

# -------------------------------------------------------------------------------------------------

# A copy of this order carrying a chosen option, such as which feat to use.
func with_option(chosen: StringName) -> Order:
	var made: Order = Order.new()
	made.actor = actor
	made.action = action
	made.target = target
	made.area = area
	made.free = free
	made.option = chosen
	return made
