class_name WildFormState
extends Condition

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var per_level: int = 4

# =================================================================================================
# METHODS
# =================================================================================================

# The shell this grants, by the bearer's level.
func bulk(bearer: Entity) -> int:
	return per_level * (bearer.character.level if bearer.character != null else 1)

# =================================================================================================
# HOOKS
# =================================================================================================

# Raises the shell as the form is taken.
func gained(bearer: Entity) -> void:
	super(bearer)
	bearer.shell = bulk(bearer)
	pass

# Drops the form once its shell is gone.
func on_struck(bearer: Entity, blow: Hit, battle: Battle) -> Outcome:
	var made: Outcome = super(bearer, blow, battle)
	if bearer.shell > 0 or not bearer.wears(self):
		return made
	if made == null:
		made = Outcome.natural()
	made.effects.append(ConditionChange.off(bearer, self))
	return made
