class_name HazardVfx
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUND_SHADER: Shader = preload("res://assets/shaders/hazard_ground.gdshader")
const SPARK_SHADER: Shader = preload("res://assets/shaders/spark.gdshader")
const FLAME_SHADER: Shader = preload("res://assets/shaders/flame.gdshader")
const PILLAR_SHADER: Shader = preload("res://assets/shaders/pillar.gdshader")

const GROUND_LIFT: float = 0.06
const FADE_TIME: float = 0.6
const SPARK_SIZE: float = 0.4
const FLAME_SIZE: Vector2 = Vector2(0.5, 1.1)
const LAMP_LIFT: float = 1.6
const LAMP_REACH: float = 7.0
const FLICKER_RATE: float = 9.0
const FLICKER_DEPTH: float = 0.22
const FOG_HIGH: float = 3.2
const PILLAR_HIGH: float = 6.0
const MOTE_SHARE: float = 0.35

# -------------------------------------------------------------------------------------------------

var span: Vector2 = Vector2(8.0, 8.0)
var sheet: Mesh = null
var hazard: Hazard = null

var _ground: MeshInstance3D = null
var _paint: ShaderMaterial = null
var _motes: GPUParticles3D = null
var _embers: GPUParticles3D = null
var _lamp: OmniLight3D = null
var _haze: FogVolume = null
var _pillar: MeshInstance3D = null
var _clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# One hazard effect sized to an area, ready to be added under it, its scorch laid on a sheet
# the area has draped over its own ground (a flat plane when there is none).
static func of(size: Vector2, ground: Mesh = null) -> HazardVfx:
	var made: HazardVfx = HazardVfx.new()
	made.name = "Blight"
	made.span = size
	made.sheet = ground
	return made

# Dresses the effect for a hazard — ground, motes, embers, light, fog, pillar — and raises it.
func show_hazard(what: Hazard) -> void:
	hazard = what
	if what == null:
		fade_out()
		return
	if _paint == null:
		return
	_paint.set_shader_parameter(&"look", what.look)
	_paint.set_shader_parameter(&"tint", what.vfx_tint)
	_paint.set_shader_parameter(&"deep_tint", what.vfx_deep)
	_paint.set_shader_parameter(&"strength", what.vfx_strength * MOTE_SHARE)
	_paint.set_shader_parameter(&"speed", what.vfx_speed)
	_paint.set_shader_parameter(&"grain", what.vfx_grain)
	_dress_body(what)
	_dress_lamp(what)
	_dress_haze(what)
	_dress_pillar(what)
	rise()
	pass

# Grows the effect up out of the ground.
func rise() -> void:
	scale = Vector3(1.0, 0.01, 1.0)
	var grow: Tween = create_tween()
	grow.tween_property(self, "scale", Vector3.ONE, FADE_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	pass

# Stops the particles, sinks the effect back into the ground and frees it.
func fade_out() -> void:
	if _motes != null:
		_motes.emitting = false
	if _embers != null:
		_embers.emitting = false
	var sink: Tween = create_tween()
	sink.tween_property(self, "scale", Vector3(1.0, 0.01, 1.0), FADE_TIME)
	sink.tween_callback(queue_free)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the scorched ground plate and the two particle spawners.
func _ready() -> void:
	if sheet == null:
		var plane: PlaneMesh = PlaneMesh.new()
		plane.size = span
		sheet = plane
	_paint = ShaderMaterial.new()
	_paint.shader = GROUND_SHADER
	_paint.set_shader_parameter(&"span", span)
	_ground = MeshInstance3D.new()
	_ground.name = "Scorch"
	_ground.mesh = sheet
	_ground.material_override = _paint
	_ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ground.position = Vector3(0.0, GROUND_LIFT, 0.0)
	add_child(_ground)
	_motes = _spawner("Body")
	_embers = _spawner("Embers")
	if hazard != null:
		show_hazard(hazard)
	pass

# Flickers the hazard's light on two beats, so it never pulses evenly.
func _process(delta: float) -> void:
	if _lamp == null or hazard == null:
		return
	_clock += delta * FLICKER_RATE
	var beat: float = sin(_clock) * 0.6 + sin(_clock * 1.7) * 0.4
	_lamp.light_energy = hazard.vfx_light * (1.0 + beat * FLICKER_DEPTH)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One particle spawner named and sized to the area.
func _spawner(called: String) -> GPUParticles3D:
	var made: GPUParticles3D = GPUParticles3D.new()
	made.name = called
	made.local_coords = false
	made.visibility_aabb = AABB(Vector3(-span.x * 0.5, -0.5, -span.y * 0.5),
			Vector3(span.x, PILLAR_HIGH, span.y))
	made.emitting = false
	add_child(made)
	return made

# The main particle cloud: count, life, drift, spread and mesh, all off the hazard's exports.
func _dress_body(what: Hazard) -> void:
	var standing: bool = what.look == Hazard.Look.EMBER or what.look == Hazard.Look.THORNS
	var stuff: ParticleProcessMaterial = ParticleProcessMaterial.new()
	stuff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	stuff.emission_box_extents = Vector3(span.x * 0.5, 0.05, span.y * 0.5)
	stuff.direction = Vector3(0.0, 1.0, 0.0)
	stuff.spread = what.vfx_spread
	stuff.initial_velocity_min = what.vfx_rise * 0.6
	stuff.initial_velocity_max = what.vfx_rise * 1.4
	stuff.gravity = Vector3(0.0, what.vfx_gravity, 0.0)
	stuff.damping_min = 0.1
	stuff.damping_max = 0.8
	stuff.scale_min = 0.5
	stuff.scale_max = 1.1
	stuff.velocity_pivot = Vector3.ZERO
	stuff.orbit_velocity_min = what.vfx_curl * 0.4
	stuff.orbit_velocity_max = what.vfx_curl
	stuff.turbulence_enabled = what.vfx_swirl > 0.0
	stuff.turbulence_noise_strength = what.vfx_swirl
	stuff.turbulence_noise_scale = 1.6
	stuff.turbulence_noise_speed = Vector3(0.4, 0.3, 0.4)
	stuff.color_ramp = _ramp(what)
	_motes.process_material = stuff
	_motes.draw_pass_1 = _flame_mesh(what) if standing else _spark_mesh()
	_motes.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY if standing \
			else GPUParticles3D.TRANSFORM_ALIGN_DISABLED
	_motes.amount = what.vfx_motes
	_motes.lifetime = what.vfx_life
	_motes.randomness = 0.4
	_motes.preprocess = what.vfx_life * 0.5
	_motes.emitting = what.vfx_motes > 0
	_dress_embers(what)
	pass

# The second, sparser particle layer, for the sparks over a fire.
func _dress_embers(what: Hazard) -> void:
	if what.vfx_embers <= 0:
		_embers.emitting = false
		return
	var stuff: ParticleProcessMaterial = ParticleProcessMaterial.new()
	stuff.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	stuff.emission_box_extents = Vector3(span.x * 0.5, 0.4, span.y * 0.5)
	stuff.direction = Vector3(0.0, 1.0, 0.0)
	stuff.spread = 25.0
	stuff.initial_velocity_min = what.vfx_rise
	stuff.initial_velocity_max = what.vfx_rise * 2.2
	stuff.gravity = Vector3(0.0, what.vfx_gravity * 0.5, 0.0)
	stuff.damping_min = 0.4
	stuff.damping_max = 1.6
	stuff.scale_min = 0.15
	stuff.scale_max = 0.4
	stuff.orbit_velocity_min = what.vfx_curl * 0.6
	stuff.orbit_velocity_max = what.vfx_curl * 1.6
	stuff.turbulence_enabled = true
	stuff.turbulence_noise_strength = maxf(what.vfx_swirl, 0.8)
	stuff.turbulence_noise_scale = 2.4
	stuff.color_ramp = _ramp(what)
	_embers.process_material = stuff
	_embers.draw_pass_1 = _spark_mesh()
	_embers.amount = what.vfx_embers
	_embers.lifetime = what.vfx_life * 1.6
	_embers.randomness = 0.5
	_embers.preprocess = what.vfx_life
	_embers.emitting = true
	pass

# The colour ramp a hazard's particles fade along.
func _ramp(what: Hazard) -> GradientTexture1D:
	var ramp: Gradient = Gradient.new()
	ramp.set_color(0, Color(what.vfx_tint, 0.0))
	ramp.set_color(1, Color(what.vfx_deep, 0.0))
	ramp.add_point(0.15, Color(what.vfx_tint, 1.0))
	ramp.add_point(0.6, Color(what.vfx_tint, 0.85))
	ramp.add_point(0.85, Color(what.vfx_deep, 0.35))
	var sheet: GradientTexture1D = GradientTexture1D.new()
	sheet.gradient = ramp
	return sheet

# The little quad an ember is drawn on.
func _spark_mesh() -> QuadMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * SPARK_SIZE
	var glaze: ShaderMaterial = ShaderMaterial.new()
	glaze.shader = SPARK_SHADER
	quad.material = glaze
	return quad

# The quad a flame mote is drawn on, sized by the hazard's reach.
func _flame_mesh(what: Hazard) -> QuadMesh:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = FLAME_SIZE * what.vfx_reach
	quad.center_offset = Vector3(0.0, FLAME_SIZE.y * what.vfx_reach * 0.5, 0.0)
	var glaze: ShaderMaterial = ShaderMaterial.new()
	glaze.shader = FLAME_SHADER
	glaze.set_shader_parameter(&"climb", what.vfx_speed * 1.4)
	glaze.set_shader_parameter(&"erosion", what.vfx_erosion)
	quad.material = glaze
	return quad

# Adds, tunes or removes the light a hazard casts.
func _dress_lamp(what: Hazard) -> void:
	if what.vfx_light <= 0.0:
		if _lamp != null:
			_lamp.queue_free()
			_lamp = null
		return
	if _lamp == null:
		_lamp = OmniLight3D.new()
		_lamp.name = "Lamp"
		_lamp.position = Vector3(0.0, LAMP_LIFT, 0.0)
		_lamp.shadow_enabled = false
		add_child(_lamp)
	_lamp.light_color = what.vfx_tint
	_lamp.light_energy = what.vfx_light
	_lamp.omni_range = maxf(span.x, span.y) * 0.5 + LAMP_REACH
	pass

# Adds, tunes or removes the fog volume, which only a shroud has.
func _dress_haze(what: Hazard) -> void:
	if what.look != Hazard.Look.SHROUD:
		if _haze != null:
			_haze.queue_free()
			_haze = null
		return
	if _haze == null:
		_haze = FogVolume.new()
		_haze.name = "Haze"
		_haze.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		add_child(_haze)
	_haze.size = Vector3(span.x - 0.4, FOG_HIGH, span.y - 0.4)
	_haze.position = Vector3(0.0, FOG_HIGH * 0.5, 0.0)
	var cloud: FogMaterial = FogMaterial.new()
	cloud.density = what.vfx_density
	cloud.albedo = what.vfx_tint
	cloud.emission = what.vfx_deep * what.vfx_light
	cloud.height_falloff = 0.4
	cloud.edge_fade = 0.3
	_haze.material = cloud
	pass

# Adds, tunes or removes the light shaft, which only a bloom has.
func _dress_pillar(what: Hazard) -> void:
	if what.look != Hazard.Look.BLOOM:
		if _pillar != null:
			_pillar.queue_free()
			_pillar = null
		return
	if _pillar == null:
		_pillar = MeshInstance3D.new()
		_pillar.name = "Pillar"
		_pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_pillar)
	var shaft: CylinderMesh = CylinderMesh.new()
	shaft.top_radius = minf(span.x, span.y) * 0.5
	shaft.bottom_radius = minf(span.x, span.y) * 0.45
	shaft.height = PILLAR_HIGH
	shaft.radial_segments = 24
	shaft.cap_top = false
	shaft.cap_bottom = false
	var glaze: ShaderMaterial = ShaderMaterial.new()
	glaze.shader = PILLAR_SHADER
	glaze.set_shader_parameter(&"tint", what.vfx_tint)
	glaze.set_shader_parameter(&"strength", what.vfx_strength * 0.18)
	glaze.set_shader_parameter(&"climb", what.vfx_speed * 0.5)
	shaft.material = glaze
	_pillar.mesh = shaft
	_pillar.position = Vector3(0.0, PILLAR_HIGH * 0.5, 0.0)
	pass
