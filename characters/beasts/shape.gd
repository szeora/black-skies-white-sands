class_name Shape
extends Resource

# The beast a character changes into (SOURCE.md, Change's Shift): the body they wear, how much
# more of a blow each barrier of their Guard takes in it (`guard_scale`), and how much faster they
# go in the world (`pace_scale`). Shifted, their Strikes scale with Strength and they use no
# Items (Entity.driver_of()). A placeholder until each character has their own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var beast: Beast = null
@export var guard_scale: float = 1.5
@export var pace_scale: float = 1.25
