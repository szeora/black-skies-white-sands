class_name Line
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Voice { DREAMER, GUEST }

# -------------------------------------------------------------------------------------------------

@export var voice: Voice = Voice.GUEST
@export_multiline var text: String = ""
@export var mood: StringName = &"calm"
