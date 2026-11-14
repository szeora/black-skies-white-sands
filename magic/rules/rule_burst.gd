class_name RuleBurst
extends StepRule

# The spell ends in a burst: where each of it ends, a blow breaks out all round. The burst is
# a stage of its own, and every step after this one changes the burst, not what burst.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BURST: StringName = &"burst"

# -------------------------------------------------------------------------------------------------

@export var share: float = 0.8
@export var size: float = 1.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Has the part end in a burst and hands the burst on.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	var burst: SpellPart = SpellPart.of(SpellShape.find(BURST))
	burst.share = share
	burst.size = size
	part.after.append(burst)
	return burst
