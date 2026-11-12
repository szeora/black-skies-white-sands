class_name Nightmare
extends Resource

# A monster (SOURCE.md, Nightmares): its Life and its poise set outright rather than derived
# from a sheet, how it fights (`temper`), and what it leaves when it falls.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var tint: Color = Color(0.6, 0.6, 0.6)
@export var portrait: Texture2D = null
@export var model: PackedScene = null
@export var stature: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var life: int = 16
@export var poise: int = 0
@export var temper: FoeTemper = null

# -------------------------------------------------------------------------------------------------

@export var experience: int = 20
@export var currency: int = 0
@export var loot: Array[Item] = []
