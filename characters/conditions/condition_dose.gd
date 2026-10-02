class_name ConditionDose
extends Resource

# One Condition an Action puts on, and how (GAME.md, Actions): at a level, or for so many turns
# when the Condition is worn for turns (none given means its own); on whoever the Action lands
# on, or on its user; and laid over whatever level is already worn, or added to it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var condition: Condition = null
@export var level: int = 0
@export var to_actor: bool = false
@export var grows: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The change this makes on a unit, laid by an actor: at its level (added to the one worn when it
# grows) for a Condition worn at a level, for its turns otherwise.
func change_on(unit: Entity, actor: Entity) -> ConditionChange:
	if not condition.levelled():
		return ConditionChange.upon(unit, condition, level if level > 0 else -1).by(actor)
	var height: int = maxi(level, 1) + (unit.level_of(condition) if grows else 0)
	return ConditionChange.at_level(unit, condition, height).by(actor)
