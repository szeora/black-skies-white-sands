class_name Trait
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var key: StringName = &""
@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var level: int = 2

# -------------------------------------------------------------------------------------------------

@export var boon: Attributes = null
@export var grants: Action = null
@export var passive: Passive = null
