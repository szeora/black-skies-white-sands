class_name ArenaState
extends Condition

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a foe stands in the bearer's area or next to it.
func beset(bearer: Entity) -> bool:
	if bearer.battle == null or bearer.area == null:
		return false
	for one: Entity in bearer.battle.units():
		if bearer.hostile(one) and one.area != null and bearer.area.adjacent(one.area):
			return true
	return false

# =================================================================================================
# HOOKS
# =================================================================================================

# Grants advantage while the bearer is beset, and otherwise defers to the condition.
func edge_for(bearer: Entity, kind: Skills.Kind) -> int:
	if beset(bearer):
		return 1
	return super(bearer, kind)
