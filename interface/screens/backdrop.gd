class_name TitleBackdrop
extends Node2D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SKY: Shader = preload("res://assets/shaders/night.gdshader")
const REACH: Vector2 = Vector2(3840.0, 2160.0)
const UNIT_HEIGHT: float = 1080.0

# -------------------------------------------------------------------------------------------------

@export var horizon: float = 300.0
@export var centre: Vector2 = Vector2(960.0, 540.0)
@export var haze_tint: Color = Color(0.56, 0.54, 0.62)
@export var far_sand: Color = Color(0.84, 0.83, 0.86)
@export var near_sand: Color = Color(0.98, 0.97, 0.96)
@export var haze_depth: float = 24.0
@export var band_lean: Vector2 = Vector2(0.3, 1.0)

# -------------------------------------------------------------------------------------------------

var _sky: ColorRect = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the shader sky behind everything, sized and aligned to the horizon.
func _ready() -> void:
	_sky = ColorRect.new()
	_sky.name = "Sky"
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.show_behind_parent = true
	_sky.position = centre - REACH * 0.5
	_sky.size = REACH
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SKY
	paint.set_shader_parameter(&"span", REACH)
	paint.set_shader_parameter(&"unit_height", UNIT_HEIGHT)
	paint.set_shader_parameter(&"horizon", (horizon - _sky.position.y) / REACH.y)
	var middle: Vector2 = Vector2(centre.x, horizon * 0.5) - _sky.position
	paint.set_shader_parameter(&"band_origin", middle / UNIT_HEIGHT)
	paint.set_shader_parameter(&"band_normal", band_lean)
	_sky.material = paint
	add_child(_sky)
	pass

# Paints the sand as a gradient polygon with a band of haze along the horizon.
func _draw() -> void:
	var left: float = centre.x - REACH.x * 0.5
	var right: float = centre.x + REACH.x * 0.5
	var bottom: float = centre.y + REACH.y * 0.5
	var ground: PackedVector2Array = [Vector2(left, horizon), Vector2(right, horizon),
			Vector2(right, bottom), Vector2(left, bottom)]
	var shades: PackedColorArray = [far_sand, far_sand, near_sand, near_sand]
	draw_polygon(ground, shades)
	var haze: PackedVector2Array = [Vector2(left, horizon), Vector2(right, horizon),
			Vector2(right, horizon + haze_depth), Vector2(left, horizon + haze_depth)]
	var mist: Color = Color(haze_tint, 0.0)
	draw_polygon(haze, PackedColorArray([haze_tint, haze_tint, mist, mist]))
	pass
