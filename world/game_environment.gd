class_name GameEnvironment
extends WorldEnvironment

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIGNETTE_SHADER: Shader = preload("res://assets/shaders/vignette.gdshader")
const VIGNETTE_LAYER: int = -1
const LOW_SHADOW_REACH: float = 40.0

# -------------------------------------------------------------------------------------------------

@export var lamp: DirectionalLight3D = null
@export var hazy: bool = true
@export var vignette: float = 0.3
@export var vignette_tint: Color = Color(0.02, 0.01, 0.04)

# -------------------------------------------------------------------------------------------------

var shade: CanvasLayer = null

var _vapour: bool = false
var _shadow_reach: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Pushes the player's graphics toggles and quality into the environment and the sun: the
# volumetric haze only at High, and at Low the moon's shadows in two cascades over a shorter
# reach.
func apply_settings() -> void:
	if environment == null:
		return
	environment.ssao_enabled = Settings.look(&"ambient_occlusion")
	environment.glow_enabled = Settings.look(&"bloom")
	environment.fog_enabled = hazy and Settings.look(&"haze")
	environment.volumetric_fog_enabled = _vapour and Settings.look(&"haze") \
			and Settings.quality == Settings.HIGH
	if lamp != null:
		lamp.shadow_enabled = Settings.look(&"shadows")
		var low: bool = Settings.quality == Settings.LOW
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if low \
				else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		lamp.directional_shadow_max_distance = minf(_shadow_reach, LOW_SHADOW_REACH) if low \
				else _shadow_reach
	RenderingServer.global_shader_parameter_set(&"brushwork",
			1.0 if Settings.look(&"brushwork") else 0.0)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Remembers the authored haze and shadow reach, takes the graphics toggles on every settings
# change and once now, then lays the vignette.
func _ready() -> void:
	_vapour = environment != null and environment.volumetric_fog_enabled
	_shadow_reach = lamp.directional_shadow_max_distance if lamp != null else 0.0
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
