class_name GameEnvironment
extends WorldEnvironment

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VIGNETTE_SHADER: Shader = preload("res://assets/shaders/vignette.gdshader")
const VIGNETTE_LAYER: int = -1
const AUTHORED_HAZE: StringName = &"authored_haze"
const SHADOW_SPLITS: Array[int] = [DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS]
const SHADOW_REACH: Array[float] = [0.0, 0.75, 1.0, 1.0, 1.5]
const SHADOW_ATLAS: Array[int] = [2048, 2048, 4096, 4096, 8192]
const SHADOW_FILTERS: Array[int] = [RenderingServer.SHADOW_QUALITY_HARD,
		RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM,
		RenderingServer.SHADOW_QUALITY_SOFT_HIGH]
const OCCLUSION: Array[int] = [RenderingServer.ENV_SSAO_QUALITY_VERY_LOW,
		RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM,
		RenderingServer.ENV_SSAO_QUALITY_HIGH]
const INDIRECT: Array[int] = [RenderingServer.ENV_SSIL_QUALITY_VERY_LOW,
		RenderingServer.ENV_SSIL_QUALITY_LOW, RenderingServer.ENV_SSIL_QUALITY_MEDIUM,
		RenderingServer.ENV_SSIL_QUALITY_HIGH]
const FULL_SIZE: int = 3
const ADAPTIVE_TARGET: float = 0.5
const OCCLUSION_BLUR: int = 2
const INDIRECT_BLUR: int = 4
const FADE_FROM: float = 50.0
const FADE_TO: float = 300.0
const BOUNCE: float = 1.0
const BOUNCE_CASCADES: int = 4
const BOUNCE_REACH: float = 200.0
const SHADE_FROM: float = 0.75
const SHADE_FULL: float = 0.95
const CONTACT_SHADOWS: String = "rendering/lights_and_shadows/contact_shadow/enabled"
const CONTACT_LENGTH: String = "rendering/lights_and_shadows/contact_shadow/shadow_length"
const EFFECT_LIFT: StringName = &"effect_lift"

# -------------------------------------------------------------------------------------------------

@export var lamp: DirectionalLight3D = null
@export var hazy: bool = true
@export var vignette: float = 0.3
@export var vignette_tint: Color = Color(0.02, 0.01, 0.04)

# -------------------------------------------------------------------------------------------------

var shade: CanvasLayer = null

static var _sky_time: float = 0.0
static var _sky_frame: int = -1

var _vapour: bool = false
var _shadow_reach: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Pushes the player's graphics options (`Graphics.OPTIONS`) into the environment, the moon and
# the renderer: the glow, the haze of distance and the moonlight caught in the air; light
# bounced off the world (SDFGI: the moon off the white sand into what stands on it), between
# near things on screen (SSIL) and off what is glossy (SSR), each at the cost its choice asks;
# the moon's shadows; and the brushwork.
func apply_settings() -> void:
	if environment == null:
		return
	var haze: int = Settings.option(&"haze")
	var bounce: int = Settings.option(&"global_light")
	environment.glow_enabled = Settings.option(&"bloom") > 0
	environment.fog_enabled = hazy and haze >= Graphics.Haze.DISTANCE
	environment.volumetric_fog_enabled = _vapour and haze == Graphics.Haze.VOLUMETRIC
	environment.sdfgi_enabled = bounce > 0
	environment.sdfgi_use_occlusion = true
	environment.sdfgi_cascades = BOUNCE_CASCADES
	environment.sdfgi_max_distance = BOUNCE_REACH
	environment.sdfgi_energy = BOUNCE
	environment.volumetric_fog_gi_inject = 1.0 if bounce > 0 else 0.0
	RenderingServer.gi_set_use_half_resolution(bounce == 1)
	_apply_screen_light()
	_apply_shadows()
	RenderingServer.global_shader_parameter_set(&"brushwork",
			float(Settings.option(&"brushwork")))
	pass

# Carries the sky's clock (the global `sky_clock`, night_sky.gdshader) on by a frame's time, once a
# frame however many skies ask, and holds it while the interface is held still (Widgets.still).
# The sky drifts on it rather than on its shader's TIME, which wraps every hour and would have the
# engine bake the sky's radiance anew every frame.
static func turn_sky_clock(delta: float) -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _sky_frame:
		return
	_sky_frame = frame
	if not Widgets.still:
		_sky_time += delta
	RenderingServer.global_shader_parameter_set(&"sky_clock", _sky_time)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Remembers the authored haze and shadow reach, takes the graphics toggles on every settings
# change and once now, lays the vignette, and tells every shader the way the moonlight comes
# from (`moon_way`) and what an effect's unlit colours are raised by to show as painted under
# this environment's exposure (`effect_lift`). The haze is remembered on the environment itself:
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
	if lamp != null:
		RenderingServer.global_shader_parameter_set(&"moon_way", lamp.global_basis.z)
	if environment != null:
		RenderingServer.global_shader_parameter_set(EFFECT_LIFT,
				1.0 / maxf(environment.tonemap_exposure, 0.01))
	pass

# Carries the sky's clock on.
func _process(delta: float) -> void:
	GameEnvironment.turn_sky_clock(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Sets the three effects worked out from what is on screen, each at the quality its option asks:
# the ambient occlusion and the indirect light at half the picture's size below High, the
# reflections at half size at Low. Medium is what the engine does unasked.
func _apply_screen_light() -> void:
	var creases: int = Settings.option(&"ambient_occlusion")
	var near: int = Settings.option(&"indirect_light")
	var mirrored: int = Settings.option(&"reflections")
	environment.ssao_enabled = creases > 0
	environment.ssil_enabled = near > 0
	environment.ssr_enabled = mirrored > 0
	RenderingServer.environment_set_ssao_quality(
			OCCLUSION[creases] as RenderingServer.EnvironmentSSAOQuality, creases < FULL_SIZE,
			ADAPTIVE_TARGET, OCCLUSION_BLUR, FADE_FROM, FADE_TO)
	RenderingServer.environment_set_ssil_quality(
			INDIRECT[near] as RenderingServer.EnvironmentSSILQuality, near < FULL_SIZE,
			ADAPTIVE_TARGET, INDIRECT_BLUR, FADE_FROM, FADE_TO)
	RenderingServer.environment_set_ssr_half_size(mirrored <= 1)
	pass

# Sets the moon's shadows as their option asks: how many cascades, over how much of the reach
# the scene was authored with, on how large a map, and how soft their edge is filtered; where
# the baked shadows take over from them (`moon_shade_from`, moon_shade.gdshaderinc), from the
# start with them off; and its contact shadows (`_apply_contact_shadows()`).
func _apply_shadows() -> void:
	var soft: int = Settings.option(&"shadow_filter")
	RenderingServer.directional_soft_shadow_filter_set_quality(
			SHADOW_FILTERS[soft] as RenderingServer.ShadowQuality)
	var cast: int = Settings.option(&"shadows") if lamp != null else 0
	_apply_contact_shadows(cast > 0)
	if lamp == null:
		return
	lamp.shadow_enabled = cast > 0
	lamp.directional_shadow_mode = SHADOW_SPLITS[cast] as DirectionalLight3D.ShadowMode
	lamp.directional_shadow_max_distance = maxf(_shadow_reach * SHADOW_REACH[cast], 1.0)
	RenderingServer.directional_shadow_atlas_set_size(SHADOW_ATLAS[cast], true)
	var drawn: float = lamp.directional_shadow_max_distance if cast > 0 else 0.0
	RenderingServer.global_shader_parameter_set(&"moon_shade_from",
			Vector2(drawn * SHADE_FROM, maxf(drawn * SHADE_FULL, 0.01)))
	pass

# Switches the renderer's screen-space contact shadows (Godot 4.8) and how far they reach, as
# their option asks and only while the moon casts shadows, which they need. It is a project
# setting the renderer reads every frame, so it switches here at once; while it is off, the
# normal pass it would ask for is not drawn, which is what keeps it free at Low.
func _apply_contact_shadows(cast: bool) -> void:
	var touch: int = Settings.option(&"contact_shadows")
	ProjectSettings.set_setting(CONTACT_SHADOWS, cast and touch > 0)
	ProjectSettings.set_setting(CONTACT_LENGTH, maxi(touch - 1, 0))
	pass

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
