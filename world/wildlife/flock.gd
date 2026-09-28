class_name Flock
extends Node3D

# A few flyers of one kind wheeling together over the land: each circles the flock's middle at a
# height of its own, the middle drifting slowly across the map, so a flock crosses the sky and is
# gone. The flyers are placeholder silhouettes built here, a gull's and a bat's, whose wings beat
# in the shader (assets/shaders/flap.gdshader); against the night sky a silhouette is all that
# reads. Wildlife stocks the flocks and lets them go.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FLAP: Shader = preload("res://assets/shaders/flap.gdshader")
const WING_SPAN: float = 0.48
const GULL_BEAT: float = 5.0
const BAT_BEAT: float = 11.0
const CIRCLE_LEAST: float = 6.0
const CIRCLE_MOST: float = 14.0
const SPEED: float = 7.0
const DRIFT: float = 2.5
const RISE: float = 3.0
const BOB: float = 0.6

# -------------------------------------------------------------------------------------------------

var drift: Vector3 = Vector3.ZERO
var terrain: Terrain = null

var _flyers: Array[Node3D] = []
var _rings: PackedVector3Array = PackedVector3Array()
var _clock: float = 0.0

static var _shapes: Dictionary[int, ArrayMesh] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Fills the flock with `count` flyers of one shape (a bat's, or else a gull's), in a tint, each on
# a circle of its own at a height over the ground, beating its wings at a time of its own.
func gather(bat: bool, count: int, tint: Color, height: float,
		rolls: RandomNumberGenerator) -> void:
	drift = Vector3.FORWARD.rotated(Vector3.UP, rolls.randf_range(0.0, TAU)) * DRIFT
	var shape: ArrayMesh = Flock.silhouette(bat)
	for index: int in range(count):
		var flyer: MeshInstance3D = MeshInstance3D.new()
		flyer.name = "Flyer%d" % index
		flyer.mesh = shape
		flyer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint: ShaderMaterial = ShaderMaterial.new()
		paint.shader = FLAP
		paint.set_shader_parameter(&"tint", tint)
		paint.set_shader_parameter(&"span", WING_SPAN)
		paint.set_shader_parameter(&"beat", BAT_BEAT if bat else GULL_BEAT)
		paint.set_shader_parameter(&"glide_share", 0.0 if bat else 0.45)
		flyer.material_override = paint
		flyer.set_instance_shader_parameter(&"phase", rolls.randf())
		add_child(flyer)
		_flyers.append(flyer)
		_rings.append(Vector3(rolls.randf_range(CIRCLE_LEAST, CIRCLE_MOST),
				rolls.randf_range(0.0, TAU), height + rolls.randf_range(-RISE, RISE)))
	pass

# A flyer's silhouette, facing -z with its wings along x, built once for each shape: a gull's
# long swept wings and wedge of a tail, or a bat's broad wings scalloped along their trailing
# edge; seen from below at night, the shape is all there is to see.
static func silhouette(bat: bool) -> ArrayMesh:
	var key: int = 1 if bat else 0
	if _shapes.has(key):
		return _shapes[key]
	var points: PackedVector3Array = PackedVector3Array()
	var body: Array[Vector3] = [Vector3(0.0, 0.0, -0.22), Vector3(0.05, 0.02, 0.0),
			Vector3(0.0, 0.0, 0.2), Vector3(-0.05, 0.02, 0.0)]
	points.append_array([body[0], body[1], body[3], body[1], body[2], body[3]])
	var wing: Array[Vector3] = [Vector3(0.04, 0.0, -0.08), Vector3(0.24, 0.04, -0.06),
			Vector3(0.48, 0.0, 0.06), Vector3(0.22, 0.0, 0.06), Vector3(0.04, 0.0, 0.08)]
	if bat:
		wing = [Vector3(0.04, 0.0, -0.06), Vector3(0.22, 0.03, -0.12),
				Vector3(0.42, 0.0, -0.04), Vector3(0.3, 0.0, 0.06), Vector3(0.2, 0.0, 0.02),
				Vector3(0.12, 0.0, 0.1), Vector3(0.04, 0.0, 0.06)]
	for side: float in [1.0, -1.0]:
		for index: int in range(1, wing.size() - 1):
			points.append_array([wing[0] * Vector3(side, 1.0, 1.0),
					wing[index] * Vector3(side, 1.0, 1.0),
					wing[index + 1] * Vector3(side, 1.0, 1.0)])
	if not bat:
		points.append_array([Vector3(0.0, 0.0, 0.16), Vector3(0.07, 0.0, 0.3),
				Vector3(-0.07, 0.0, 0.3)])
	var shape: ArrayMesh = ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(points.size())
	normals.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL] = normals
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_shapes[key] = shape
	return shape

# =================================================================================================
# HOOKS
# =================================================================================================

# Drifts the flock's middle and wheels every flyer round it, facing the way it flies.
func _process(delta: float) -> void:
	_clock += delta
	global_position += drift * delta
	var ground: float = terrain.height_at(global_position.x, global_position.z) \
			if terrain != null else 0.0
	for index: int in range(_flyers.size()):
		var ring: Vector3 = _rings[index]
		var turn: float = ring.y + _clock * SPEED / ring.x
		var spot: Vector3 = global_position + Vector3(cos(turn), 0.0, sin(turn)) * ring.x
		spot.y = maxf(global_position.y, ground) + ring.z + sin(_clock * 1.3 + ring.y) * BOB
		var flyer: Node3D = _flyers[index]
		var way: Vector3 = Vector3(-sin(turn), 0.0, cos(turn))
		flyer.global_position = spot
		flyer.rotation.y = atan2(-way.x, -way.z)
	pass
