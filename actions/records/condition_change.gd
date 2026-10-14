class_name ConditionChange
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var condition: Condition = null
var turns: int = 0
var level: int = 0
var lifted: bool = false
var source: Entity = null
var shared: bool = false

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

# Putting a burst's condition on someone at a level.
static func at_level(whom: Entity, what: Condition, height: int) -> ConditionChange:
	var made: ConditionChange = ConditionChange.upon(whom, what)
	made.level = height
	return made

# Says who laid this, which a Condition that answers to its layer (a quarry's hunter, a drawn
# enemy's knight) remembers on its bearer; returns itself to chain.
func by(who: Entity) -> ConditionChange:
	source = who
	return self

# Lands this on the field: the Condition lifted, or put on with whoever laid it remembered. The
# runner and the planner's play-out both land it through here, so they cannot differ.
func land() -> void:
	if lifted:
		unit.lift(condition)
		return
	unit.adorn(condition, turns, level)
	if source != null and unit.wears(condition):
		unit.layers[condition] = source
	pass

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
	var named: String = tr(condition.display_name)
	if level > 0:
		named = "%s %d" % [named, level]
	return tr("%s  %s %s%s") % [unit.title(), tr("loses") if lifted else tr("gains"), named,
			" — %s" % tr(told) if not told.is_empty() else ""]
