class_name ElementReaction
extends Resource

# One row of the element table: what happens when an element is applied to a unit that already
# carries another. A NULLIFY and a BURST read the same in either order; a DOUBLE only when `one`
# is the element applied onto `two`.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { NULLIFY, DOUBLE, BURST }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export var kind: Kind = Kind.NULLIFY
@export var one: StringName = &""
@export var two: StringName = &""
@export var factor: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# The element a dose of `applied` meets in this row, or an empty name when the row is not about
# it: the other of a symmetric pair, or `two` for a double applied as `one`.
func partner(applied: StringName) -> StringName:
	if kind == Kind.DOUBLE:
		return two if applied == one else &""
	if applied == one:
		return two
	return one if applied == two else &""
