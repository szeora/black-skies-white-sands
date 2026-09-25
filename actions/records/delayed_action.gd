class_name DelayedAction
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var action: Action = null
var area: BattleArea = null
var target: Entity = null

# =================================================================================================
# METHODS
# =================================================================================================

# An action queued to happen on its owner's next turn.
static func of(who: Entity, what: Action, where: BattleArea, whom: Entity = null) -> DelayedAction:
	var made: DelayedAction = DelayedAction.new()
	made.unit = who
	made.action = what
	made.area = where
	made.target = whom
	return made

# -------------------------------------------------------------------------------------------------

# The preview text: who does what, where, next turn.
func line() -> String:
	var at: String = area.display_name if area != null else target.title() if target != null \
			else "itself"
	return "%s  next turn: %s on %s" % [unit.title(), action.display_name, at]
