class_name Scatter
extends Node3D

# Everything strewn over the land round the camera — trees, bushes, weeds, roots, fallen wood,
# boulders and the stones along the trails — the way Horizon Zero Dawn dresses its world
# (Guerrilla's GPU procedural placement, GDC 2017): each kind (ScatterKind) is a rule that reads
# the ground map (its region, life, rock and damp), the relief and a slow noise of groves, and the
# land is cut into square cells (each kind its own size: big ones for trees, small for weeds). A
# cell's instances of a kind are worked out from a seed of the cell and the kind, so the same tree
# always stands in the same place; candidates lie on a grid `spacing` apart, each jittered in its
# square and kept as often as the ground there suits the kind, and a kind may instead grow beside
# another's instances (roots at a tree's foot). The rules are a ScatterPlacer's, which reads only
# a snapshot of the land, never a node.
#
# It streams the way Minecraft streams its chunks: a cell is worked out on a worker thread
# (WorkerThreadPool) once the leader comes within the kind's reach of it and a lead more (`LEAD`),
# so it is ready, hidden, well before anything in it can be seen; the main thread only hands the
# finished rows to a MultiMesh a model, a few cells a frame within a small budget, nearest first.
# Nothing is ever seen appearing: every kind is dithered away over the last fifth of its reach
# round the leader (`shown_reach` about `shown_centre`, dressing.gdshaderinc), so its instances
# fade in as the leader nears them, and a cell is drawn only once it comes within that reach (and
# a planning step more), so the cells laid ahead cost nothing to draw. One laid late (running, or
# sliding downhill) fades in over a moment (`shown_share`) instead of appearing. Cells are let go
# again once the leader moves well away. When the world loads, or a probe asks, everything round
# the leader is laid at once, spread over every worker thread.
#
# Every caster is drawn again into each of the moon's shadow cascades, and a tree's cut-out leaves
# drawn there cost more than all the rest of a forest, so a tree casts its shadow with a stand-in
# instead (a blob of its crown, cut in dapples, on a post of its trunk,
# assets/shaders/shadow_proxy.gdshader), and any other kind that casts shadows casts them only
# near the subject (`shadow_reach`). The things a walker would bump into (trunks, boulders) stand
# as bodies on the World layer only round the leader. Headless runs keep no MultiMesh data, so
# every cell keeps its own list of what it holds for the probes (`spots_of()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLIAGE: Shader = preload("res://assets/shaders/foliage.gdshader")
const PROXY: Shader = preload("res://assets/shaders/shadow_proxy.gdshader")
const CROWN_SHARE: float = 0.36
const TREE_DETAIL: float = 0.45
const TRUNK_SHARE: float = 0.035
const DISTANT_CROWN_SHARE: float = 0.45
const DISTANT_SEGMENTS: int = 8
const DISTANT_RINGS: int = 4
const DISTANT_POST_SIDES: int = 4
const BUDGET_MSEC: float = 2.0
const RESELECT: float = 4.0
const LEAD: float = 16.0
const LINGER: float = 32.0
const FADE_SHARE: float = 0.2
const APPEAR_SECONDS: float = 0.5
const WORKERS_MOST: int = 4
const SOLID_REACH: float = 36.0
const SOLID_STEP: float = 2.0
const SOLIDS_MOST: int = 320

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var sea: WaterBody = null
@export var lava: LavaField = null
@export var kinds: Array[ScatterKind] = []
@export var density: float = 1.0

# -------------------------------------------------------------------------------------------------

var solids: Array[StaticBody3D] = []
var distant: DistantTrees = null

var _leader: Node3D = null
var _placer: ScatterPlacer = null
var _cells: Dictionary[Vector3i, Array] = {}
var _records: Dictionary[Vector3i, PackedFloat32Array] = {}
var _solid_spots: Dictionary[Vector3i, PackedVector4Array] = {}
var _queue: Array[Vector3i] = []
var _queued: Dictionary[Vector3i, bool] = {}
var _working: Dictionary[Vector3i, ScatterCell] = {}
var _appearing: Dictionary[GeometryInstance3D, float] = {}
var _focus: Vector3 = Vector3.INF
var _solid_at: Vector3 = Vector3.INF
var _meshes: Array[Array] = []
var _tall: Array[PackedFloat32Array] = []
var _proxies: Array[Array] = []
var _proxy_paint: ShaderMaterial = null
var _paints: Dictionary[String, Material] = {}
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
		total += _records[key].size() / ScatterPlacer.RECORD
	return total

# How many cells are still to be laid: waiting their turn, or being worked out on a worker thread.
func waiting() -> int:
	return _queue.size() + _working.size()

# Where every instance of a kind laid now stands, on the ground, found by the kind's name.
func spots_of(kind_name: String) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for key: Vector3i in _records:
		if kinds[key.z].display_name != kind_name:
			continue
		var rows: PackedFloat32Array = _records[key]
		for at: int in range(0, rows.size(), ScatterPlacer.RECORD):
			found.append(Vector3(rows[at], terrain.height_at(rows[at], rows[at + 1]),
					rows[at + 1]))
	return found

# The rules the cells are laid by, for a probe to lay one of its own.
func placer() -> ScatterPlacer:
	return _placer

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

# Keeps the cells round the subject laid, a few at a time, fades in those just laid, tells the
# shaders where the kinds are drawn round, and keeps the solids round the leader.
func _process(delta: float) -> void:
	if _laid:
		_refresh(false)
		_fade_in(delta)
		_publish_centre()
	pass

# Waits for every cell still being worked out, since a task the pool was handed must be waited on.
func _exit_tree() -> void:
	for cell: ScatterCell in _working.values():
		WorkerThreadPool.wait_for_task_completion(cell.task)
	_working.clear()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Readies every kind's meshes and materials and the rules the cells are laid by, and lays the
# first cells.
func _setup() -> void:
	_proxy_paint = ShaderMaterial.new()
	_proxy_paint.shader = PROXY
	for index: int in range(kinds.size()):
		_prepare(kinds[index], index)
	_placer = ScatterPlacer.over(kinds, _tall, terrain.snapshot(), terrain.ground_image(),
			sea.level if sea != null else -INF, density)
	if lava != null:
		_placer.keep_off_lava(lava.image(), lava.area())
	_laid = true
	_refresh(true)
	_plant_distant()
	pass

# Plants every tree of the map as it is seen from afar (DistantTrees), each kind's past where its
# near self is drawn.
func _plant_distant() -> void:
	var stand_ins: Array[Array] = []
	var reaches: Array[Vector2] = []
	for kind: ScatterKind in kinds:
		var meshes: Array[Mesh] = []
		if _is_tree(kind):
			for scene: PackedScene in kind.models:
				var mesh: Mesh = PropMesh.mesh_in(scene)
				meshes.append(_distant_of(kind, mesh) if mesh != null else null)
		stand_ins.append(meshes)
		reaches.append(_shown_reach(kind))
	distant = DistantTrees.new()
	distant.name = "Distant"
	add_child(distant)
	distant.plant(_placer, kinds, stand_ins, reaches, terrain.extent())
	pass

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
		proxies.append(_proxy_of(kind, mesh) if _is_tree(kind) else null)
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

# Whether a kind grows a crown: anything foliage that is tall.
func _crowned(kind: ScatterKind) -> bool:
	return kind.look != ScatterKind.Look.ROCK and kind.cell > 32.0

# Whether a kind is a tree: crowned and casting its shadow with a stand-in, and drawn from afar
# with another (DistantTrees).
func _is_tree(kind: ScatterKind) -> bool:
	return kind.shadows and _crowned(kind)

# The box the leaves of a model fill, by its surfaces drawn as leaves; empty for a bare tree.
func _crown_box(kind: ScatterKind, mesh: Mesh) -> AABB:
	var crown: AABB = AABB()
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
	return crown

# The stand-in a tree casts its shadow with: an ellipsoid a little inside the box of its leaves,
# on a thin post from the ground up into it; a bare tree gets the post alone, to half its height.
func _proxy_of(kind: ScatterKind, mesh: Mesh) -> Mesh:
	var crown: AABB = _crown_box(kind, mesh)
	var whole: AABB = mesh.get_aabb()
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
	build.append_from(_post_of(whole, top, 6), 0, Transform3D(Basis(), Vector3(0.0, top * 0.5,
			0.0)))
	var proxy: ArrayMesh = build.commit()
	proxy.surface_set_material(0, _proxy_paint)
	return proxy

# The stand-in a tree is drawn with from afar (DistantTrees): an ellipsoid filling most of the box
# of its leaves (`DISTANT_CROWN_SHARE`) on a post of its trunk, as plain as a silhouette needs,
# its crown's vertices white and its post's black so the shader tells leaves from bark; a bare
# tree gets the post alone, to half its height.
func _distant_of(kind: ScatterKind, mesh: Mesh) -> ArrayMesh:
	var crown: AABB = _crown_box(kind, mesh)
	var whole: AABB = mesh.get_aabb()
	var build: SurfaceTool = SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: float = whole.end.y * 0.5
	if crown.size != Vector3.ZERO:
		var ball: SphereMesh = SphereMesh.new()
		ball.radial_segments = DISTANT_SEGMENTS
		ball.rings = DISTANT_RINGS
		ball.radius = 1.0
		ball.height = 2.0
		_add_part(build, ball, Transform3D(Basis.from_scale(crown.size * DISTANT_CROWN_SHARE),
				crown.get_center()), Color.WHITE)
		top = crown.get_center().y
	var post: CylinderMesh = _post_of(whole, top, DISTANT_POST_SIDES)
	post.cap_top = false
	post.cap_bottom = false
	_add_part(build, post, Transform3D(Basis(), Vector3(0.0, top * 0.5, 0.0)), Color.BLACK)
	build.index()
	return build.commit()

# A post standing for a tree's trunk, as tall as asked and as thick as the tree is wide.
func _post_of(whole: AABB, top: float, sides: int) -> CylinderMesh:
	var post: CylinderMesh = CylinderMesh.new()
	post.radial_segments = sides
	post.rings = 1
	post.height = top
	var thick: float = maxf(maxf(whole.size.x, whole.size.z) * TRUNK_SHARE, 0.08)
	post.top_radius = thick
	post.bottom_radius = thick
	return post

# Adds a primitive mesh's triangles to a mesh being built, placed and all in one vertex colour.
func _add_part(build: SurfaceTool, part: PrimitiveMesh, shape: Transform3D,
		colour: Color) -> void:
	var arrays: Array = part.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var turn: Basis = shape.basis.inverse().transposed()
	for index: int in order:
		build.set_color(colour)
		build.set_normal((turn * normals[index]).normalized())
		build.add_vertex(shape * points[index])
	pass

# The material one surface of a kind's model is drawn with: the rock's stone for a rock kind, or
# the foliage shader as a leaf, a petal or bark (by its material's name), given the kind's tint,
# motion and the model's texture, and how far it is drawn; shared by every surface alike.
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
	paint.set_shader_parameter(&"shown_reach", _shown_reach(kind))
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
# of those it no longer does. When `at_once`, lays every waiting cell there and then; otherwise
# shows the cells the worker threads have finished and hands them the next ones. Keeps the solids
# round the leader either way.
func _refresh(at_once: bool) -> void:
	var subject: Vector3 = _subject()
	if not subject.is_finite():
		return
	if at_once or Walker.flat(subject - _focus).length() > RESELECT:
		_focus = subject
		_plan()
	if at_once:
		_lay_all_waiting()
	else:
		_show_finished()
		_hand_out_work()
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
	var size: float = ScatterPlacer.cell_of(kinds[key.z])
	var low: Vector2 = Vector2(float(key.x), float(key.y)) * size
	var at: Vector2 = Vector2(_focus.x, _focus.z)
	return at.distance_to(at.clamp(low, low + Vector2.ONE * size))

# How far from the subject a kind is drawn in full, and how far until it has dithered away: its
# reach at the chosen quality.
func _shown_reach(kind: ScatterKind) -> Vector2:
	var reach: float = kind.reach * _reach_scale
	return Vector2(reach * (1.0 - FADE_SHARE), reach)

# How far from the subject a kind's cells are laid: past where it is drawn by the lead.
func _laid_reach(kind: ScatterKind) -> float:
	return _shown_reach(kind).y + LEAD

# Hands the shaders the point on the map every kind is drawn round (`shown_centre`): the leader
# where they are drawn this frame, or the subject without one.
func _publish_centre() -> void:
	var at: Vector3 = _leader.get_global_transform_interpolated().origin \
			if _leader != null and is_instance_valid(_leader) else _subject()
	if at.is_finite():
		RenderingServer.global_shader_parameter_set(&"shown_centre", Vector2(at.x, at.z))
	pass

# Whether a kind still wants a cell laid: within its laid reach of the subject.
func _wanted(key: Vector3i) -> bool:
	return _gap_to(key) <= _laid_reach(kinds[key.z])

# Queues every cell each kind wants and neither holds nor is working out yet, nearest first, lets
# go of every cell it holds that has fallen well out of its reach, and draws only the ones within
# it, letting only the near ones cast shadows.
func _plan() -> void:
	var middle: Vector2 = Vector2(_focus.x, _focus.z)
	for index: int in range(kinds.size()):
		var reach: float = _laid_reach(kinds[index])
		var size: float = ScatterPlacer.cell_of(kinds[index])
		var first: Vector2i = Vector2i(((middle - Vector2.ONE * reach) / size).floor())
		var last: Vector2i = Vector2i(((middle + Vector2.ONE * reach) / size).floor())
		for down: int in range(first.y, last.y + 1):
			for across: int in range(first.x, last.x + 1):
				var key: Vector3i = Vector3i(across, down, index)
				if not _cells.has(key) and not _queued.has(key) and not _working.has(key) \
						and _wanted(key):
					_queue.append(key)
					_queued[key] = true
	for key: Vector3i in _cells.keys():
		if _gap_to(key) > _laid_reach(kinds[key.z]) + LINGER:
			_let_go(key)
		else:
			_update_visibility(key)
	_queue.sort_custom(func(first: Vector3i, second: Vector3i) -> bool:
			return _gap_to(first) < _gap_to(second))
	pass

# The next waiting cell the scatter still wants and does not hold, taken off the queue, or null
# when none is left.
func _next_waiting() -> ScatterCell:
	while not _queue.is_empty():
		var key: Vector3i = _queue.pop_front()
		_queued.erase(key)
		if not _cells.has(key) and not _working.has(key) and _wanted(key):
			return ScatterCell.of(key)
	return null

# Works out every waiting cell at once, spread over every worker thread, and shows them all, the
# ones still out on the threads included: the world is loading behind its curtain, or a probe is
# waiting on it.
func _lay_all_waiting() -> void:
	var batch: Array[ScatterCell] = []
	for key: Vector3i in _working:
		WorkerThreadPool.wait_for_task_completion(_working[key].task)
		batch.append(_working[key])
	_working.clear()
	var handed: int = batch.size()
	var cell: ScatterCell = _next_waiting()
	while cell != null:
		batch.append(cell)
		cell = _next_waiting()
	if batch.size() > handed:
		var fresh: Array[ScatterCell] = batch.slice(handed)
		var group: int = WorkerThreadPool.add_group_task(_placer.lay_out_one_of.bind(fresh),
				fresh.size(), -1, true, "Scatter cells")
		WorkerThreadPool.wait_for_group_task_completion(group)
	for laid: ScatterCell in batch:
		if not _cells.has(laid.key) and _wanted(laid.key):
			_show(laid, false)
	pass

# Hands the nearest waiting cells to the worker threads, as many as may be worked out at once.
func _hand_out_work() -> void:
	while _working.size() < WORKERS_MOST:
		var cell: ScatterCell = _next_waiting()
		if cell == null:
			break
		cell.task = WorkerThreadPool.add_task(_placer.lay_out.bind(cell), false, "Scatter cell")
		_working[cell.key] = cell
	pass

# Shows the cells the worker threads have finished, within the frame's budget, fading each in;
# a cell no longer wanted by the time it is done is dropped.
func _show_finished() -> void:
	var started: int = Time.get_ticks_usec()
	for key: Vector3i in _working.keys():
		if float(Time.get_ticks_usec() - started) > BUDGET_MSEC * 1000.0:
			break
		var cell: ScatterCell = _working[key]
		if not WorkerThreadPool.is_task_completed(cell.task):
			continue
		WorkerThreadPool.wait_for_task_completion(cell.task)
		_working.erase(key)
		if not _cells.has(key) and _wanted(key):
			_show(cell, true)
	pass

# Brings the cells just laid into view over a moment, dithered in rather than all at once.
func _fade_in(delta: float) -> void:
	for shown: GeometryInstance3D in _appearing.keys():
		var share: float = minf(_appearing[shown] + delta / APPEAR_SECONDS, 1.0)
		shown.set_instance_shader_parameter(&"shown_share", share)
		if share >= 1.0:
			_appearing.erase(shown)
		else:
			_appearing[shown] = share
	pass

# Whether a cell's meshes are drawn: only within its kind's reach of the subject, and a planning
# step more, since the subject may come that much nearer before the next plan. And whether they
# cast shadows: only a kind that does, only near the subject, and never a tree itself, whose
# stand-in casts for it.
func _update_visibility(key: Vector3i) -> void:
	var gap: float = _gap_to(key)
	var drawn: bool = gap <= _shown_reach(kinds[key.z]).y + RESELECT
	var casting: bool = kinds[key.z].shadows \
			and gap <= kinds[key.z].shadow_reach * _reach_scale \
			and not _crowned(kinds[key.z])
	for shown: Node in _cells[key]:
		(shown as GeometryInstance3D).visible = drawn
		if shown.has_meta(&"proxy"):
			continue
		(shown as GeometryInstance3D).cast_shadow = \
				GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casting \
				else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pass

# Lets go of one cell of one kind: its meshes, its list and its solids.
func _let_go(key: Vector3i) -> void:
	for shown: Node in _cells[key]:
		_appearing.erase(shown)
		if is_instance_valid(shown):
			shown.queue_free()
	_cells.erase(key)
	_records.erase(key)
	_solid_spots.erase(key)
	pass

# Shows one cell worked out: one MultiMesh a model (and a tree's shadow stand-ins), faded in from
# nothing when `fading` and it is drawn at once, its list for the probes and its solids.
func _show(cell: ScatterCell, fading: bool) -> void:
	var kind: ScatterKind = kinds[cell.key.z]
	var shown: Array[Node] = []
	for model: int in range(cell.buffers.size()):
		if cell.buffers[model].is_empty() or _meshes[cell.key.z][model] == null:
			continue
		shown.append(_draw(kind, _meshes[cell.key.z][model], cell.buffers[model]))
		var proxy: Mesh = _proxies[cell.key.z][model]
		if proxy != null:
			var shade: MultiMeshInstance3D = _draw(kind, proxy, cell.buffers[model])
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			shade.set_meta(&"proxy", true)
			shown.append(shade)
	_cells[cell.key] = shown
	_update_visibility(cell.key)
	if fading and not shown.is_empty() and (shown[0] as GeometryInstance3D).visible:
		for part: Node in shown:
			(part as GeometryInstance3D).set_instance_shader_parameter(&"shown_share", 0.0)
			_appearing[part as GeometryInstance3D] = 0.0
	_records[cell.key] = cell.records
	if not cell.solid_spots.is_empty():
		_solid_spots[cell.key] = cell.solid_spots
		_solid_at = Vector3.INF
	pass

# One MultiMesh of a model's instances in a cell, hidden until the cell is placed in or out of
# view.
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
	shown.visible = false
	shown.lod_bias = TREE_DETAIL if _crowned(kind) else 1.0
	shown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(shown)
	return shown

# -------------------------------------------------------------------------------------------------

# Stands the nearest trunks and boulders round the leader as bodies, reusing the bodies it
# already has, and lets the rest lie idle off every layer. A boulder stands on the World layer
# like any rock; a tree's trunk on the Barriers layer, which walkers bump into and the camera's arm
# passes, since a tree is opened round the party instead (sight.gdshaderinc).
func _stand_solids() -> void:
	_solid_at = _leader.global_position
	var here: Vector2 = Vector2(_solid_at.x, _solid_at.z)
	var near: Array[Vector4] = []
	var layers: PackedInt32Array = []
	for key: Vector3i in _solid_spots:
		var kind: ScatterKind = kinds[key.z]
		var size: float = ScatterPlacer.cell_of(kind)
		var low: Vector2 = Vector2(float(key.x), float(key.y)) * size
		if here.distance_to(here.clamp(low, low + Vector2.ONE * size)) > SOLID_REACH:
			continue
		var layer: int = PhysicsLayers.WORLD if kind.look == ScatterKind.Look.ROCK \
				else PhysicsLayers.BARRIERS
		for spot: Vector4 in _solid_spots[key]:
			if here.distance_to(Vector2(spot.x, spot.y)) <= SOLID_REACH:
				near.append(spot)
				layers.append(layer)
	var order: Array[int] = []
	for index: int in range(near.size()):
		order.append(index)
	order.sort_custom(func(first: int, second: int) -> bool:
			return here.distance_squared_to(Vector2(near[first].x, near[first].y)) \
					< here.distance_squared_to(Vector2(near[second].x, near[second].y)))
	var count: int = mini(order.size(), SOLIDS_MOST)
	while solids.size() < count:
		solids.append(_solid_body())
	for index: int in range(solids.size()):
		var body: StaticBody3D = solids[index]
		if index >= count:
			body.collision_layer = 0
			continue
		var spot: Vector4 = near[order[index]]
		var trunk: CylinderShape3D = (body.get_child(0) as CollisionShape3D).shape \
				as CylinderShape3D
		trunk.radius = spot.z
		trunk.height = spot.w
		body.global_position = Vector3(spot.x, terrain.height_at(spot.x, spot.y) + spot.w * 0.5,
				spot.y)
		body.collision_layer = layers[order[index]]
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
