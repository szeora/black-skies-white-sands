class_name Shape
extends Resource

# The beast a character changes into: the body they wear, and how much faster they go in the
# world in it (`pace_scale`). A placeholder until each character has their own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var beast: Beast = null
@export var pace_scale: float = 1.25
