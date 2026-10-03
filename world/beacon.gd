class_name Beacon
extends MeshInstance3D

# A beam of light standing on a pin the player set on the map, after Elden Ring's beacons, so a
# pin can be walked to by eye (world/beacon.gdshader; its colour, width and fade in
# world/beacon.tres). A placeholder look: the height, the colour and the shape are Roberto's.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PAINT: ShaderMaterial = preload("res://world/beacon.tres")
const HEIGHT: float = 160.0
const WIDTH: float = 2.0
const CULL_MARGIN: float = 64.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the beam: an upright quad standing on its foot, drawn with the beam's paint, casting
# nothing, kept from being culled while its widened sides are still on screen.
func _init() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(WIDTH, HEIGHT)
	quad.center_offset = Vector3(0.0, HEIGHT * 0.5, 0.0)
	mesh = quad
	material_override = PAINT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = CULL_MARGIN
	pass
