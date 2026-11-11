class_name Projectile
extends Node3D

# What a ranged action looses at its target: a bright bolt in the action's colour that flies from
# the actor's chest to the target's over a set time, on a low arc, drawing a streak behind it, and
# bursts where it lands. A placeholder for the real effects: a glowing sphere, a ribbon tapering
# and fading off behind it (a Trail3D, Godot 4.8) and a burst of sparks, all one unshaded colour
# bright enough to bloom. It flies on its own clock and tells nobody when it arrives: the runner
# lands the action at the same moment by its own count, so nothing here ever decides what happens
# in the fight.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SIZE: float = 0.16
const GLOW: float = 2.0
const ARC_SHARE: float = 0.08
const TRAIL_SHADER: Shader = preload("res://assets/shaders/trail.gdshader")
const TRAIL_TIME: float = 0.125
const TRAIL_WIDTH: float = 0.12
const TRAIL_STEP: float = 0.1
const SPARK_SIZE: float = 0.07
const BURST_AMOUNT: int = 20
const BURST_TIME: float = 0.4
const BURST_SPEED: float = 4.0

# -------------------------------------------------------------------------------------------------

var from: Vector3 = Vector3.ZERO
var to: Vector3 = Vector3.ZERO
var flight: float = 0.5
var tint: Color = Color.WHITE

var _clock: float = 0.0
var _landed: bool = false
var _core: MeshInstance3D = null
var _trail: Trail3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# One bolt from a point to a point, over a time, in a colour; add it to the scene to let it fly.
static func loosed(start: Vector3, end: Vector3, time: float, colour: Color) -> Projectile:
	var made: Projectile = Projectile.new()
	made.from = start
	made.to = end
	made.flight = maxf(time, 0.05)
	made.tint = colour
	return made

# How far along its flight the bolt is, from 0 as it leaves to 1 as it lands.
func progress() -> float:
	return clampf(_clock / flight, 0.0, 1.0)

# Whether the bolt has reached its target.
func landed() -> bool:
	return _landed

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the bolt and its streak and puts it where it leaves from. It is moved every drawn
# frame, not on the physics tick, so it is drawn where it is rather than between two ticks.
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_core = MeshInstance3D.new()
	_core.mesh = _ball(SIZE, _paint())
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	global_position = from
	_trail = _streak()
	add_child(_trail)
	pass

# Flies the bolt along its arc, bursts it where it lands, and frees it once the burst is out.
func _process(delta: float) -> void:
	_clock += delta
	if _landed:
		if _clock >= flight + maxf(BURST_TIME, TRAIL_TIME):
			queue_free()
		return
	var share: float = progress()
	var lift: float = from.distance_to(to) * ARC_SHARE * sin(share * PI)
	global_position = from.lerp(to, share) + Vector3.UP * lift
	if share >= 1.0:
		_land()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The bolt arriving: the core goes, the streak stops growing and its tail runs in to where the
# bolt struck, and a burst of sparks flies out.
func _land() -> void:
	_landed = true
	_core.hide()
	_trail.emitting = false
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.mesh = _ball(SPARK_SIZE, _paint())
	burst.amount = BURST_AMOUNT
	burst.lifetime = BURST_TIME
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.local_coords = false
	burst.gravity = Vector3.ZERO
	burst.spread = 180.0
	burst.initial_velocity_min = BURST_SPEED * 0.5
	burst.initial_velocity_max = BURST_SPEED
	burst.scale_amount_curve = _fading()
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(burst)
	burst.emitting = true
	pass

# The ribbon the bolt draws behind it: a little narrower than the bolt at its head, tapering to
# nothing and fading out over the last `TRAIL_TIME` of its flight, in its colour and as bright.
func _streak() -> Trail3D:
	var streak: Trail3D = Trail3D.new()
	streak.lifetime = TRAIL_TIME
	streak.min_section_length = TRAIL_STEP
	streak.width = TRAIL_WIDTH
	streak.width_curve = _fading()
	streak.color = tint
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	streak.color_gradient = fade
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = TRAIL_SHADER
	paint.set_shader_parameter(&"glow", GLOW)
	streak.material_mode = Line3D.MATERIAL_MODE_CUSTOM
	streak.material = paint
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return streak

# The bolt's one material: its colour, unshaded and bright enough to bloom in the night.
func _paint() -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(tint.r * GLOW, tint.g * GLOW, tint.b * GLOW)
	return paint

# A small sphere in a material, for the bolt and for every spark.
func _ball(across: float, paint: StandardMaterial3D) -> SphereMesh:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = across * 0.5
	ball.height = across
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = paint
	return ball

# A curve that shrinks a spark to nothing over its life, and the streak to nothing along it.
func _fading() -> Curve:
	var fade: Curve = Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	return fade
