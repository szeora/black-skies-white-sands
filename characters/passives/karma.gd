class_name Karma
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

const DEBT: StringName = &"karma"

# -------------------------------------------------------------------------------------------------

@export var share: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# What the bearer is owed by one foe, from the damage that foe has dealt them.
func owed(bearer: Entity, mark: Entity) -> int:
	var ledger: Dictionary = bearer.notes.get(DEBT, {}) as Dictionary
	return int(ledger.get(mark, 0))

# =================================================================================================
# HOOKS
# =================================================================================================

# Adds the debt owed to the damage of a strike back at whoever ran it up.
func bonus_for(bearer: Entity, deed: Action, target: Entity) -> int:
	if target == null or not deed is OffensiveAction or (deed as OffensiveAction).harm <= 0:
		return 0
	return owed(bearer, target)

# Runs up the debt as the bearer is hurt, capped by their Psyche.
func on_struck(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	var source: Entity = blow.source
	if source == null or blow.amount <= 0 or not bearer.hostile(source):
		return null
	var ledger: Dictionary = bearer.notes.get(DEBT, {}) as Dictionary
	var cap: int = share * bearer.score(Attributes.Kind.PSYCHE)
	ledger[source] = mini(int(ledger.get(source, 0)) + blow.amount, cap)
	bearer.notes[DEBT] = ledger
	return null

# Clears the debt once it has been collected.
func on_hit_landed(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	var ledger: Dictionary = bearer.notes.get(DEBT, {}) as Dictionary
	if not ledger.has(blow.target):
		return null
	ledger.erase(blow.target)
	bearer.notes[DEBT] = ledger
	return null
