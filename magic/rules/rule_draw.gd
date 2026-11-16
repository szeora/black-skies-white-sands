class_name RuleDraw
extends StepRule

# The spell draws together. Several of it close on one point and become one, larger, its blow
# the several's together (Roberto, November 2026: a beam split in three by Divergence, then
# Convergence, rejoins as a larger beam): that one is the stage every later step changes, and
# the several end in it (SpellPart.joins). Whatever of the spell draws together draws the foes
# near it toward itself too, from as much further as its caster's modifiers have draws reach.
# The several are as many as a casting makes of the part in hand (SpellPlan.many_of()): three
# bolts are several, and so are the bursts of three bolts.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var pull: float = 7.0
@export var reach: float = 6.0
@export var grow: float = 0.25
@export var keep: float = 1.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Joins several of the part into one, larger, which draws foes in and is handed on; one alone
# draws foes in itself.
func apply(plan: SpellPlan, part: SpellPart) -> SpellPart:
	var many: int = plan.many_of(part)
	if many <= 1:
		_pull(plan, part)
		return part
	var one: SpellPart = part.copied()
	one.count = 1
	one.again = 0
	one.size *= 1.0 + grow * float(many - 1)
	one.share *= float(many) * keep
	one.ahead = part.shape.meeting_ahead(part)
	_pull(plan, one)
	part.joins = one
	return one

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Has a part draw the foes near it toward itself.
func _pull(plan: SpellPlan, part: SpellPart) -> void:
	part.draw = pull
	part.draw_reach = maxf(reach, part.radius()) * plan.draw_scale
	pass
