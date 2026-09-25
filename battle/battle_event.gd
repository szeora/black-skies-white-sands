class_name BattleEvent
extends Resource

# Something a battleground does on its own, kept for bosses and special places: every few rounds
# it marks the area where the party stands thickest, and at the close of the next round it
# strikes whoever still stands there, past their Guard, and may leave a hazard behind. The mark
# shows like a foe's declared area strike (Battle.show_intents()), so there is a round to get out.
# An Encounter lists its own (Encounter.events).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""

# -------------------------------------------------------------------------------------------------

@export var first: int = 1
@export var every: int = 2
@export var harm: int = 8
@export var hazard: Hazard = null
@export var rounds: int = 2
