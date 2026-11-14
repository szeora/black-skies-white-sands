class_name RuleQuicken
extends StepRule

# The spell is quicker, and cuts a wind-up short.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var speed: float = 1.6
@export var share: float = 0.8

# =================================================================================================
# HOOKS
# =================================================================================================

# Quickens the part and has it break wind-ups.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.speed *= speed
	part.share *= share
	part.breaks = true
	return part
