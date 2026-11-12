class_name Encounter
extends Resource

# One band: the Nightmares in it and any villains (full Characters on the enemy's side), and
# the Sora beating the whole of it is worth over what each of its foes leaves.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var foes: Array[Nightmare] = []
@export var villains: Array[Character] = []

# -------------------------------------------------------------------------------------------------

@export var currency: int = 8

# =================================================================================================
# METHODS
# =================================================================================================

# The colour a pack of this encounter is painted, taken from its first foe.
func tint() -> Color:
	return foes[0].tint if not foes.is_empty() else Color(0.6, 0.6, 0.6)
