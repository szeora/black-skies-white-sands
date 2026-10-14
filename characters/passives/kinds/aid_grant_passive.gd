class_name AidGrantPassive
extends Passive

# A boon with every Aid (Melodia's Identity Passive): every ally the bearer's Aid Actions land on
# also gains a Condition at a level.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var boon: Condition = null
@export var level: int = 1

# =================================================================================================
# HOOKS
# =================================================================================================

# Puts the boon on every ally the Aid lands on.
func shape_outcome(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	if boon == null or made.order == null \
			or made.order.listed().form_of(bearer) != Action.Form.AID:
		return
	for one: Entity in made.touched():
		if not one.hostile(bearer) and one.alive():
			made.effects.append(ConditionChange.at_level(one, boon, level).by(bearer))
	pass
