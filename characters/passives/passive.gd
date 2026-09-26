class_name Passive
extends Rule

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var per_tier: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# This passive as a ring of that tier carries it: every number it grants multiplied by the tier
# when it grows with one, as a copy so the authored file is never written to.
func at_tier(tier: int) -> Passive:
	if not per_tier or tier <= 1:
		return self
	var made: Passive = duplicate() as Passive
	made.bonus = bonus * tier
	made.keen = keen * float(tier)
	made.potency = potency * tier
	made.mending = mending * tier
	made.vigor = vigor * tier
	made.carry = carry * tier
	return made
