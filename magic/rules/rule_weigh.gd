class_name RuleWeigh
extends StepRule

# The spell is larger, heavier and slower, and where it moves it seeks its foe.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var share: float = 1.8
@export var speed: float = 0.7
@export var size: float = 1.3
@export var seeks: float = 6.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Weighs the part down and has it seek.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.share *= share
	part.speed *= speed
	part.size *= size
	part.seeks = maxf(part.seeks, seeks)
	return part
