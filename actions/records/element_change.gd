class_name ElementChange
extends RefCounted

# Stacks of one element gained or lost by one unit, from a dose, a reaction, a turn's decay or a
# stack spent (Bramble's entanglement).

# =================================================================================================
# ELEMENTS
# =================================================================================================

var unit: Entity = null
var key: StringName = &""
var amount: int = 0
var source: Entity = null
var note: String = ""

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

# The preview text: who gains or loses how many stacks of what, and the reaction behind it.
func line() -> String:
	return "%s  %+d %s%s" % [unit.title(), amount, Element.named(key),
			" (%s)" % note if not note.is_empty() else ""]
