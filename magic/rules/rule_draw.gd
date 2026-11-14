class_name RuleDraw
extends StepRule

# The spell draws the foes near it toward itself, from as much further as its caster's
# modifiers have draws reach, and several of it close on one point.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var pull: float = 7.0
@export var reach: float = 6.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Has the part draw foes in and close with its like.
func apply(plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.draw = pull
	part.draw_reach = maxf(reach, part.radius()) * plan.draw_scale
	part.gathers = true
	return part
