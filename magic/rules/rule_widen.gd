class_name RuleWiden
extends StepRule

# The spell changes: it widens, and passes through what it strikes.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var size: float = 1.6
@export var share: float = 0.8

# =================================================================================================
# HOOKS
# =================================================================================================

# Widens the part and has it pass through.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.size *= size
	part.share *= share
	part.pierces = true
	return part
