class_name DistantTrees
extends Node3D

# The trees of the whole map as they are seen from afar, the way Elden Ring keeps its far forests
# on the horizon: every tree the Scatter lays (its kinds that cast with a stand-in), placed by the
# same rules and the same seeds, so each stands just where its near self does, but drawn as a
# solid stand-in (a blob of its crown on a post of its trunk, in its kind's colours,
# assets/shaders/distant_tree.gdshader) in one MultiMesh a `CHUNK` and a model, which costs a few
# draws for the whole map. Each fades in over the band its near self dithers away over round the
# leader (`shown_reach` about `shown_centre`), on the other half of the same pattern, and is
# folded to nothing inside it. It is worked out on the worker threads once the Scatter is ready,
# never holding the frame, and drawn once it is done. It casts no shadow and takes no part in the
# bounced light. Headless runs keep no MultiMesh data, so it keeps what it planted for the probes
# (`planted()`, `spots_of()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: Shader = preload("res://assets/shaders/distant_tree.gdshader")
const CHUNK: float = 512.0
const ROW: int = 16

# -------------------------------------------------------------------------------------------------

var _kinds: Array[ScatterKind] = []
var _meshes: Array[Array] = []
var _paints: Dictionary[int, ShaderMaterial] = {}
var _batch: Array[ScatterCell] = []
var _task: int = -1
var _records: Dictionary[Vector3i, PackedFloat32Array] = {}
var _planted: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Plants every tree of the map on the worker threads: the cells of each kind that has a stand-in
# (`stand_ins`, one a model, an empty list for a kind that is no tree), over the map's extent,
# each kind drawn past how far its near self is (`reaches`, Scatter._shown_reach()).
func plant(placer: ScatterPlacer, every_kind: Array[ScatterKind], stand_ins: Array[Array],
		reaches: Array[Vector2], area: Rect2) -> void:
	_kinds = every_kind
	_meshes = stand_ins
	for index: int in range(every_kind.size()):
		if stand_ins[index].is_empty():
			continue
		_paints[index] = _paint_for(every_kind[index], reaches[index])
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

# The material a kind's trees are drawn with, for a probe to read.
func paint_of(index: int) -> ShaderMaterial:
	return _paints.get(index, null)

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

# Gathers every worked-out cell's rows into the chunk and model they fall in, and draws each
# gathering as one MultiMesh.
func _draw_all() -> void:
	var gathered: Dictionary[Vector4i, PackedFloat32Array] = {}
	for cell: ScatterCell in _batch:
		if cell.records.is_empty():
			continue
		_records[cell.key] = cell.records
		@warning_ignore("integer_division")
		_planted += cell.records.size() / ScatterPlacer.RECORD
		var size: float = ScatterPlacer.cell_of(_kinds[cell.key.z])
		var chunk: Vector2i = Vector2i((Vector2(float(cell.key.x), float(cell.key.y)) * size
				/ CHUNK).floor())
		for model: int in range(cell.buffers.size()):
			if cell.buffers[model].is_empty():
				continue
			var key: Vector4i = Vector4i(chunk.x, chunk.y, cell.key.z, model)
			if not gathered.has(key):
				gathered[key] = PackedFloat32Array()
			gathered[key].append_array(cell.buffers[model])
	_batch.clear()
	for key: Vector4i in gathered:
		var mesh: Mesh = _meshes[key.z][key.w]
		if mesh != null:
			_draw(key, mesh, gathered[key])
	pass

# One MultiMesh of a model's trees in a chunk.
func _draw(key: Vector4i, mesh: Mesh, rows: PackedFloat32Array) -> void:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	@warning_ignore("integer_division")
	many.instance_count = rows.size() / ROW
	many.buffer = rows
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.name = "%s_%d_%d_%d" % [_kinds[key.z].display_name, key.x, key.y, key.w]
	shown.multimesh = many
	shown.material_override = _paints[key.z]
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	shown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(shown)
	shown.global_transform = Transform3D.IDENTITY
	pass

# The material a kind's trees are drawn with: its colours, and the band its near self fades over.
func _paint_for(kind: ScatterKind, reach: Vector2) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	paint.set_shader_parameter(&"tint", kind.tint)
	paint.set_shader_parameter(&"bark_tint", kind.bark_tint)
	paint.set_shader_parameter(&"tint_swing", kind.tint_swing)
	paint.set_shader_parameter(&"shown_reach", reach)
	return paint
