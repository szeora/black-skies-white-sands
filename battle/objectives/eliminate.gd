class_name ObjectiveEliminate
extends Objective

# =================================================================================================
# HOOKS
# =================================================================================================

# Met once no foe is left standing.
func met() -> bool:
	return not battle.stands(Entity.Team.FOE)

# How it reads on the result screen: the goal and how many foes remain.
func progress() -> String:
	return "%s  (%d left)" % [display_name, battle.side(Entity.Team.FOE).size()]
