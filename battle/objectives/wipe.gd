class_name ObjectiveWipe
extends Objective

# =================================================================================================
# HOOKS
# =================================================================================================

# Met once no ally is left standing, which loses the battle.
func met() -> bool:
	return not battle.stands(Entity.Team.ALLY)
