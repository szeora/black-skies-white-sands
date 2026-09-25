class_name Race
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var immortal: bool = false

# -------------------------------------------------------------------------------------------------

@export var action: Action = null
@export var spell: Action = null
