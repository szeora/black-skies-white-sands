class_name ObjectiveEliminate
extends Objective

# =================================================================================================
# HOOKS
# =================================================================================================

# Met once no foe is left standing.
func met() -> bool:
	return not battle.stands(Entity.Team.FOE)
