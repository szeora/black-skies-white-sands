class_name Reward
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var item: Item = null
var currency: int = 0
var from: Entity = null
var lost: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# An item won, optionally from whoever dropped it.
static func of_item(what: Item, taken: Entity = null) -> Reward:
	var made: Reward = Reward.new()
	made.item = what
	made.from = taken
	return made

# Sora won, optionally from whoever dropped it.
static func of_sora(much: int, taken: Entity = null) -> Reward:
	var made: Reward = Reward.new()
	made.currency = much
	made.from = taken
	return made

# -------------------------------------------------------------------------------------------------

# An item consumed rather than won.
static func spent(what: Item) -> Reward:
	var made: Reward = Reward.new()
	made.item = what
	made.lost = true
	return made

# -------------------------------------------------------------------------------------------------

# The preview text: what is gained or spent, and from whom.
func line() -> String:
	var what: String = item.title() if item != null else tr("%d Sora") % currency
	if lost:
		return tr("spends %s") % (item.article.display_name if item != null else what)
	return tr("gains %s%s") % [what, tr(" from %s") % from.title() if from != null else ""]
