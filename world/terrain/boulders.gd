class_name Boulders
extends Node3D

# Boulders fallen from the rock formations: many small stones and a few big blocks lying on the
# talus at each formation's foot and thinning out onto the sand round it, where the ground map says
# rock is near. Each is one of a handful of shapes made at load the way a stone breaks (a lumpy
# ball cut flat by a few fracture planes, its faces left sharp), turned, tipped and sized by a
# seeded luck, and set down into the ground so none floats. Small ones are drawn as one MultiMesh
# a shape; big ones stand as bodies of their own, solid on the World layer (a walker goes round
# them, and a fight staged over one hides it like any prop). All are drawn with the formations'
# own stone (assets/shaders/rock.gdshader).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: Shader = preload("res://assets/shaders/rock.gdshader")
const SHAPES: int = 6
const CUTS_LEAST: int = 3
const CUTS_MOST: int = 6
const STRIDE: int = 6
const SEED: int = 4411
const NEAR_FROM: float = 0.12
const NEAR_FULL: float = 0.6
const ON_ROCK: float = 0.85
const PER_CELL: float = 2.2
const SMALLEST: float = 0.18
const BIGGEST: float = 2.4
const SOLID_FROM: float = 0.9
const SUNK: float = 0.3

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var density: float = 1.0

var stones: int = 0
var blocks: int = 0
var spots: PackedVector4Array = PackedVector4Array()

var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()

# =================================================================================================
# METHODS
# =================================================================================================

# A material of the formations' stone for rock standing on the ground as meshes, carrying
# whatever rock the ground's own material was tuned to, so a boulder stays the stone of the cliffs
# round it; `facets` is how far its joints tilt its faces.
static func stone_paint(ground: ShaderMaterial, facets: float) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"facet_share", facets)
	if ground == null:
		return paint
	for uniform: Dictionary in SHADER.get_shader_uniform_list():
		var key: StringName = StringName(uniform["name"])
		var tuned: Variant = ground.get_shader_parameter(key)
		if str(key).begins_with("rock_") and tuned != null:
			paint.set_shader_parameter(key, tuned)
	return paint

# =================================================================================================
# HOOKS
# =================================================================================================

# Scatters the boulders once the whole scene is ready.
func _ready() -> void:
	if terrain == null or terrain.ground_map == null:
		return
	_scatter.call_deferred()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Makes the shapes, then walks the ground map every few pixels and lays boulders near rock.
func _scatter() -> void:
	var map: Image = terrain.ground_map.get_image()
	if map == null:
		return
	if map.is_compressed():
		map.decompress()
	_rolls.seed = SEED
	var paint: ShaderMaterial = stone_paint(terrain.paint, 0.8)
	var shapes: Array[ArrayMesh] = []
	for index: int in range(SHAPES):
		shapes.append(_stone_mesh(index))
	var small: Array[PackedFloat32Array] = []
	for index: int in range(SHAPES):
		small.append(PackedFloat32Array())
	var coarse: Image = map.duplicate() as Image
	coarse.resize(map.get_width() / STRIDE, map.get_height() / STRIDE, Image.INTERPOLATE_BILINEAR)
	var corner: Vector2 = terrain.extent().position
	var cell: float = terrain.pixel_size * float(STRIDE)
	for down: int in range(coarse.get_height()):
		for across: int in range(coarse.get_width()):
			var near: float = coarse.get_pixel(across, down).r
			if near < NEAR_FROM or near > ON_ROCK:
				continue
			var chance: float = smoothstep(NEAR_FROM, NEAR_FULL, near) * PER_CELL * density
			var count: int = floori(chance + _rolls.randf())
			for index: int in range(count):
				var at: Vector2 = corner + (Vector2(across, down) + Vector2(_rolls.randf(),
						_rolls.randf())) * cell
				if WaterBody.deepest_at(get_tree(), at.x, at.y).y > -0.1:
					continue
				var size: float = lerpf(SMALLEST, BIGGEST, pow(_rolls.randf(), 3.5))
				var shape: int = _rolls.randi_range(0, SHAPES - 1)
				var laid: Transform3D = _laid_at(at, size)
				spots.append(Vector4(laid.origin.x, laid.origin.y, laid.origin.z, size))
				if size >= SOLID_FROM:
					_stand_block(shapes[shape], paint, laid, size)
				else:
					small[shape].append_array(_row_of(laid))
					stones += 1
	for index: int in range(SHAPES):
		if small[index].is_empty():
			continue
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = shapes[index]
		many.instance_count = small[index].size() / 12
		many.buffer = small[index]
		var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
		shown.name = "Stones%d" % index
		shown.multimesh = many
		shown.material_override = paint
		add_child(shown)
	pass

# Where one boulder lies: on the ground under a spot, turned and tipped by luck, stretched a
# little, and sunk into the sand by part of its size so it rests rather than perches.
func _laid_at(at: Vector2, size: float) -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, _rolls.randf_range(0.0, TAU))
	turn = turn * Basis(Vector3.RIGHT, _rolls.randf_range(-0.35, 0.35))
	var stretch: Vector3 = Vector3(_rolls.randf_range(0.8, 1.3), _rolls.randf_range(0.55, 0.9),
			_rolls.randf_range(0.8, 1.3)) * size
	var ground: float = terrain.height_at(at.x, at.y)
	return Transform3D(turn.scaled(stretch), Vector3(at.x, ground + size * (0.5 - SUNK), at.y))

# One transform as a MultiMesh row: a 3 × 4 matrix, row by row.
func _row_of(laid: Transform3D) -> PackedFloat32Array:
	var shape: Basis = laid.basis
	return PackedFloat32Array([shape.x.x, shape.y.x, shape.z.x, laid.origin.x,
			shape.x.y, shape.y.y, shape.z.y, laid.origin.y,
			shape.x.z, shape.y.z, shape.z.z, laid.origin.z])

# A big boulder, standing as a body of its own on the World layer so walkers go round it.
func _stand_block(shape: ArrayMesh, paint: ShaderMaterial, laid: Transform3D,
		size: float) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Block%d" % blocks
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	var hull: CollisionShape3D = CollisionShape3D.new()
	var ball: SphereShape3D = SphereShape3D.new()
	ball.radius = size * 0.42
	hull.shape = ball
	body.add_child(hull)
	var seen: MeshInstance3D = MeshInstance3D.new()
	seen.mesh = shape
	seen.material_override = paint
	seen.transform = Transform3D(laid.basis, Vector3.ZERO)
	body.add_child(seen)
	add_child(body)
	body.global_position = laid.origin
	blocks += 1
	pass

# One stone shape, a metre across: a ball made lumpy by noise, then cut flat by a few fracture
# planes the way stone splits, every face left flat and sharp-edged.
func _stone_mesh(index: int) -> ArrayMesh:
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = SEED + index * 17
	var lumps: FastNoiseLite = FastNoiseLite.new()
	lumps.seed = SEED + index
	lumps.frequency = 1.4
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 18
	ball.rings = 10
	var arrays: Array = ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var cuts: Array[Plane] = []
	for cut: int in range(luck.randi_range(CUTS_LEAST, CUTS_MOST)):
		var way: Vector3 = Vector3(luck.randf_range(-1.0, 1.0), luck.randf_range(-0.6, 1.0),
				luck.randf_range(-1.0, 1.0)).normalized()
		cuts.append(Plane(way, luck.randf_range(0.28, 0.42)))
	for point: int in range(points.size()):
		var spot: Vector3 = points[point]
		spot *= 1.0 + lumps.get_noise_3dv(spot * 2.0) * 0.18
		for plane: Plane in cuts:
			var past: float = plane.distance_to(spot)
			if past > 0.0:
				spot -= plane.normal * past
		points[point] = spot
	var build: SurfaceTool = SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: int in order:
		build.add_vertex(points[corner])
	build.generate_normals()
	return build.commit()
