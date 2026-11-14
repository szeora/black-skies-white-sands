class_name RuleReturn
extends StepRule

# The spell runs back the way it came, striking again on its way, and gives its caster back
# a part of what its blows take.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var drain: float = 0.5

# =================================================================================================
# HOOKS
# =================================================================================================

# Has the part come back and give Life back.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.returns = true
	part.drain += drain
	return part
