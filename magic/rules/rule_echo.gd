class_name RuleEcho
extends StepRule

# The spell is made again: what it is so far is cast a second time a moment later, lesser.
# What it becomes after this step, the second casting does not: an echo is of the spell as
# it stood when it was made.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var delay: float = 0.4
@export var share: float = 0.7

# =================================================================================================
# HOOKS
# =================================================================================================

# Hangs a copy of the part off it, to follow it.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	var again: SpellPart = part.copied()
	again.delay = delay
	again.share *= share
	part.echoes.append(again)
	return part
