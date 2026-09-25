class_name Encounter
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var foes: Array[Nightmare] = []
@export var villains: Array[Character] = []
@export var events: Array[BattleEvent] = []

# -------------------------------------------------------------------------------------------------

@export var experience: int = 40
@export var currency: int = 8

# =================================================================================================
# METHODS
# =================================================================================================

# The colour a roamer of this encounter is painted, taken from its first foe.
func tint() -> Color:
	return foes[0].tint if not foes.is_empty() else Color(0.6, 0.6, 0.6)
