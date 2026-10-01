class_name Rule
extends Resource

# The one interface behind everything that bends a fight without being an Action: a Passive a
# Character carries and a Condition a unit wears. What both have in common lives here — a name
# and its words, how much harder blows land on the bearer, what it adds to their attributes —
# and the moments a rule may answer by handing back an Outcome, which becomes a reaction.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""

# -------------------------------------------------------------------------------------------------

@export var hurt_scale: float = 1.0
@export var boost: Attributes = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs when a blow deals the bearer damage; override to answer it.
func on_struck(_bearer: Entity, _blow: Hit, _battle: Battle) -> Outcome:
	return null
