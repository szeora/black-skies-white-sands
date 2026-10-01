class_name Projectile
extends Node3D

# What a ranged action looses at its target: a bright bolt in the action's colour that flies from
# the actor's chest to the target's over a set time, on a low arc, trailing sparks, and bursts
# where it lands. A placeholder for the real effects: a glowing sphere, a trail of smaller ones and
# a burst of them, all one unshaded colour bright enough to bloom. It flies on its own clock and
# tells nobody when it arrives: the runner lands the action at the same moment by its own count, so
# nothing here ever decides what happens in the fight.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SIZE: float = 0.16
const GLOW: float = 2.0
const ARC_SHARE: float = 0.08
const TRAIL_AMOUNT: int = 24
const TRAIL_TIME: float = 0.3
const TRAIL_SIZE: float = 0.07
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
var _trail: CPUParticles3D = null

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

# Builds the bolt and its trail and puts it where it leaves from.
func _ready() -> void:
	var paint: StandardMaterial3D = _paint()
	_core = MeshInstance3D.new()
	_core.mesh = _ball(SIZE, paint)
	_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_core)
	_trail = CPUParticles3D.new()
	_trail.mesh = _ball(TRAIL_SIZE, paint)
	_trail.amount = TRAIL_AMOUNT
	_trail.lifetime = TRAIL_TIME
	_trail.local_coords = false
	_trail.gravity = Vector3.ZERO
	_trail.spread = 180.0
	_trail.initial_velocity_min = 0.2
	_trail.initial_velocity_max = 0.6
	_trail.scale_amount_curve = _fading()
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trail)
	global_position = from
	pass

# Flies the bolt along its arc, bursts it where it lands, and frees it once the burst is out.
func _process(delta: float) -> void:
	_clock += delta
	if _landed:
		if _clock >= flight + BURST_TIME + TRAIL_TIME:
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

# The bolt arriving: the core goes, the trail stops, and a burst of sparks flies out.
func _land() -> void:
	_landed = true
	_core.hide()
	_trail.emitting = false
	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.mesh = _ball(TRAIL_SIZE, _paint())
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

# A curve that shrinks a spark to nothing over its life.
func _fading() -> Curve:
	var fade: Curve = Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	return fade
