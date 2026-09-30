class_name ElementChange
extends RefCounted

# Stacks of one element gained or lost by one unit: laid by a dose, spent by an Action, cleansed,
# or taken by a burst (`burst` then holds how many stacks burst, those there and those laid).

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var key: StringName = &""
var amount: int = 0
var source: Entity = null
var note: String = ""
var burst: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Stacks of an element put on or taken off a unit.
static func of(whom: Entity, element: StringName, much: int, from: Entity = null,
		why: String = "") -> ElementChange:
	var made: ElementChange = ElementChange.new()
	made.unit = whom
	made.key = element
	made.amount = much
	made.source = from
	made.note = why
	return made

# -------------------------------------------------------------------------------------------------

# The preview text: who gains or loses how many stacks of what, or bursts how many, and why.
func line() -> String:
	if burst > 0:
		return tr("%s  %d %s burst") % [unit.title(), burst, Element.named(key)]
	return "%s  %+d %s%s" % [unit.title(), amount, Element.named(key),
			" (%s)" % note if not note.is_empty() else ""]
