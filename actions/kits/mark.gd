class_name Mark
extends OffensiveAction

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MARKS: int = 3

# =================================================================================================
# METHODS
# =================================================================================================

# How many foes already carry the mark.
func tallied(actor: Entity, battle: Battle) -> int:
	var count: int = 0
	for one: Entity in battle.units():
		if actor.hostile(one) and one.wears(condition):
			count += 1
	return count

# =================================================================================================
# HOOKS
# =================================================================================================

# As the parent, but refusing a foe already marked and refusing once three marks are out.
func can_hit(actor: Entity, mark: Entity, battle: Battle) -> bool:
	if mark != null and mark.wears(condition):
		return false
	elif tallied(actor, battle) >= MARKS:
		return false
	return super(actor, mark, battle)
