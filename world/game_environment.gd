class_name GameEnvironment
extends WorldEnvironment

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIGNETTE_SHADER: Shader = preload("res://assets/shaders/vignette.gdshader")
const VIGNETTE_LAYER: int = -1
const LOW_SHADOW_REACH: float = 40.0
const AUTHORED_HAZE: StringName = &"authored_haze"
const ULTRA_SHADOW_REACH: float = 1.5
const SHADOW_ATLAS: Array[int] = [2048, 4096, 4096, 8192]
const BOUNCE: float = 1.0
const BOUNCE_CASCADES: int = 4
const BOUNCE_REACH: float = 200.0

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
# volumetric haze from High up, at Low the moon's shadows in two cascades over a shorter reach,
# at Ultra over a longer one on a larger map; and the engine's heaviest lighting where its looks
# are on — light bounced off the world (SDFGI: the moon off the white sand into what stands on
# it), light bounced between near things on screen (SSIL), and the world mirrored in what is
# glossy (SSR).
func apply_settings() -> void:
	if environment == null:
		return
	environment.ssao_enabled = Settings.look(&"ambient_occlusion")
	environment.glow_enabled = Settings.look(&"bloom")
	environment.fog_enabled = hazy and Settings.look(&"haze")
	environment.volumetric_fog_enabled = _vapour and Settings.look(&"haze") \
			and Settings.quality >= Settings.HIGH
	environment.sdfgi_enabled = Settings.look(&"global_light")
	environment.sdfgi_use_occlusion = true
	environment.sdfgi_cascades = BOUNCE_CASCADES
	environment.sdfgi_max_distance = BOUNCE_REACH
	environment.sdfgi_energy = BOUNCE
	environment.volumetric_fog_gi_inject = 1.0 if Settings.look(&"global_light") else 0.0
	environment.ssil_enabled = Settings.look(&"indirect_light")
	environment.ssr_enabled = Settings.look(&"reflections")
	if lamp != null:
		lamp.shadow_enabled = Settings.look(&"shadows")
		var low: bool = Settings.quality == Settings.LOW
		var ultra: bool = Settings.quality == Settings.ULTRA
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if low \
				else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		lamp.directional_shadow_max_distance = minf(_shadow_reach, LOW_SHADOW_REACH) if low \
				else _shadow_reach * (ULTRA_SHADOW_REACH if ultra else 1.0)
		RenderingServer.directional_shadow_atlas_set_size(SHADOW_ATLAS[Settings.quality], true)
	RenderingServer.global_shader_parameter_set(&"brushwork",
			1.0 if Settings.look(&"brushwork") else 0.0)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Remembers the authored haze and shadow reach, takes the graphics toggles on every settings
# change and once now, then lays the vignette. The haze is remembered on the environment itself:
# every scene that wears the night shares the one resource, and a scene loaded after a lower
# tier had switched its haze off would otherwise take that for what was authored.
func _ready() -> void:
	if environment != null and not environment.has_meta(AUTHORED_HAZE):
		environment.set_meta(AUTHORED_HAZE, environment.volumetric_fog_enabled)
	_vapour = environment != null and bool(environment.get_meta(AUTHORED_HAZE))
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
