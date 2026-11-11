class_name DistantTrees
extends Node3D

# Resident tree representations share one set of seeded transforms. Actual textured meshes
# retain imported screen-space LODs nearby; eight-view colour and normal captures preserve
# each model's shape across the far forest. They blend over 128–256 m. Compact mesh chunks
# are culled before expensive vertex work; larger capture batches remain visible to the horizon.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CHUNK: float = 128.0
const FAR_CHUNK: float = 512.0
const HANDOVER: Vector2 = Vector2(128.0, 256.0)
const RESELECT: float = 8.0
const ROW: int = 16

# -------------------------------------------------------------------------------------------------

var _kinds: Array[ScatterKind] = []
var _meshes: Array[Array] = []
var _batch: Array[ScatterCell] = []
var _impostors: Array[Array] = []
var _near_nodes: Array[MultiMeshInstance3D] = []
var _near_bounds: Array[Rect2] = []
var _eye: Vector3 = Vector3.INF
var _task: int = -1
var _records: Dictionary[Vector3i, PackedFloat32Array] = {}
var _planted: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Places each tree once over the map, using the original materials and imported LOD meshes.
func plant(placer: ScatterPlacer, every_kind: Array[ScatterKind], meshes: Array[Array],
		impostors: Array[Array], area: Rect2) -> void:
	_kinds = every_kind
	_meshes = meshes
	_impostors = impostors
	for index: int in range(every_kind.size()):
		if meshes[index].is_empty():
			continue
		var size: float = ScatterPlacer.cell_of(every_kind[index])
		var first: Vector2i = Vector2i((area.position / size).floor())
		var last: Vector2i = Vector2i((area.end / size).floor())
		for down: int in range(first.y, last.y + 1):
			for across: int in range(first.x, last.x + 1):
				_batch.append(ScatterCell.of(Vector3i(across, down, index)))
	if _batch.is_empty():
		return
	_task = WorkerThreadPool.add_group_task(placer.lay_out_one_of.bind(_batch), _batch.size(),
			-1, false, "Distant trees")
	pass

# Culls full meshes before their expensive vertex work, keeping the captured views resident.
func follow(eye: Vector3) -> void:
	if eye.distance_to(_eye) < RESELECT:
		return
	_eye = eye
	var plan: Vector2 = Vector2(eye.x, eye.z)
	for index: int in range(_near_nodes.size()):
		var bounds: Rect2 = _near_bounds[index]
		_near_nodes[index].visible = plan.distance_to(plan.clamp(bounds.position, bounds.end)) \
				< HANDOVER.y
	pass

# Whether the trees are still being worked out.
func pending() -> bool:
	return _task >= 0

# Waits for the trees still being worked out and draws them now, for a probe.
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
		_draw_all()
	pass

# How many trees are planted, of every kind.
func planted() -> int:
	return _planted

# Where every tree of a kind is planted, on the map, found by the kind's name.
func spots_of(kind_name: String) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	for key: Vector3i in _records:
		if _kinds[key.z].display_name != kind_name:
			continue
		var rows: PackedFloat32Array = _records[key]
		for at: int in range(0, rows.size(), ScatterPlacer.RECORD):
			found.append(Vector2(rows[at], rows[at + 1]))
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Draws the trees once the worker threads have worked them all out.
func _process(_delta: float) -> void:
	if _task >= 0 and WorkerThreadPool.is_group_task_completed(_task):
		finish()
	pass

# Waits for the trees still being worked out, since a task the pool was handed must be waited on.
func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Groups the same seeded transforms into local mesh batches and larger captured-view batches.
func _draw_all() -> void:
	var near: Dictionary[Vector4i, PackedFloat32Array] = {}
	var far: Dictionary[Vector4i, PackedFloat32Array] = {}
	for cell: ScatterCell in _batch:
		if cell.records.is_empty():
			continue
		_records[cell.key] = cell.records
		@warning_ignore("integer_division")
		_planted += cell.records.size() / ScatterPlacer.RECORD
		var size: float = ScatterPlacer.cell_of(_kinds[cell.key.z])
		var at: Vector2 = Vector2(float(cell.key.x), float(cell.key.y)) * size
		for model: int in range(cell.buffers.size()):
			if cell.buffers[model].is_empty():
				continue
			for width: float in [CHUNK, FAR_CHUNK]:
				var chunk: Vector2i = Vector2i((at / width).floor())
				var key: Vector4i = Vector4i(chunk.x, chunk.y, cell.key.z, model)
				var gathered: Dictionary[Vector4i, PackedFloat32Array] = near \
						if width == CHUNK else far
				if not gathered.has(key):
					gathered[key] = PackedFloat32Array()
				gathered[key].append_array(cell.buffers[model])
	_batch.clear()
	for key: Vector4i in near:
		_draw(key, near[key], false)
	for key: Vector4i in far:
		_draw(key, far[key], true)
	var eye: Vector3 = _eye
	_eye = Vector3.INF
	if eye.is_finite():
		follow(eye)
	pass

# One batch of actual tree geometry or of eight-view captures derived from that same model.
func _draw(key: Vector4i, rows: PackedFloat32Array, far: bool) -> void:
	var captured: bool = _impostors[key.z][key.w] != null
	if far and not captured:
		return
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = QuadMesh.new() if far else _meshes[key.z][key.w] as Mesh
	@warning_ignore("integer_division")
	many.instance_count = rows.size() / ROW
	many.buffer = rows
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.name = "%s_%d_%d_%d" % [_kinds[key.z].display_name, key.x, key.y, key.w]
	shown.multimesh = many
	shown.lod_bias = 1.0
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	shown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if far:
		shown.material_override = _impostors[key.z][key.w] as ShaderMaterial
		var capture: ShaderMaterial = shown.material_override as ShaderMaterial
		shown.extra_cull_margin = float(capture.get_shader_parameter(&"span")) \
				* maxf(_kinds[key.z].size.y, 1.0) * maxf(_kinds[key.z].stretch.y, 1.0)
		shown.set_meta(&"impostor", true)
	elif captured:
		_near_nodes.append(shown)
		_near_bounds.append(Rect2(Vector2(key.x, key.y) * CHUNK,
				Vector2.ONE * CHUNK).grow(16.0))
	add_child(shown)
	shown.global_transform = Transform3D.IDENTITY
	pass
