class_name Reward
extends RefCounted

# An item an outcome spends from the party's bag: what using it costs.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var item: Item = null
var lost: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# An item consumed.
static func spent(what: Item) -> Reward:
	var made: Reward = Reward.new()
	made.item = what
	made.lost = true
	return made

# -------------------------------------------------------------------------------------------------

# The preview text: what is spent.
func line() -> String:
	return tr("%s spent") % item.title() if item != null else ""
