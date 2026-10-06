@tool
class_name River
extends WaterBody

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TRACE_STEP: float = 1.0
const SHEET_STEP: float = 2.0
const SHEET_ACROSS: int = 5
const EDGE_SLOW: float = 0.6
const SHALLOW_SPEED: float = 0.45
const SPEED_LEAST: float = 0.5
const SPEED_MOST: float = 1.6
const RIVER_LIFT: float = 0.05
const GIVE_WAY: float = 0.03

# -------------------------------------------------------------------------------------------------

@export var course: Curve3D = null:
	set = set_course
@export var width: float = 22.0
@export var current: float = 0.8
@export var mouth_level: float = -11.0

# -------------------------------------------------------------------------------------------------

var _plan: Curve2D = null
var _middles: PackedVector3Array = PackedVector3Array()
var _sides: PackedVector2Array = PackedVector2Array()
var _marks: PackedFloat32Array = PackedFloat32Array()
var _bounds: Rect2 = Rect2()

# =================================================================================================
# METHODS
# =================================================================================================

# A river always has banks.
func is_endless() -> bool:
	return false

# Whether a spot on the map lies within the river's width of its course.
func covers(x: float, z: float) -> bool:
	if _plan == null or not _bounds.has_point(Vector2(x, z)):
		return false
	var spot: Vector2 = _local(x, z)
	var reach: float = width * 0.5
	return _plan.get_closest_point(spot).distance_squared_to(spot) <= reach * reach

# The height the river's water stands at over a spot on the map: its surface at the nearest point
# of its course.
func surface_at(x: float, z: float) -> float:
	if _plan == null:
		return level
	return global_position.y + _height_along(_plan.get_closest_offset(_local(x, z)))

# The rectangle of the map the river runs through, its width included.
func extent() -> Rect2:
	return _bounds

# Which way the river runs past a spot on the map, as a unit on the map: along its course at the
# nearest point, downstream.
func downstream_at(x: float, z: float) -> Vector2:
	if _plan == null or _middles.size() < 2:
		return Vector2.RIGHT
	var offset: float = _plan.get_closest_offset(_local(x, z))
	var index: int = clampi(_marks.bsearch(offset), 1, _marks.size() - 1)
	var way: Vector3 = _middles[index] - _middles[index - 1]
	return Vector2(way.x, way.z).normalized()

# Traces the course, then lays the water along it.
func rebuild() -> void:
	_trace()
	super.rebuild()
	_set_everywhere(&"sloped", true)
	_set_everywhere(&"lift", RIVER_LIFT)
	_set_everywhere(&"gives_way", mouth_level + GIVE_WAY)
	pass

# -------------------------------------------------------------------------------------------------

# Takes a new course for the river and rebuilds.
func set_course(value: Curve3D) -> void:
	course = value
	_refresh()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Joins the rivers the sea looks for as it lays out where it lies calm (WaterBody.calm_at()), as
# soon as it enters the tree, before any water readies.
func _enter_tree() -> void:
	add_to_group(RIVERS)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A spot on the map in the river's own frame, where its course is drawn.
func _local(x: float, z: float) -> Vector2:
	return Vector2(x - global_position.x, z - global_position.z)

# Walks the course a metre at a time: the middle of the water at each step, which way is across
# it there, how far along the map each step lies, and the rectangle the whole river covers.
func _trace() -> void:
	_plan = null
	_middles = PackedVector3Array()
	_sides = PackedVector2Array()
	_marks = PackedFloat32Array()
	_bounds = Rect2()
	if course == null or course.point_count < 2:
		return
	var length: float = course.get_baked_length()
	var steps: int = maxi(ceili(length / TRACE_STEP), 1)
	for step: int in range(steps + 1):
		_middles.append(course.sample_baked(length * float(step) / float(steps), true))
	_plan = Curve2D.new()
	_plan.bake_interval = TRACE_STEP * 0.5
	var travelled: float = 0.0
	for index: int in range(_middles.size()):
		var here: Vector2 = Vector2(_middles[index].x, _middles[index].z)
		if index > 0:
			travelled += here.distance_to(Vector2(_middles[index - 1].x, _middles[index - 1].z))
		_marks.append(travelled)
		_plan.add_point(here)
		var ahead: Vector3 = _middles[mini(index + 1, _middles.size() - 1)] \
				- _middles[maxi(index - 1, 0)]
		var way: Vector2 = Vector2(ahead.x, ahead.z).normalized()
		_sides.append(Vector2(-way.y, way.x))
	var origin: Vector2 = Vector2(global_position.x, global_position.z)
	_bounds = Rect2(origin + Vector2(_middles[0].x, _middles[0].z), Vector2.ZERO)
	for middle: Vector3 in _middles:
		_bounds = _bounds.expand(origin + Vector2(middle.x, middle.z))
	_bounds = _bounds.grow(width * 0.5)
	pass

# The height of the water, in the river's frame, a distance along its course on the map.
func _height_along(offset: float) -> float:
	var index: int = clampi(_marks.bsearch(offset), 1, _marks.size() - 1)
	var span: float = maxf(_marks[index] - _marks[index - 1], 0.0001)
	var share: float = clampf((offset - _marks[index - 1]) / span, 0.0, 1.0)
	return lerpf(_middles[index - 1].y, _middles[index].y, share)

# How fast the river runs at a step of its course: quicker over the shallows, slower in its deep
# reaches.
func _speed_at(index: int) -> float:
	if terrain == null:
		return current
	var middle: Vector3 = _middles[index] + global_position
	var depth: float = middle.y - terrain.height_at(middle.x, middle.z)
	return current * clampf(SHALLOW_SPEED / maxf(depth, 0.1), SPEED_LEAST, SPEED_MOST)

# The sheet the river is drawn on: a ribbon along its course at the height of its water, carrying
# the current in its second UV (metres a second, downstream, slower toward the banks).
func _make_sheet() -> Mesh:
	var sheet: ArrayMesh = ArrayMesh.new()
	if _middles.size() < 2:
		return sheet
	var every: int = maxi(roundi(SHEET_STEP / TRACE_STEP), 1)
	var rows: PackedInt32Array = PackedInt32Array(range(0, _middles.size() - 1, every))
	rows.append(_middles.size() - 1)
	var spots: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var uvs: PackedVector2Array = PackedVector2Array()
	var flows: PackedVector2Array = PackedVector2Array()
	for index: int in rows:
		var middle: Vector3 = _middles[index]
		var side: Vector2 = _sides[index]
		var downstream: Vector2 = Vector2(side.y, -side.x)
		var speed: float = _speed_at(index)
		for column: int in range(SHEET_ACROSS):
			var across: float = float(column) / float(SHEET_ACROSS - 1) * 2.0 - 1.0
			var off: Vector2 = side * across * width * 0.5
			spots.append(Vector3(middle.x + off.x, middle.y, middle.z + off.y))
			normals.append(Vector3.UP)
			uvs.append(Vector2(across, _marks[index]))
			flows.append(downstream * speed * (1.0 - EDGE_SLOW * across * across))
	var order: PackedInt32Array = PackedInt32Array()
	for row: int in range(rows.size() - 1):
		for column: int in range(SHEET_ACROSS - 1):
			var first: int = row * SHEET_ACROSS + column
			var next: int = first + SHEET_ACROSS
			order.append_array([first, next, first + 1, first + 1, next, next + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_TEX_UV2] = flows
	arrays[Mesh.ARRAY_INDEX] = order
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return sheet

# Stands the ribbon where the node stands, a little over the water, whose height is in the
# ribbon itself; a little less than the sea's sheet, so where the river meets the sea the sea
# is drawn over it.
func _place_surface() -> void:
	_surface.global_transform = Transform3D(Basis(), global_position + Vector3.UP * RIVER_LIFT)
	pass
