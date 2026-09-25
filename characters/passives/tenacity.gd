class_name Tenacity
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HELD: StringName = &"tenacity"

# -------------------------------------------------------------------------------------------------

@export var mend: int = 2

# =================================================================================================
# HOOKS
# =================================================================================================

# Whether the bearer has not yet used their one refusal to fall.
func can_spare(bearer: Entity) -> bool:
	return not bearer.notes.has(HELD)

# Spends the one refusal.
func spare(bearer: Entity) -> void:
	bearer.notes[HELD] = true
	pass

# A little Life back whenever a blow bites.
func on_struck(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	if blow.amount <= 0 or mend <= 0:
		return null
	elif not bearer.alive() and not bearer.can_spare():
		return null
	var made: Outcome = Outcome.natural()
	made.flows.append(PoolChange.restore(bearer, Vitals.Pool.LIFE, mend))
	return made
