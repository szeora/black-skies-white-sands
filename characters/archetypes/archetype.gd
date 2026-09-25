class_name Archetype
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var vocation: Vocation = null
@export var bonus: Attributes = null
@export var farsight: bool = false

# -------------------------------------------------------------------------------------------------

@export var passive: Passive = null
@export var action: Action = null
@export var spell: Action = null
