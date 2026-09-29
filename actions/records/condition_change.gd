class_name ConditionChange
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var condition: Condition = null
var turns: int = 0
var lifted: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Putting a condition on someone, for its own duration or one given.
static func upon(whom: Entity, what: Condition, span: int = -1) -> ConditionChange:
	var made: ConditionChange = ConditionChange.new()
	made.unit = whom
	made.condition = what
	made.turns = what.turns if span < 0 else span
	return made

# Taking a condition off someone.
static func off(whom: Entity, what: Condition) -> ConditionChange:
	var made: ConditionChange = ConditionChange.new()
	made.unit = whom
	made.condition = what
	made.lifted = true
	return made

# -------------------------------------------------------------------------------------------------

# The preview text: who gains or loses what, and what it does.
func line() -> String:
	var told: String = condition.blurb if not lifted else ""
	return tr("%s  %s %s%s") % [unit.title(), "loses" if lifted else "gains", condition.display_name,
			" — %s" % told if not told.is_empty() else ""]
