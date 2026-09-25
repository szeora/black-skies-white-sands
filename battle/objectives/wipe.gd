class_name ObjectiveWipe
extends Objective

# =================================================================================================
# HOOKS
# =================================================================================================

# Met once no ally is left standing, which loses the battle.
func met() -> bool:
	return battle.side(Entity.Team.ALLY).is_empty()

# How it reads on the result screen: the goal and how many allies remain.
func progress() -> String:
	return "%s  (%d standing)" % [display_name, battle.side(Entity.Team.ALLY).size()]
