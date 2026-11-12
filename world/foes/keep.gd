class_name FoeKeep
extends FoeState

# =================================================================================================
# HOOKS
# =================================================================================================

# Goes back to its place in the wedge as the pack stops fighting.
func enter() -> void:
	foe.settle_at(foe.home)
	pass

# Keeps its place in the wedge, moved by the pack, until the pack is fighting and someone of
# the party stands to be fought.
func physics(_delta: float) -> State:
	return chase if foe.fighting() and foe.pick_target() != null else null
