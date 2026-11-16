class_name RuleEcho
extends StepRule

# The spell is made again: a moment later it is cast a second time, lesser. It is the spell as
# it ends up that is made again, so every step after this one changes the second making too
# (Roberto, November 2026: everything builds on what is there): with Calamity after it both
# burst, and Calamity before it has the burst break out twice.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var delay: float = 0.4
@export var share: float = 0.7

# =================================================================================================
# HOOKS
# =================================================================================================

# Has the part made once more, a moment after, at a share of its blow.
func apply(_plan: SpellPlan, part: SpellPart) -> SpellPart:
	part.again += 1
	part.again_delay = delay
	part.again_share = share
	return part
