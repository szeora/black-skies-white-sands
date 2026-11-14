class_name RuleMultiply
extends StepRule

# The spell becomes several lesser ones, set the way its shape sets several of itself: bolts
# fan, circles stand round their caster, glyphs lie in a row. One more for every part its
# caster's modifiers add to a split.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var parts: int = 3
@export var share: float = 0.5

# =================================================================================================
# HOOKS
# =================================================================================================

# Makes the part so many times over.
func apply(plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.count *= parts + plan.splits
	part.share *= share
	return part
