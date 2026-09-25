class_name FrenzyState
extends Condition

# =================================================================================================
# HOOKS
# =================================================================================================

# Adds the bearer's Ferocity to whatever deeds this condition covers.
func bonus_for(bearer: Entity, deed: Action, _target: Entity) -> int:
	return bearer.skill(Skills.Kind.FEROCITY) if fits(deed) else 0
