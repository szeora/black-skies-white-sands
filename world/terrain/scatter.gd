class_name Scatter
extends Node3D

# Everything strewn over the land round the camera — trees, bushes, weeds, roots, fallen wood,
# boulders and the stones along the trails — the way Horizon Zero Dawn dresses its world
# (Guerrilla's GPU procedural placement, GDC 2017): each kind (ScatterKind) is a rule that reads
# the ground map (its region, life, rock and damp), the relief and a slow noise of groves, and the
# land is cut into square cells (each kind its own size: big ones for trees, small for weeds). A
# cell's instances of a kind are worked out only once the camera's subject comes within that kind's
# reach of it, from a seed of the cell and the kind, so the same tree always stands in the same
# place; they are let go again once it moves well away. Candidates lie on a grid `spacing` apart,
# each jittered in its square and kept as often as the ground there suits the kind; a kind may
# instead grow beside another's instances (roots at a tree's foot). A cell's instances of one model
# are one MultiMesh, drawn out to the kind's reach, so what lies out of view is culled whole and
# what lies far is never built. Every caster is drawn again into each of the moon's shadow
# cascades, and a tree's cut-out leaves drawn there cost more than all the rest of a forest, so a
# tree casts its shadow with a stand-in instead (a blob of its crown, cut in dapples, on a post of
# its trunk, assets/shaders/shadow_proxy.gdshader), and any other kind that casts shadows casts
# them only near the subject (`shadow_reach`). The work is spread over frames within a small
# budget, nearest first; everything within reach is laid at once when the world loads. The things a
# walker would bump into (trunks, boulders) stand as bodies on the World layer only round the
# leader. Headless runs keep no MultiMesh data, so every cell keeps its own list of what it holds
# for the probes (`spots_of()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLIAGE: Shader = preload("res://assets/shaders/foliage.gdshader")
const PROXY: Shader = preload("res://assets/shaders/shadow_proxy.gdshader")
const CROWN_SHARE: float = 0.36
const TREE_DETAIL: float = 0.45
const TRUNK_SHARE: float = 0.035
const BUDGET_MSEC: float = 2.0
const RESELECT: float = 4.0
const LINGER: float = 32.0
const SOLID_REACH: float = 36.0
const SOLID_STEP: float = 2.0
const SOLIDS_MOST: int = 320
const RECORD: int = 8
const NEAR_ROCK_LEVEL: int = 3
const GROVE_SEED: int = 811

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var sea: WaterBody = null
@export var kinds: Array[ScatterKind] = []
@export var density: float = 1.0

# -------------------------------------------------------------------------------------------------

var solids: Array[StaticBody3D] = []

var _leader: Node3D = null
var _cells: Dictionary[Vector3i, Array] = {}
var _records: Dictionary[Vector3i, PackedFloat32Array] = {}
var _solid_spots: Dictionary[Vector3i, PackedVector4Array] = {}
var _queue: Array[Vector3i] = []
var _queued: Dictionary[Vector3i, bool] = {}
var _focus: Vector3 = Vector3.INF
var _solid_at: Vector3 = Vector3.INF
var _meshes: Array[Array] = []
var _tall: Array[PackedFloat32Array] = []
var _proxies: Array[Array] = []
var _proxy_paint: ShaderMaterial = null
var _paints: Dictionary[String, Material] = {}
var _groves: FastNoiseLite = FastNoiseLite.new()
var _near_bytes: PackedByteArray = PackedByteArray()
var _near_width: int = 0
var _near_height: int = 0
var _sea_level: float = -INF
var _laid: bool = false
var _reach_scale: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

# Takes the leader whose surroundings the scatter keeps solid, and lays everything round them.
func follow(leader: Node3D) -> void:
	_leader = leader
	if _laid:
		_focus = Vector3.INF
		_refresh(true)
	pass

# How many instances every cell laid now holds, of every kind.
func placed() -> int:
	var total: int = 0
	for key: Vector3i in _records:
		@warning_ignore("integer_division")
		total += _records[key].size() / RECORD
	return total

# Where every instance of a kind laid now stands, on the ground, found by the kind's name.
func spots_of(kind_name: String) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for key: Vector3i in _records:
		if kinds[key.z].display_name != kind_name:
			continue
		var rows: PackedFloat32Array = _records[key]
		for at: int in range(0, rows.size(), RECORD):
			found.append(Vector3(rows[at], terrain.height_at(rows[at], rows[at + 1]),
					rows[at + 1]))
	return found

# How much of a kind the ground at a spot of the map suits, 0 to 1, as the placing reads it.
func suits(kind: ScatterKind, x: float, z: float) -> float:
	return _suits(kind, Vector2(x, z))

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes how far the chosen graphics quality draws the dressing (Settings.draw_reach(), all of it
# in the editor), gets ready once the terrain and the waters are, then lays everything round the
# camera at once.
func _ready() -> void:
	if terrain == null or kinds.is_empty():
		return
	_reach_scale = 1.0 if Engine.is_editor_hint() else Settings.draw_reach()
	_setup.call_deferred()
	pass

# Keeps the cells round the subject laid, a few at a time, and the solids round the leader.
func _process(_delta: float) -> void:
	if _laid:
		_refresh(false)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Readies every kind's meshes and materials, the ground's neighbourhood of rock and the groves'
# noise, and lays the first cells.
func _setup() -> void:
	_sea_level = sea.level if sea != null else -INF
	_groves.seed = GROVE_SEED
	_groves.frequency = 1.0
	_groves.fractal_type = FastNoiseLite.FRACTAL_FBM
	_groves.fractal_octaves = 2
	_read_near_rock()
	_proxy_paint = ShaderMaterial.new()
	_proxy_paint.shader = PROXY
	for index: int in range(kinds.size()):
		_prepare(kinds[index], index)
	_laid = true
	_refresh(true)
	pass

# The ground map's rock averaged over a few metres round every spot (a mip of it), for kinds that
# stand where rock is near.
func _read_near_rock() -> void:
	var map: Image = terrain.ground_image()
	if map == null:
		return
	var coarse: Image = map.duplicate() as Image
	coarse.generate_mipmaps()
	_near_width = maxi(coarse.get_width() >> NEAR_ROCK_LEVEL, 1)
	_near_height = maxi(coarse.get_height() >> NEAR_ROCK_LEVEL, 1)
	var start: int = coarse.get_mipmap_offset(NEAR_ROCK_LEVEL)
	_near_bytes = coarse.get_data().slice(start, start + _near_width * _near_height * 4)
	pass

# How much rock lies round a spot of the map, 0 to 1, from the averaged map.
func _rock_near(spot: Vector2) -> float:
	if _near_bytes.is_empty():
		return 0.0
	var cell: float = terrain.pixel_size * float(1 << NEAR_ROCK_LEVEL)
	var pixel: Vector2i = Vector2i(((spot - terrain.extent().position) / cell).floor())
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= _near_width or pixel.y >= _near_height:
		return 0.0
	return float(_near_bytes[(pixel.y * _near_width + pixel.x) * 4]) / 255.0

# Opens a kind's models once, each dressed in the kind's own materials, and notes how tall each
# stands.
func _prepare(kind: ScatterKind, index: int) -> void:
	var meshes: Array[Mesh] = []
	var proxies: Array[Mesh] = []
	var tall: PackedFloat32Array = PackedFloat32Array()
	for scene: PackedScene in kind.models:
		var mesh: Mesh = PropMesh.mesh_in(scene)
		if mesh == null:
			meshes.append(null)
			proxies.append(null)
			tall.append(1.0)
			continue
		proxies.append(_proxy_of(kind, mesh) if kind.shadows and _crowned(kind) else null)
		var dressed: Mesh = mesh.duplicate() as Mesh
		var height: float = maxf(mesh.get_aabb().end.y, 0.1)
		for surface: int in range(dressed.get_surface_count()):
			dressed.surface_set_material(surface, _paint_for(kind, index, mesh, surface, height))
		meshes.append(dressed)
		tall.append(height)
	_meshes.append(meshes)
	_proxies.append(proxies)
	_tall.append(tall)
	pass

# Whether a kind is a tree that casts its shadow with a stand-in: anything foliage that is tall.
func _crowned(kind: ScatterKind) -> bool:
	return kind.look != ScatterKind.Look.ROCK and kind.cell > 32.0

# The stand-in a tree casts its shadow with: an ellipsoid a little inside the box of its leaves,
# on a thin post from the ground up into it; a bare tree gets the post alone, to half its height.
func _proxy_of(kind: ScatterKind, mesh: Mesh) -> Mesh:
	var crown: AABB = AABB()
	var whole: AABB = mesh.get_aabb()
	for surface: int in range(mesh.get_surface_count()):
		var original: Material = mesh.surface_get_material(surface)
		var title: String = original.resource_name if original != null else ""
		if _surface_kind(kind, title) == 0:
			continue
		var points: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var box: AABB = AABB(points[0], Vector3.ZERO)
		for point: Vector3 in points:
			box = box.expand(point)
		crown = box if crown.size == Vector3.ZERO else crown.merge(box)
	var build: SurfaceTool = SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: float = whole.end.y * 0.5
	if crown.size != Vector3.ZERO:
		var ball: SphereMesh = SphereMesh.new()
		ball.radial_segments = 10
		ball.rings = 6
		ball.radius = 1.0
		ball.height = 2.0
		var shape: Transform3D = Transform3D(Basis.from_scale(crown.size * CROWN_SHARE),
				crown.get_center())
		build.append_from(ball, 0, shape)
		top = crown.get_center().y
	var post: CylinderMesh = CylinderMesh.new()
	post.radial_segments = 6
	post.rings = 1
	post.height = top
	var thick: float = maxf(maxf(whole.size.x, whole.size.z) * TRUNK_SHARE, 0.08)
	post.top_radius = thick
	post.bottom_radius = thick
	build.append_from(post, 0, Transform3D(Basis(), Vector3(0.0, top * 0.5, 0.0)))
	var proxy: ArrayMesh = build.commit()
	proxy.surface_set_material(0, _proxy_paint)
	return proxy

# The material one surface of a kind's model is drawn with: the rock's stone for a rock kind, or
# the foliage shader as a leaf, a petal or bark (by its material's name), given the kind's tint,
# motion and the model's texture; shared by every surface alike.
func _paint_for(kind: ScatterKind, index: int, mesh: Mesh, surface: int,
		height: float) -> Material:
	var original: Material = mesh.surface_get_material(surface)
	var title: String = original.resource_name if original != null else ""
	var texture: Texture2D = PropMesh.albedo_in(mesh, surface)
	var key: String = "%d:%s:%s:%.1f" % [index, title,
			texture.resource_path if texture != null else "", height]
	if _paints.has(key):
		return _paints[key]
	var paint: ShaderMaterial = null
	if kind.look == ScatterKind.Look.ROCK:
		paint = Outcrops.stone_paint(terrain.paint, 0.6)
		paint.set_shader_parameter(&"pale", kind.pale)
		var normal: Texture2D = PropMesh.normal_in(mesh)
		paint.set_shader_parameter(&"surface_on", normal != null)
		paint.set_shader_parameter(&"surface_normal", normal)
	else:
		paint = ShaderMaterial.new()
		paint.shader = FOLIAGE
		paint.set_shader_parameter(&"albedo_texture", texture)
		paint.set_shader_parameter(&"surface_kind", _surface_kind(kind, title))
		paint.set_shader_parameter(&"tint", kind.tint)
		paint.set_shader_parameter(&"bark_tint", kind.bark_tint)
		paint.set_shader_parameter(&"tint_swing", kind.tint_swing)
		paint.set_shader_parameter(&"sway", kind.sway)
		paint.set_shader_parameter(&"flutter", kind.flutter)
		paint.set_shader_parameter(&"model_height", height)
		paint.set_shader_parameter(&"crowned", _crowned(kind))
	_paints[key] = paint
	return paint

# Whether a surface is drawn as bark (0), as a tinted leaf (1) or as petals keeping their colour
# (2), by the name of the material it came with.
func _surface_kind(kind: ScatterKind, title: String) -> int:
	if kind.look == ScatterKind.Look.PLAIN:
		return 0
	var lowered: String = title.to_lower()
	if lowered.contains("flower") or lowered.contains("petal"):
		return 2
	if lowered.contains("lea") or lowered.contains("grass") or lowered.contains("pine"):
		return 1
	return 0

# -------------------------------------------------------------------------------------------------

# Follows the subject: when it has moved far enough, plans which cells each kind wants and lets go
# of those it no longer does; lays the nearest waiting cells within the frame's budget (all of
# them when `at_once`); and keeps the solids round the leader.
func _refresh(at_once: bool) -> void:
	var subject: Vector3 = _subject()
	if not subject.is_finite():
		return
	if at_once or Walker.flat(subject - _focus).length() > RESELECT:
		_focus = subject
		_plan()
	var started: int = Time.get_ticks_usec()
	while not _queue.is_empty():
		if not at_once and float(Time.get_ticks_usec() - started) > BUDGET_MSEC * 1000.0:
			break
		var key: Vector3i = _queue.pop_front()
		_queued.erase(key)
		if not _cells.has(key) and _wanted(key):
			_fill(key)
	if _leader != null and (at_once or Walker.flat(_leader.global_position - _solid_at).length()
			> SOLID_STEP):
		_stand_solids()
	pass

# Where the scatter is laid round: the leader, or the point the camera looks at without one.
func _subject() -> Vector3:
	if _leader != null and is_instance_valid(_leader):
		return _leader.global_position
	var eye: Camera3D = terrain.viewing_camera()
	if eye == null:
		return Vector3.INF
	var seat: Transform3D = eye.get_camera_transform()
	return seat.origin - seat.basis.z * 30.0

# How far a cell lies from the subject, on the map: none inside it.
func _gap_to(key: Vector3i) -> float:
	var size: float = _cell_of(kinds[key.z])
	var low: Vector2 = Vector2(float(key.x), float(key.y)) * size
	var at: Vector2 = Vector2(_focus.x, _focus.z)
	return at.distance_to(at.clamp(low, low + Vector2.ONE * size))

# The size of the cells a kind is laid in: its own, or for a kind growing beside another, the
# other's, so it finds the other's instances in the same cell.
func _cell_of(kind: ScatterKind) -> float:
	return kind.beside.cell if kind.beside != null else kind.cell

# Whether a kind still wants a cell laid: within its reach of the subject.
func _wanted(key: Vector3i) -> bool:
	return _gap_to(key) <= kinds[key.z].reach * _reach_scale

# Queues every cell each kind wants and does not hold yet, nearest first, lets go of every cell
# it holds that has fallen well out of its reach, and lets only the near ones cast shadows.
func _plan() -> void:
	var middle: Vector2 = Vector2(_focus.x, _focus.z)
	for index: int in range(kinds.size()):
		var reach: float = kinds[index].reach * _reach_scale
		var size: float = _cell_of(kinds[index])
		var first: Vector2i = Vector2i(((middle - Vector2.ONE * reach) / size).floor())
		var last: Vector2i = Vector2i(((middle + Vector2.ONE * reach) / size).floor())
		for down: int in range(first.y, last.y + 1):
			for across: int in range(first.x, last.x + 1):
				var key: Vector3i = Vector3i(across, down, index)
				if not _cells.has(key) and not _queued.has(key) and _wanted(key):
					_queue.append(key)
					_queued[key] = true
	for key: Vector3i in _cells.keys():
		if _gap_to(key) > kinds[key.z].reach * _reach_scale + LINGER:
			_let_go(key)
		else:
			_shade(key)
	_queue.sort_custom(func(first: Vector3i, second: Vector3i) -> bool:
			return _gap_to(first) < _gap_to(second))
	pass

# Whether a cell's meshes cast shadows: only a kind that does, only near the subject, and never
# a tree itself, whose stand-in casts for it.
func _shade(key: Vector3i) -> void:
	var casting: bool = kinds[key.z].shadows \
			and _gap_to(key) <= kinds[key.z].shadow_reach * _reach_scale \
			and not _crowned(kinds[key.z])
	for shown: Node in _cells[key]:
		if shown.has_meta(&"proxy"):
			continue
		(shown as GeometryInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casting \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pass

# Lets go of one cell of one kind: its meshes, its list and its solids.
func _let_go(key: Vector3i) -> void:
	for shown: Node in _cells[key]:
		if is_instance_valid(shown):
			shown.queue_free()
	_cells.erase(key)
	_records.erase(key)
	_solid_spots.erase(key)
	pass

# Lays one cell of one kind: every instance it holds, as one MultiMesh a model.
func _fill(key: Vector3i) -> void:
	var kind: ScatterKind = kinds[key.z]
	var records: PackedFloat32Array = _placements(kind, key.z, Vector2i(key.x, key.y))
	var buffers: Array[PackedFloat32Array] = []
	for model: int in range(kind.models.size()):
		buffers.append(PackedFloat32Array())
	var spots: PackedVector4Array = PackedVector4Array()
	for at: int in range(0, records.size(), RECORD):
		var model: int = int(records[at + 2])
		var placed_at: Transform3D = _transform_of(kind, key.z, records, at)
		buffers[model].append_array(_row_of(placed_at, records[at + 7], records[at + 4]))
		var size: float = records[at + 3]
		if kind.solid > 0.0 and size >= kind.solid_from:
			spots.append(Vector4(records[at], records[at + 1], kind.solid * size,
					kind.solid_height * size))
	var shown: Array[Node] = []
	for model: int in range(buffers.size()):
		if buffers[model].is_empty() or _meshes[key.z][model] == null:
			continue
		shown.append(_draw(kind, _meshes[key.z][model], buffers[model]))
		var proxy: Mesh = _proxies[key.z][model]
		if proxy != null:
			var shade: MultiMeshInstance3D = _draw(kind, proxy, buffers[model])
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			shade.set_meta(&"proxy", true)
			shown.append(shade)
	_cells[key] = shown
	_shade(key)
	_records[key] = records
	if not spots.is_empty():
		_solid_spots[key] = spots
		_solid_at = Vector3.INF
	pass

# One MultiMesh of a model's instances in a cell, drawn out to the kind's reach, casting shadows
# only where the kind does.
func _draw(kind: ScatterKind, mesh: Mesh, buffer: PackedFloat32Array) -> MultiMeshInstance3D:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	@warning_ignore("integer_division")
	many.instance_count = buffer.size() / 16
	many.buffer = buffer
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.visibility_range_end = kind.reach * _reach_scale + _cell_of(kind)
	shown.lod_bias = TREE_DETAIL if _crowned(kind) else 1.0
	shown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(shown)
	return shown

# Every instance of a kind in a cell, as records of RECORD numbers: x and z on the map, its model,
# its size, its turn, its lean along x and z, and its tone. Seeded by the cell and the kind, and
# drawing the same numbers for every candidate whether it is kept or not, so a cell is always laid
# the same, and a kind growing beside another finds the other's instances where they stand.
func _placements(kind: ScatterKind, index: int, cell: Vector2i) -> PackedFloat32Array:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = hash(Vector3i(cell.x, cell.y, index * 7919 + 13))
	var records: PackedFloat32Array = PackedFloat32Array()
	if kind.beside != null:
		var parent: int = kinds.find(kind.beside)
		if parent < 0:
			return records
		var parents: PackedFloat32Array = _placements(kind.beside, parent, cell)
		for at: int in range(0, parents.size(), RECORD):
			var count: int = rolls.randi_range(kind.beside_count.x, kind.beside_count.y)
			for child: int in range(count):
				var way: Vector2 = Vector2.from_angle(rolls.randf() * TAU) * rolls.randf_range(
						kind.beside_reach.x, kind.beside_reach.y) * parents[at + 3]
				var spot: Vector2 = Vector2(parents[at], parents[at + 1]) + way
				_consider(kind, spot, rolls, records, false)
		return records
	var count_side: int = maxi(ceili(_cell_of(kind) / (kind.spacing
			/ sqrt(maxf(density, 0.01)))), 1)
	var step: float = _cell_of(kind) / float(count_side)
	var corner: Vector2 = Vector2(cell) * _cell_of(kind)
	for down: int in range(count_side):
		for across: int in range(count_side):
			var spot: Vector2 = corner + (Vector2(float(across), float(down))
					+ Vector2(rolls.randf(), rolls.randf())) * step
			_consider(kind, spot, rolls, records, true)
	return records

# Weighs one candidate of a kind at a spot, drawing the same numbers whether it is kept or not, and
# keeps it as often as the ground there suits the kind.
func _consider(kind: ScatterKind, spot: Vector2, rolls: RandomNumberGenerator,
		records: PackedFloat32Array, groves: bool) -> void:
	var luck: float = rolls.randf()
	var model: int = rolls.randi_range(0, maxi(kind.models.size() - 1, 0))
	var grown: float = rolls.randf()
	var turn: float = rolls.randf() * TAU
	var lean: Vector2 = Vector2(rolls.randf() - 0.5, rolls.randf() - 0.5) * 2.0
	var tone: float = rolls.randf() * 2.0 - 1.0
	if luck >= kind.share * _suits(kind, spot, groves):
		return
	records.append_array(PackedFloat32Array([spot.x, spot.y, float(model),
			lerpf(kind.size.x, kind.size.y, grown), turn, lean.x * kind.tilt,
			lean.y * kind.tilt, tone]))
	pass

# How much of a kind the ground at a spot suits, 0 to 1: its region, its life, no more rock or
# damp than it bears, rock near enough (or not too near), dry and gentle enough, and inside a grove
# where the kind grows in groves.
func _suits(kind: ScatterKind, spot: Vector2, groves: bool = true) -> float:
	var laid: Color = terrain.laid_at(spot.x, spot.y)
	var blend: float = maxf(kind.region_ease, 0.001)
	var fit: float = smoothstep(kind.regions.x - blend, kind.regions.x + blend, laid.a) \
			* (1.0 - smoothstep(kind.regions.y - blend, kind.regions.y + blend, laid.a))
	if fit <= 0.0 or laid.r > kind.rock_most or laid.g > kind.damp_most:
		return 0.0
	if laid.b > kind.life_most:
		return 0.0
	if kind.life.y > kind.life.x:
		fit *= smoothstep(kind.life.x, kind.life.y, laid.b)
	if fit <= 0.0:
		return 0.0
	if kind.near_rock.x >= 0.0:
		var near: float = _rock_near(spot)
		if near < kind.near_rock.x or near > kind.near_rock.y:
			return 0.0
		fit *= smoothstep(kind.near_rock.x, kind.near_rock.x + 0.15, near)
	if terrain.height_at(spot.x, spot.y) < _sea_level + kind.above_sea \
			or terrain.slope_at(spot.x, spot.y) > kind.steep_most:
		return 0.0
	if groves and kind.groves > 0.0:
		var grove: float = _groves.get_noise_2d(spot.x / kind.grove_size,
				spot.y / kind.grove_size) * 0.5 + 0.5
		fit *= smoothstep(kind.groves - 0.12, kind.groves + 0.12, grove)
	return fit

# Where one instance stands: on the ground under its spot, sunk by part of its model's height,
# turned, leaning a little (or lying along the slope), and sized, taller or squatter by its tone.
func _transform_of(kind: ScatterKind, index: int, records: PackedFloat32Array,
		at: int) -> Transform3D:
	var x: float = records[at]
	var z: float = records[at + 1]
	var size: float = records[at + 3]
	var tall: float = _tall[index][int(records[at + 2])]
	var ground: float = terrain.height_at(x, z)
	var frame: Basis = Basis(Vector3.UP, records[at + 4])
	if kind.follow_slope:
		var step: float = 0.5
		var up: Vector3 = Vector3(terrain.height_at(x - step, z) - terrain.height_at(x + step, z),
				step * 2.0, terrain.height_at(x, z - step) - terrain.height_at(x, z + step))
		up = up.normalized()
		var axis: Vector3 = Vector3.UP.cross(up)
		if axis.length() > 0.001:
			frame = Basis(axis.normalized(), Vector3.UP.angle_to(up)) * frame
	frame = Basis(Vector3.RIGHT, records[at + 5]) * Basis(Vector3.FORWARD, records[at + 6]) \
			* frame
	var stretched: float = lerpf(kind.stretch.x, kind.stretch.y, records[at + 7] * 0.5 + 0.5)
	frame = frame.scaled(Vector3(size, size * stretched, size))
	return Transform3D(frame, Vector3(x, ground - kind.sink * tall * size * stretched, z))

# One instance as a MultiMesh row: a 3 x 4 matrix, row by row, then its custom data (its luck and
# its tone).
func _row_of(placement: Transform3D, tone: float, turn: float) -> PackedFloat32Array:
	var shape: Basis = placement.basis
	return PackedFloat32Array([shape.x.x, shape.y.x, shape.z.x, placement.origin.x,
			shape.x.y, shape.y.y, shape.z.y, placement.origin.y,
			shape.x.z, shape.y.z, shape.z.z, placement.origin.z,
			fposmod(turn, 1.0), tone, 0.0, 0.0])

# -------------------------------------------------------------------------------------------------

# Stands the nearest trunks and boulders round the leader as bodies on the World layer, reusing
# the bodies it already has, and lets the rest lie idle off every layer.
func _stand_solids() -> void:
	_solid_at = _leader.global_position
	var here: Vector2 = Vector2(_solid_at.x, _solid_at.z)
	var near: Array[Vector4] = []
	for key: Vector3i in _solid_spots:
		var size: float = _cell_of(kinds[key.z])
		var low: Vector2 = Vector2(float(key.x), float(key.y)) * size
		if here.distance_to(here.clamp(low, low + Vector2.ONE * size)) > SOLID_REACH:
			continue
		for spot: Vector4 in _solid_spots[key]:
			if here.distance_to(Vector2(spot.x, spot.y)) <= SOLID_REACH:
				near.append(spot)
	near.sort_custom(func(first: Vector4, second: Vector4) -> bool:
			return here.distance_squared_to(Vector2(first.x, first.y)) \
					< here.distance_squared_to(Vector2(second.x, second.y)))
	var count: int = mini(near.size(), SOLIDS_MOST)
	while solids.size() < count:
		solids.append(_solid_body())
	for index: int in range(solids.size()):
		var body: StaticBody3D = solids[index]
		if index >= count:
			body.collision_layer = 0
			continue
		var spot: Vector4 = near[index]
		var trunk: CylinderShape3D = (body.get_child(0) as CollisionShape3D).shape \
				as CylinderShape3D
		trunk.radius = spot.z
		trunk.height = spot.w
		body.global_position = Vector3(spot.x, terrain.height_at(spot.x, spot.y) + spot.w * 0.5,
				spot.y)
		body.collision_layer = PhysicsLayers.WORLD
	pass

# One body a trunk or a boulder stands as, a cylinder of its own, on no layer until it is placed.
func _solid_body() -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Solid%d" % solids.size()
	body.collision_layer = 0
	body.collision_mask = 0
	var hull: CollisionShape3D = CollisionShape3D.new()
	hull.shape = CylinderShape3D.new()
	body.add_child(hull)
	add_child(body)
	return body
