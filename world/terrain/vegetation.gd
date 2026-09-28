class_name Vegetation
extends Node3D

# The plants of the island scattered once in patches (Flora): weed on the river's bed and seagrass
# on the sea's shallow shelf, which only the water can say where to stand (the grass on the land is
# GrassField's, laid round the camera; a land kind given here would scatter on the fertile banks
# the same way). Each grows where the ground it wants lies, as thick as the ground there allows,
# gathered into meadows by a slow noise so they join up with bare ground between them, and into
# clumps (swells of one noise) whose blades share a height, a lean and a tint. It is worked
# out once at load, seeded so the island grows the same every time, after every water has joined
# its group so the plants know where the water is.
#
# A patch is one instance of a mesh of a dozen blades; its blades are built and moved by the
# plant's shader (assets/shaders/grass.gdshader). Patches are drawn as one MultiMesh a 32 m chunk
# and a kind, twice: fine blades close to the camera and fewer, plainer ones further off, each
# fading into the other, so what lies off screen is never drawn and what lies far costs little.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: Shader = preload("res://assets/shaders/grass.gdshader")
const STRIDE: int = 4
const CHUNK: float = 32.0
const CLUMP_CELL: float = 1.6
const SEED: int = 7331
const SEGMENTS_NEAR: int = 3
const SEGMENTS_FAR: int = 1
const NEAR_TO: float = 42.0
const FAR_FROM: float = 36.0
const FAR_TO: float = 110.0
const FADE_OVER: float = 6.0
const FERTILE_FROM: float = 0.08
const BED_FROM: float = 0.6
const ROCK_FROM: float = 0.25

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var sea: WaterBody = null
@export var flora: Array[Flora] = []
@export var density: float = 1.0

var tufts: int = 0
var kinds: Dictionary[StringName, int] = {}
var roots: Dictionary[StringName, PackedVector3Array] = {}

var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var _meadows: FastNoiseLite = FastNoiseLite.new()

# =================================================================================================
# HOOKS
# =================================================================================================

# Grows the plants once the whole scene is ready, the waters they keep to or out of included.
func _ready() -> void:
	if terrain == null or terrain.ground_map == null:
		return
	_grow.call_deferred()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Reads the ground map every few pixels and grows every kind of plant where it belongs.
func _grow() -> void:
	var map: Image = terrain.ground_image()
	if map == null:
		return
	_rolls.seed = SEED
	_meadows.seed = SEED
	_meadows.frequency = 1.0
	_meadows.fractal_type = FastNoiseLite.FRACTAL_FBM
	for plant: Flora in flora:
		_grow_kind(plant, map)
	pass

# Grows one kind across the map: on each couple of metres of the ground it wants, as many
# patches as its density and the meadow there allow, each set down on the ground and given its
# clump's numbers.
func _grow_kind(plant: Flora, map: Image) -> void:
	var corner: Vector2 = terrain.extent().position
	var cell: float = terrain.pixel_size * float(STRIDE)
	var chunks: Dictionary[Vector2i, PackedFloat32Array] = {}
	var grown: int = 0
	roots[StringName(plant.display_name)] = PackedVector3Array()
	var bytes: PackedByteArray = map.get_data()
	var width: int = map.get_width()
	var heights: PackedFloat32Array = terrain.samples()
	var sea_level: float = sea.level - terrain.global_position.y if sea != null else 0.0
	var seabed: bool = plant.ground == Flora.Ground.SEABED
	for down: int in range(0, map.get_height(), STRIDE):
		for across: int in range(0, width, STRIDE):
			if seabed:
				var depth: float = sea_level - heights[down * terrain.columns + across]
				if depth < plant.shallowest - 0.5 or depth > plant.deepest + 0.5:
					continue
			var byte: int = (down * width + across) * 4
			if bytes[byte] > 64 or (plant.ground == Flora.Ground.RIVERBED
					and bytes[byte + 1] < 150) or (plant.ground == Flora.Ground.FERTILE
					and bytes[byte + 2] < 20):
				continue
			var here: Color = Color8(bytes[byte], bytes[byte + 1], bytes[byte + 2],
					bytes[byte + 3])
			var spot: Vector2 = corner + Vector2(across, down) * terrain.pixel_size
			var rich: float = _richness(plant, here, spot)
			if rich <= 0.0:
				continue
			var meadow: float = _meadows.get_noise_2dv(spot / plant.spread) * 0.5 + 0.5
			var thick: float = rich * smoothstep(0.2, 0.5, meadow + rich * 0.3)
			var count: int = floori(plant.density * cell * cell * thick * density
					+ _rolls.randf())
			for index: int in range(count):
				var at: Vector2 = spot + Vector2(_rolls.randf(), _rolls.randf()) * cell
				if not _suits(plant, at):
					continue
				var key: Vector2i = Vector2i((at / CHUNK).floor())
				if not chunks.has(key):
					chunks[key] = PackedFloat32Array()
				chunks[key].append_array(_patch_at(plant, at))
				grown += 1
	var near: ArrayMesh = _patch_mesh(plant, SEGMENTS_NEAR, plant.blades)
	var far: ArrayMesh = _patch_mesh(plant, SEGMENTS_FAR, maxi(floori(plant.blades * 0.5), 3))
	var near_paint: ShaderMaterial = _paint_for(plant)
	near_paint.set_shader_parameter(&"shown_between", Vector4(-1.0, 0.0, NEAR_TO - FADE_OVER,
			NEAR_TO))
	var far_paint: ShaderMaterial = _paint_for(plant)
	far_paint.set_shader_parameter(&"shown_between", Vector4(FAR_FROM, FAR_FROM + FADE_OVER,
			FAR_TO - FADE_OVER * 2.0, FAR_TO))
	far_paint.set_shader_parameter(&"dither_flipped", true)
	for key: Vector2i in chunks:
		_lay_chunk(plant, key, chunks[key], near, far, near_paint, far_paint)
	kinds[StringName(plant.display_name)] = grown
	tufts += grown
	pass

# How much of a kind a spot of the map would carry, 0 for none, read off the ground map (and the
# sea's depth for seagrass).
func _richness(plant: Flora, here: Color, spot: Vector2) -> float:
	match plant.ground:
		Flora.Ground.FERTILE:
			if here.b < FERTILE_FROM or here.r > ROCK_FROM:
				return 0.0
			return smoothstep(FERTILE_FROM, 0.6, here.b)
		Flora.Ground.RIVERBED:
			return smoothstep(BED_FROM, 1.0, here.g) if here.r < ROCK_FROM else 0.0
		Flora.Ground.SEABED:
			if sea == null or here.r > ROCK_FROM:
				return 0.0
			var depth: float = sea.depth_at(spot.x, spot.y)
			return smoothstep(plant.shallowest, plant.shallowest + 0.5, depth) \
					* (1.0 - smoothstep(plant.deepest - 1.0, plant.deepest, depth))
	return 0.0

# Whether one patch of a kind may stand at a spot: on its ground, and in water as deep as it wants
# or out of water altogether; seagrass asks only the sea, since asking every river's course costs
# a search along it.
func _suits(plant: Flora, at: Vector2) -> bool:
	var here: Color = terrain.laid_at(at.x, at.y)
	if here.r > ROCK_FROM:
		return false
	var water: float = sea.depth_at(at.x, at.y) \
			if plant.ground == Flora.Ground.SEABED and sea != null \
			else WaterBody.deepest_at(get_tree(), at.x, at.y).y
	match plant.ground:
		Flora.Ground.FERTILE:
			return here.b > FERTILE_FROM * 0.75 and water < -0.05
		Flora.Ground.RIVERBED:
			return here.g > BED_FROM and water > plant.shallowest and water < plant.deepest
	return water > plant.shallowest and water < plant.deepest

# One patch's twenty numbers for its chunk: its place, turn and size (a 3 × 4 transform), then
# its clump's height, lean along x and z, and tint. The lean is the clump's for grass, and the way
# the water carries the plant for weed and seagrass. The root is noted, by kind, for the probes,
# since a headless run keeps no MultiMesh data to read back.
func _patch_at(plant: Flora, at: Vector2) -> PackedFloat32Array:
	var ground: Vector3 = Vector3(at.x, terrain.height_at(at.x, at.y), at.y)
	roots[StringName(plant.display_name)].append(ground)
	var turn: float = _rolls.randf_range(0.0, TAU)
	var grown: float = _rolls.randf_range(0.85, 1.15)
	var clump: Vector4 = _clump_of(at)
	var carried: Vector2 = Vector2(clump.y, clump.z) * plant.lean
	if plant.motion != Flora.Motion.WIND:
		carried = _carried_way(plant, at)
	var frame: Basis = Basis(Vector3.UP, turn).scaled(Vector3.ONE * grown)
	var local: Vector3 = ground - _chunk_middle(Vector2i((at / CHUNK).floor()))
	return PackedFloat32Array([frame.x.x, frame.y.x, frame.z.x, local.x,
			frame.x.y, frame.y.y, frame.z.y, local.y,
			frame.x.z, frame.y.z, frame.z.z, local.z,
			1.0 + (clump.x - 0.5) * plant.height_swing * 2.0, carried.x, carried.y, clump.w])

# The clump a spot of the map belongs to, from two slow noises the way the grass field's shader
# works its clumps out: how tall its swell stands (0 to 1), which way its blades lean (out from
# the swell's crown, a unit on the map) and its tint (-1 to 1). A Voronoi of clump points cost
# every patch thirty-six hashes, which along a continent's coast took seconds at load.
func _clump_of(at: Vector2) -> Vector4:
	var spot: Vector2 = at / CLUMP_CELL
	var rise: float = _meadows.get_noise_2dv(spot + Vector2(7.7, 3.1))
	var step: float = 0.25
	var slope: Vector2 = Vector2(_meadows.get_noise_2dv(spot + Vector2(7.7 + step, 3.1)) - rise,
			_meadows.get_noise_2dv(spot + Vector2(7.7, 3.1 + step)) - rise)
	var out: Vector2 = -slope.normalized() if slope.length() > 0.0001 else Vector2.RIGHT
	return Vector4(rise * 0.5 + 0.5, out.x, out.y,
			_meadows.get_noise_2dv(spot * 1.4 + Vector2(-5.5, 2.2)))

# Which way the water carries a plant at a spot: downstream for the river's weed, out to sea for
# the shelf's seagrass, as a unit on the map.
func _carried_way(plant: Flora, at: Vector2) -> Vector2:
	if plant.motion == Flora.Motion.SWELL and sea != null:
		return sea.seaward_at(at.x, at.y)
	for node: Node in get_tree().get_nodes_in_group(WaterBody.GROUP):
		var river: River = node as River
		if river != null and river.covers(at.x, at.y):
			return river.downstream_at(at.x, at.y)
	return Vector2.RIGHT

# The middle of a chunk on the map, at height zero.
func _chunk_middle(key: Vector2i) -> Vector3:
	return Vector3((float(key.x) + 0.5) * CHUNK, 0.0, (float(key.y) + 0.5) * CHUNK)

# One chunk of one kind, drawn twice: its fine patches close to the camera and its plain ones
# further off, each dithering in and out by its own distance from the eye (never by blending,
# which would draw the plants after the water and hide every one under it); the chunk is dropped
# altogether once all of it lies out of range.
func _lay_chunk(plant: Flora, key: Vector2i, patches: PackedFloat32Array, near: ArrayMesh,
		far: ArrayMesh, near_paint: ShaderMaterial, far_paint: ShaderMaterial) -> void:
	var middle: Vector3 = _chunk_middle(key)
	for fine: bool in [true, false]:
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = near if fine else far
		@warning_ignore("integer_division")
		many.instance_count = patches.size() / 16
		many.buffer = patches
		var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
		shown.name = "%s_%d_%d_%s" % [plant.display_name, key.x, key.y, "Near" if fine else "Far"]
		shown.multimesh = many
		shown.material_override = near_paint if fine else far_paint
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.visibility_range_begin = 0.0 if fine else maxf(FAR_FROM - CHUNK, 0.0)
		shown.visibility_range_end = (NEAR_TO if fine else FAR_TO) + CHUNK
		add_child(shown)
		shown.global_position = middle
	pass

# The material a kind is drawn with: the plant shader, given the kind's look and motion.
func _paint_for(plant: Flora) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"root_tint", plant.root_tint)
	paint.set_shader_parameter(&"tip_tint", plant.tip_tint)
	paint.set_shader_parameter(&"dry_tint", plant.dry_tint)
	paint.set_shader_parameter(&"wild_root_tint", plant.wild_root_tint)
	paint.set_shader_parameter(&"wild_tip_tint", plant.wild_tip_tint)
	paint.set_shader_parameter(&"wild_dry_tint", plant.wild_dry_tint)
	paint.set_shader_parameter(&"blade_height", plant.height)
	paint.set_shader_parameter(&"blade_width", plant.width)
	paint.set_shader_parameter(&"sway", plant.sway)
	paint.set_shader_parameter(&"flutter", plant.flutter)
	paint.set_shader_parameter(&"motion", int(plant.motion))
	if sea != null:
		paint.set_shader_parameter(&"wave_period", sea.wave_period)
	return paint

# One patch of a kind: a dozen blades scattered over a small disc, each a strip of `segments`
# rows, running 0 at its root to 1 at its tip; each carries where it stands and which way it
# faces and how tall it is (CUSTOM0), and how wide, how far it leans and its luck (CUSTOM1), for
# the shader to build it from.
func _patch_mesh(plant: Flora, segments: int, blades: int) -> ArrayMesh:
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = SEED + segments
	var build: SurfaceTool = SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	build.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	build.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	for blade: int in range(blades):
		var place: Vector2 = Vector2.from_angle(luck.randf() * TAU) \
				* sqrt(luck.randf()) * plant.patch_reach
		var blade_shape: Color = Color(place.x, place.y, luck.randf() * TAU,
				luck.randf_range(1.0 - plant.height_swing, 1.0))
		var blade_look: Color = Color(luck.randf_range(0.7, 1.3),
				luck.randf_range(-plant.lean, plant.lean), 0.0, luck.randf())
		for row: int in range(segments):
			var low: float = float(row) / float(segments)
			var high: float = float(row + 1) / float(segments)
			var corners: Array[Vector2] = [Vector2(0.0, low), Vector2(1.0, low),
					Vector2(1.0, high), Vector2(0.0, high)]
			for index: int in [0, 1, 2, 0, 2, 3]:
				build.set_custom(0, blade_shape)
				build.set_custom(1, blade_look)
				build.set_uv(corners[index])
				build.set_normal(Vector3.UP)
				build.add_vertex(Vector3(place.x, corners[index].y * plant.height, place.y))
	var mesh: ArrayMesh = build.commit()
	var reach: float = plant.patch_reach + plant.height * 1.5
	mesh.custom_aabb = AABB(Vector3(-reach, -plant.height, -reach),
			Vector3(reach * 2.0, plant.height * 3.0, reach * 2.0))
	return mesh
