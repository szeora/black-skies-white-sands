class_name MotionTrail
extends MeshInstance3D

# The trail a walker leaves at speed, after Deadlock's dashes, which leave a bright streak
# behind the hero: a handful of thin streaks of light along the way it came over the last
# moments, set at different heights and a little to either side so they wrap the body, each a
# hair wide at the walker and thinning to nothing at its tail (two crossed strips each, so it
# shows from behind as from the side). They are laid while the walker goes faster than a run
# (a dash, a slide, a jump out of either) or falls fast, and fade out behind it once it slows.
# They are drawn by the effects' ribbon (effect_ribbon.gdshader), laid over the picture and
# not added to it, with a contrast tone at their rims, so they show on the white sand as on the
# night. A child of the walker that reads the walker's drawn position itself; a look of
# Roberto's to restyle.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FROM: float = 11.0
const FALL_FROM: float = 14.0
const LIFE: float = 0.3
const STEP: float = 0.25
const STREAKS: Array[Vector2] = [Vector2(-0.3, 0.4), Vector2(0.25, 0.65), Vector2(-0.2, 0.95),
		Vector2(0.3, 1.2), Vector2(-0.05, 1.45), Vector2(0.1, 0.25)]
const THICK: float = 0.06
const RIBBON: Shader = preload("res://assets/shaders/effects/effect_ribbon.gdshader")
const SHEET: Texture2D = preload("res://assets/textures/effects/noise.png")
const STRETCH: float = 0.25

# -------------------------------------------------------------------------------------------------

var _points: PackedVector3Array = PackedVector3Array()
var _ages: PackedFloat32Array = PackedFloat32Array()
var _ribbon: ImmediateMesh = ImmediateMesh.new()
var _blowing: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the walker goes fast enough for the trail to be laid right now.
func blowing() -> bool:
	return _blowing

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands in the world's own frame, not the walker's, and takes the effects' ribbon as its
# paint.
func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = RIBBON
	paint.set_shader_parameter(&"sheet", SHEET)
	paint.set_shader_parameter(&"main_tiling", Vector2(STRETCH, 1.0))
	paint.set_shader_parameter(&"streaks", 0.5)
	paint.set_shader_parameter(&"density", 4.0)
	paint.set_shader_parameter(&"heat", 0.75)
	paint.set_shader_parameter(&"cover", 0.75)
	paint.set_shader_parameter(&"glow", 0.5)
	material_override = paint
	mesh = _ribbon
	pass

# Ages the trail, lays a new point where the walker is drawn while it is fast, and draws the
# ribbons through what is left.
func _process(delta: float) -> void:
	var body: CharacterBody3D = get_parent() as CharacterBody3D
	if body == null:
		return
	for index: int in range(_ages.size() - 1, -1, -1):
		_ages[index] += delta
		if _ages[index] >= LIFE:
			_ages.remove_at(index)
			_points.remove_at(index)
	_blowing = Walker.flat(body.velocity).length() >= FROM \
			or absf(body.velocity.y) >= FALL_FROM
	var at: Vector3 = body.get_global_transform_interpolated().origin
	if _blowing and (_points.is_empty() or _points[_points.size() - 1].distance_to(at) >= STEP):
		_points.append(at)
		_ages.append(0.0)
	_ribbon.clear_surfaces()
	if _points.size() < 2:
		return
	for streak: Vector2 in STREAKS:
		_draw_streak(streak, true)
		_draw_streak(streak, false)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Draws one strip of a streak through the trail's points, at its height and to its side of
# the way gone: upright or flat, as thick as it is fresh, and as bright.
func _draw_streak(streak: Vector2, upright: bool) -> void:
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for index: int in range(_points.size()):
		var fresh: float = 1.0 - _ages[index] / LIFE
		var along: Vector3 = _points[mini(index + 1, _points.size() - 1)] \
				- _points[maxi(index - 1, 0)]
		var aside: Vector3 = along.cross(Vector3.UP)
		aside = aside.normalized() if aside.length() > 0.001 else Vector3.ZERO
		var middle: Vector3 = _points[index] + Vector3.UP * streak.y + aside * streak.x
		var half: Vector3 = (Vector3.UP if upright else aside) * THICK * fresh
		_ribbon.surface_set_color(Color(1.0, 1.0, 1.0, fresh))
		_ribbon.surface_set_uv(Vector2(float(index), 0.0))
		_ribbon.surface_add_vertex(middle - half)
		_ribbon.surface_set_color(Color(1.0, 1.0, 1.0, fresh))
		_ribbon.surface_set_uv(Vector2(float(index), 1.0))
		_ribbon.surface_add_vertex(middle + half)
	_ribbon.surface_end()
	pass
