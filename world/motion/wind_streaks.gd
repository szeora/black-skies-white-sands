class_name WindStreaks
extends CPUParticles3D

# The wind past a walker at speed: thin streaks in the air ahead of it that it rushes through,
# while it goes faster than a run (a dash, a slide, a jump out of either, a lunge) or falls
# fast. They are left where they are made, lying along the
# way it goes, so its own speed is what draws them out; in the ink of a line over the world
# (wind_streak.gdshader). A child of the walker, it reads the walker's velocity itself. A look
# of Roberto's to restyle: placeholder numbers.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: Shader = preload("res://assets/shaders/wind_streak.gdshader")
const FROM: float = 11.0
const FALL_FROM: float = 14.0
const STREAKS: int = 24
const LIFE: float = 0.25
const LONG: float = 1.5
const THIN: float = 0.015
const AHEAD: float = 2.5
const ROOM: Vector3 = Vector3(1.75, 1.0, 1.0)
const HIGH: float = 1.0
const DRIFT: float = 0.5
const MOST_ALPHA: float = 0.6

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the streak (a thin bar lying along its way), its ink and its fading, and starts still.
func _ready() -> void:
	var bar: BoxMesh = BoxMesh.new()
	bar.size = Vector3(THIN, LONG, THIN)
	var ink: ShaderMaterial = ShaderMaterial.new()
	ink.shader = SHADER
	bar.material = ink
	mesh = bar
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	fade.add_point(0.3, Color(1.0, 1.0, 1.0, MOST_ALPHA))
	color_ramp = fade
	amount = STREAKS
	lifetime = LIFE
	local_coords = false
	emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	emission_box_extents = ROOM
	particle_flag_align_y = true
	spread = 0.0
	gravity = Vector3.ZERO
	initial_velocity_min = DRIFT
	initial_velocity_max = DRIFT
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emitting = false
	pass

# Blows while the walker goes fast enough, from just ahead of it along the way it goes.
func _physics_process(_delta: float) -> void:
	var body: CharacterBody3D = get_parent() as CharacterBody3D
	if body == null:
		return
	var level: float = Walker.flat(body.velocity).length()
	var fast: bool = level >= FROM or absf(body.velocity.y) >= FALL_FROM
	if fast != emitting:
		emitting = fast
	if not fast:
		return
	var way: Vector3 = body.velocity.normalized()
	global_position = body.global_position + Vector3.UP * HIGH + way * AHEAD
	direction = global_basis.inverse() * way
	pass
