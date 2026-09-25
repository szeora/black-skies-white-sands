class_name TowerStation
extends Area3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { MUSTER, FORGE, BERTH, GATE, STAIR }

# -------------------------------------------------------------------------------------------------

const PLINTH_GLOW: float = 0.4

# -------------------------------------------------------------------------------------------------

@export var kind: Kind = Kind.MUSTER
@export var display_name: String = ""
@export var tint: Color = Color(0.46, 0.38, 0.54)
@export var plate: bool = true

# -------------------------------------------------------------------------------------------------

@onready var plinth: MeshInstance3D = %Plinth
@onready var banner: Label3D = %Banner

# =================================================================================================
# METHODS
# =================================================================================================

# The interact prompt this station shows when the player stands at it.
func cue() -> String:
	return "E    %s" % display_name

# Repaints the banner after its name changes.
func refresh() -> void:
	if banner != null:
		banner.text = display_name
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Paints the plinth in the station's tint and shows or hides its plate and banner.
func _ready() -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.emission_enabled = true
	paint.emission = tint
	paint.emission_energy_multiplier = PLINTH_GLOW
	plinth.material_override = paint
	plinth.visible = plate
	banner.text = display_name
	banner.visible = plate
	pass
