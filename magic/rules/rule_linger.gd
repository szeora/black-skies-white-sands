class_name RuleLinger
extends StepRule

# The spell stays: where it is, or where it ends, it strikes on in beats for a while, as
# much longer as its caster's modifiers have fields last.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var time: float = 4.0
@export var share: float = 0.4
@export var beat: float = 0.8

# =================================================================================================
# HOOKS
# =================================================================================================

# Has the part stay and strike on.
func apply(plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.linger += time * plan.field_scale
	part.linger_share = share
	part.linger_beat = beat
	return part
