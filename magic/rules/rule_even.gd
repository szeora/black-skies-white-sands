class_name RuleEven
extends StepRule

# The spell's blow is one blow shared evenly among all it reaches, greater in sum than a
# blow each would be.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var share: float = 2.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Has the part share its blow.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.even = true
	part.share *= share
	return part
