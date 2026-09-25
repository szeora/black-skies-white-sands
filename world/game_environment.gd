class_name GameEnvironment
extends WorldEnvironment

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIGNETTE_SHADER: Shader = preload("res://assets/shaders/vignette.gdshader")
const VIGNETTE_LAYER: int = -1

# -------------------------------------------------------------------------------------------------

@export var lamp: DirectionalLight3D = null
@export var hazy: bool = true
@export var vignette: float = 0.3
@export var vignette_tint: Color = Color(0.02, 0.01, 0.04)

# -------------------------------------------------------------------------------------------------

var shade: CanvasLayer = null

# =================================================================================================
# METHODS
# =================================================================================================

# Pushes the player's graphics toggles into the environment and the sun.
func apply_settings() -> void:
	if environment == null:
		return
	environment.ssao_enabled = Settings.look(&"ambient_occlusion")
	environment.glow_enabled = Settings.look(&"bloom")
	environment.fog_enabled = hazy and Settings.look(&"haze")
	if lamp != null:
		lamp.shadow_enabled = Settings.look(&"shadows")
	RenderingServer.global_shader_parameter_set(&"brushwork",
			1.0 if Settings.look(&"brushwork") else 0.0)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes the graphics toggles on every settings change and once now, then lays the vignette.
func _ready() -> void:
	Settings.changed.connect(apply_settings)
	apply_settings()
	_lay_vignette()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Darkens the screen's corners on a layer above the 3D and below every interface.
func _lay_vignette() -> void:
	if vignette <= 0.0:
		return
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = VIGNETTE_SHADER
	paint.set_shader_parameter(&"strength", vignette)
	paint.set_shader_parameter(&"tint", vignette_tint)
	var cover: ColorRect = ColorRect.new()
	cover.name = "Cover"
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.material = paint
	shade = CanvasLayer.new()
	shade.name = "Vignette"
	shade.layer = VIGNETTE_LAYER
	shade.add_child(cover)
	add_child(shade)
	pass
