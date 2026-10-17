@tool
class_name Terrain
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LAYER: int = PhysicsLayers.GROUND
const PATCH: int = 32
const PATCH_ROOM: int = 512
const CAST_LEVEL: int = 1
const FINE_REACH: float = 4.0
const MORPH_SHARE: float = 0.3
const HORIZON: float = 256.0
const RESELECT: float = 0.5
const RETURN: float = 0.02
const VIEW_MARGIN: float = 24.0
const FLAT_REACH: float = 40000.0
const COLLISION_TILE: int = 1024
const SAMPLE_STEP: float = 4.0
const CONTOUR_STEP: float = 1.0
const RANGE_STRIDE: int = 3
const RANGE_MARGIN: float = 2.0
const DESERT_FROM: Vector2 = Vector2(0.56, 0.94)
const WOODS_FROM: Vector2 = Vector2(0.06, 0.44)

# -------------------------------------------------------------------------------------------------

@export var heightmap: Texture2D = null:
	set = set_heightmap
@export var pixel_size: float = 1.0:
	set = set_pixel_size
@export var height_scale: float = 1.0:
	set = set_height_scale
@export var height_offset: float = 0.0:
	set = set_height_offset
@export var ground_map: Texture2D = null:
	set = set_ground_map
@export var colour_map: Texture2D = null:
	set = set_colour_map
@export var moon_shade: Texture2D = null
@export var paint: ShaderMaterial = null:
	set = set_paint
@export var ground: StringName = &"sand"

# -------------------------------------------------------------------------------------------------

var columns: int = 0
var rows: int = 0

var _heights: PackedFloat32Array = PackedFloat32Array()
var _corner: Vector2 = Vector2.ZERO
var _lowest: float = 0.0
var _highest: float = 0.0
var _paint: ShaderMaterial = null
var _relief: ImageTexture = null
var _parts: Array[Node] = []
var _patches: MultiMesh = null
var _far_patches: MultiMesh = null
var _far_drawn: int = 0
var _levels: int = 0
var _root: float = 0.0
var _ranges: PackedFloat32Array = PackedFloat32Array()
var _painted: Dictionary[StringName, Variant] = {}
var _drawn: int = 0
var _eye: Vector3 = Vector3.INF
var _gaze: Vector3 = Vector3.ZERO
var _view: Array[Plane] = []
var _ground_image: Image = null
var _ground_bytes: PackedByteArray = PackedByteArray()
var _colour_image: Image = null
var _snapshot: TerrainSnapshot = TerrainSnapshot.new()

# =================================================================================================
# METHODS
# =================================================================================================

# The height of the natural ground under a point on the map, in world metres.
func height_at(x: float, z: float) -> float:
	return _snapshot.height_at(x, z)

# The ground map at a spot on the map, read at the nearest pixel: rock (r), damp (g), life (b)
# and the region (a: 1 the desert, 0.5 the mountains, 0 the forest); the open desert where there
# is no map or the spot lies off it.
func laid_at(x: float, z: float) -> Color:
	return snapshot().laid_at(x, z)

# Which region a spot lies in, from the ground map's alpha: 1 the white desert, 0.5 the
# mountains, 0 the forest.
func region_at(x: float, z: float) -> float:
	return laid_at(x, z).a

# The ground underfoot at a spot, as the footfalls name it (AudioManager.GROUNDS): stone on rock
# and on the mountains' earth and paths, the terrain's own ground on the forest's paths (paths lie
# at the top of the life scale outside the desert), grass wherever the ground is alive enough to
# grow it, and otherwise the terrain's own ground (the sands).
func footing_at(x: float, z: float) -> StringName:
	var laid: Color = laid_at(x, z)
	if laid.r > 0.5:
		return &"stone"
	if laid.b > 0.9 and laid.a < 0.8:
		return &"stone" if laid.a > 0.25 else ground
	if laid.b > 0.55:
		return &"grass"
	if laid.a > 0.25 and laid.a < 0.75:
		return &"stone"
	return ground

# The colour of the ground at a spot, as a share of the white sand's, so the sand is white: what
# a foot kicks up there takes it (SandMarks), a grain of a forest path brown and of soil dark. It
# reads the ground map coarsely the way the ground's shader does (sand.gdshader: the region, the
# life's bands, rock and damp, with no noise), in the colours that shader is authored with, mixed
# in linear light as the shader mixes them, which is also how a particle multiplies the share.
func dust_at(x: float, z: float) -> Color:
	if colour_map != null:
		var imported: Color = colour_at(x, z).srgb_to_linear()
		var white: Color = _painted_colour(&"sand_tint")
		return Color(imported.r / white.r, imported.g / white.g, imported.b / white.b)
	var laid: Color = laid_at(x, z)
	var desert: float = smoothstep(DESERT_FROM.x, DESERT_FROM.y, laid.a)
	var woods: float = 1.0 - smoothstep(WOODS_FROM.x, WOODS_FROM.y, laid.a)
	var life: float = laid.b
	var sand: Color = _painted_colour(&"sand_tint")
	var earth: Color = _painted_colour(&"earth_tint").lerp(_painted_colour(&"woods_earth_tint"),
			woods)
	var scrub_from: float = _painted_number(&"scrub_from")
	var floor_from: float = _painted_number(&"floor_from")
	var path_from: float = _painted_number(&"path_from")
	var land: Color = earth.lerp(_painted_colour(&"scrub_tint"),
			smoothstep(scrub_from, scrub_from + 0.05, life))
	land = land.lerp(_painted_colour(&"floor_tint"),
			smoothstep(floor_from - 0.02, floor_from + 0.06, life))
	land = land.lerp(_painted_colour(&"path_tint"), smoothstep(path_from, path_from + 0.04, life)
			* (1.0 - smoothstep(0.02, 0.2, desert)))
	var colour: Color = land.lerp(sand, desert)
	var dirt_from: float = _painted_number(&"dirt_from")
	var lush: float = smoothstep(_painted_number(&"lush_from"), _painted_number(&"lush_full"),
			life)
	var soil: Color = _painted_colour(&"dirt_tint").lerp(_painted_colour(&"soil_tint"), lush)
	colour = colour.lerp(soil, smoothstep(dirt_from, dirt_from + 0.12, life)
			* _painted_number(&"soil_share") * desert)
	colour = colour.lerp(_painted_colour(&"wet_tint"), laid.g * _painted_number(&"damp_share"))
	var stone: Color = _painted_colour(&"stone_pale").lerp(_painted_colour(&"stone_tint"), desert)
	colour = colour.lerp(stone, smoothstep(0.4, 0.6, laid.r))
	return Color(colour.r / sand.r, colour.g / sand.g, colour.b / sand.b)

# The imported ground colour in sRGB, aligned to height samples and clamped at the map's edges.
func colour_at(x: float, z: float) -> Color:
	if colour_map == null or columns < 2 or rows < 2:
		return Color.WHITE
	if _colour_image == null:
		_colour_image = colour_map.get_image().duplicate() as Image
		if _colour_image.is_compressed():
			_colour_image.decompress()
	var area: Rect2 = extent()
	var share: Vector2 = ((Vector2(x, z) - area.position) / area.size).clamp(
			Vector2.ZERO, Vector2.ONE)
	var sample: Vector2 = share * Vector2(_colour_image.get_size() - Vector2i.ONE)
	var left: int = mini(int(sample.x), maxi(_colour_image.get_width() - 2, 0))
	var top: int = mini(int(sample.y), maxi(_colour_image.get_height() - 2, 0))
	var right: int = mini(left + 1, _colour_image.get_width() - 1)
	var bottom: int = mini(top + 1, _colour_image.get_height() - 1)
	var upper: Color = _colour_image.get_pixel(left, top).srgb_to_linear().lerp(
			_colour_image.get_pixel(right, top).srgb_to_linear(), sample.x - float(left))
	var lower: Color = _colour_image.get_pixel(left, bottom).srgb_to_linear().lerp(
			_colour_image.get_pixel(right, bottom).srgb_to_linear(), sample.x - float(left))
	return upper.lerp(lower, sample.y - float(top)).linear_to_srgb()

# The ground map as one image in RGBA8 without mipmaps, read once and shared by everything that
# reads the map on the CPU (the grass, the plants, the growth, the scattered props). It must never
# be written to; a reader that changes it takes a copy.
func ground_image() -> Image:
	if _ground_image == null and ground_map != null:
		var image: Image = ground_map.get_image()
		if image != null and not image.is_empty():
			image = image.duplicate() as Image
			if image.is_compressed():
				image.decompress()
			image.clear_mipmaps()
			image.convert(Image.FORMAT_RGBA8)
			_ground_image = image
			_ground_bytes = image.get_data()
			_take_snapshot()
	return _ground_image

# Every height sample in metres, row by row from the map's corner (`columns` a row), above the
# terrain's own height: for a script that walks the whole map, which would spend seconds calling
# height_at() a million times. Never written to.
func samples() -> PackedFloat32Array:
	return _heights

# The same point, standing on the natural ground.
func ground_at(point: Vector3) -> Vector3:
	return Vector3(point.x, height_at(point.x, point.z), point.z)

# How steep the ground is under a point, in degrees from level.
func slope_at(x: float, z: float) -> float:
	return _snapshot.slope_at(x, z)

# The land as it stands now (TerrainSnapshot), for code on a worker thread to read: replaced, never
# changed, when the heights, the ground map or the terrain's place change.
func snapshot() -> TerrainSnapshot:
	if _snapshot.ground.is_empty() and ground_map != null:
		ground_image()
	return _snapshot

# The lowest and highest natural ground anywhere on the map, in world metres.
func height_range() -> Vector2:
	return Vector2(_lowest, _highest) + Vector2.ONE * global_position.y

# The ground's extent on the map, in world metres, centred on the terrain.
func extent() -> Rect2:
	var span: Vector2 = Vector2(float(maxi(columns - 1, 0)), float(maxi(rows - 1, 0))) \
			* pixel_size
	return Rect2(Vector2(global_position.x, global_position.z) + _corner, span)

# The mean height of the ground under a rectangle turned by a yaw.
func mean_height(centre: Vector3, yaw: float, size: Vector2) -> float:
	var spots: PackedFloat32Array = _sample_rectangle(centre, yaw, size)
	var total: float = 0.0
	for height: float in spots:
		total += height
	return total / float(maxi(spots.size(), 1))

# The furthest the ground under a turned rectangle strays above or below a level.
func unevenness(centre: Vector3, yaw: float, size: Vector2, level: float) -> float:
	var most: float = 0.0
	for height: float in _sample_rectangle(centre, yaw, size):
		most = maxf(most, absf(height - level))
	return most

# The steepest slope under a turned rectangle, in degrees, sampled every few metres.
func steepest_under(centre: Vector3, yaw: float, size: Vector2) -> float:
	var turn: Basis = Basis(Vector3.UP, yaw)
	var steps_x: int = maxi(ceili(size.x / SAMPLE_STEP), 1)
	var steps_z: int = maxi(ceili(size.y / SAMPLE_STEP), 1)
	var most: float = 0.0
	for step_z: int in range(steps_z + 1):
		for step_x: int in range(steps_x + 1):
			var spot: Vector3 = centre + turn * Vector3(
					(float(step_x) / float(steps_x) - 0.5) * size.x, 0.0,
					(float(step_z) / float(steps_z) - 0.5) * size.y)
			most = maxf(most, slope_at(spot.x, spot.z))
	return most

# The lowest ground under a turned rectangle.
func lowest_under(centre: Vector3, yaw: float, size: Vector2) -> float:
	var least: float = INF
	for height: float in _sample_rectangle(centre, yaw, size):
		least = minf(least, height)
	return least

# Where the ground crosses a height, as pairs of points on the map (x and z, world metres): each
# pair is one short segment of the line, found a metre at a time, inside a rectangle of the map
# when one is given. A cell the line does not cross is passed over after four reads.
func contour(level: float, within: Rect2 = Rect2()) -> PackedVector2Array:
	var found: PackedVector2Array = PackedVector2Array()
	if columns < 2 or rows < 2:
		return found
	var step: int = maxi(roundi(CONTOUR_STEP / pixel_size), 1)
	var local: float = level - global_position.y
	var first: Vector2i = Vector2i.ZERO
	var last: Vector2i = Vector2i(columns - 1 - step, rows - 1 - step)
	if within.has_area():
		var origin: Vector2 = Vector2(global_position.x, global_position.z) + _corner
		first = Vector2i(((within.position - origin) / pixel_size).floor()).clamp(Vector2i.ZERO,
				last)
		last = Vector2i(((within.end - origin) / pixel_size).ceil()).clamp(Vector2i.ZERO, last)
	for top: int in range(first.y, last.y + 1, step):
		var row: int = top * columns
		var below: int = (top + step) * columns
		for left: int in range(first.x, last.x + 1, step):
			var under: bool = _heights[row + left] < local
			if under == (_heights[row + left + step] < local) \
					and under == (_heights[below + left] < local) \
					and under == (_heights[below + left + step] < local):
				continue
			_contour_cell(left, top, step, local, found)
	return found

# How far every spot of the map lies from the line where the ground crosses a height, every
# `cell` metres and never further than `reach`: an image of metres with its first pixel on the
# map's corner, above zero where the ground lies under the height (the water's side) and below
# zero where it rises over it. Two chamfer sweeps spread the distance out from the crossings
# themselves, so the zero line lies where the ground really crosses.
func distance_field(level: float, cell: float, reach: float) -> Image:
	if columns < 2 or rows < 2:
		return null
	var step: int = maxi(roundi(cell / pixel_size), 1)
	var across: int = floori(float(columns - 1) / float(step)) + 1
	var down: int = floori(float(rows - 1) / float(step)) + 1
	var spacing: float = float(step) * pixel_size
	var diagonal: float = spacing * sqrt(2.0)
	var local: float = level - global_position.y
	var sampled: PackedFloat32Array = PackedFloat32Array()
	sampled.resize(across * down)
	for row: int in range(down):
		for column: int in range(across):
			sampled[row * across + column] = _heights[row * step * columns + column * step]
	var field: PackedFloat32Array = PackedFloat32Array()
	field.resize(across * down)
	field.fill(reach)
	for row: int in range(down):
		for column: int in range(across):
			var index: int = row * across + column
			if column + 1 < across:
				_seed_crossing(sampled, field, index, index + 1, local, spacing)
			if row + 1 < down:
				_seed_crossing(sampled, field, index, index + across, local, spacing)
	for row: int in range(down):
		for column: int in range(across):
			var index: int = row * across + column
			var best: float = field[index]
			if column > 0:
				best = minf(best, field[index - 1] + spacing)
			if row > 0:
				best = minf(best, field[index - across] + spacing)
				if column > 0:
					best = minf(best, field[index - across - 1] + diagonal)
				if column + 1 < across:
					best = minf(best, field[index - across + 1] + diagonal)
			field[index] = best
	for row: int in range(down - 1, -1, -1):
		for column: int in range(across - 1, -1, -1):
			var index: int = row * across + column
			var best: float = field[index]
			if column + 1 < across:
				best = minf(best, field[index + 1] + spacing)
			if row + 1 < down:
				best = minf(best, field[index + across] + spacing)
				if column + 1 < across:
					best = minf(best, field[index + across + 1] + diagonal)
				if column > 0:
					best = minf(best, field[index + across - 1] + diagonal)
			field[index] = best
	for index: int in range(field.size()):
		if sampled[index] >= local:
			field[index] = -field[index]
	return Image.create_from_data(across, down, false, Image.FORMAT_RF, field.to_byte_array())

# Hands another material the heights, so it can read the ground (the sea's depth, for one).
func share_relief(other: ShaderMaterial) -> void:
	if other == null or _relief == null:
		return
	other.set_shader_parameter(&"heights", _relief)
	other.set_shader_parameter(&"relief", true)
	other.set_shader_parameter(&"grid", Vector2i(columns, rows))
	other.set_shader_parameter(&"corner", _corner + Vector2(global_position.x,
			global_position.z))
	other.set_shader_parameter(&"pixel", pixel_size)
	pass

# Tells the sand where the sea's waterline is and how its waves run up the beach, so it darkens
# with wet near the water and glistens where a wave has just drained away.
func set_shoreline(level: float, swash: float = 0.0, period: float = 7.0,
		spread: float = 0.02) -> void:
	if _paint != null:
		_paint.set_shader_parameter(&"shore_on", true)
		_paint.set_shader_parameter(&"shore_level", level)
		_paint.set_shader_parameter(&"shore_swash", swash)
		_paint.set_shader_parameter(&"swash_period", period)
		_paint.set_shader_parameter(&"swash_spread", spread)
	pass

# Where a ray first meets the ground, marching along it a metre at a time and narrowing in on the
# crossing; INF where it never does within `reach` metres.
func ground_hit(from: Vector3, way: Vector3, reach: float) -> Vector3:
	var step: float = 1.0
	var last: Vector3 = from
	var travelled: float = 0.0
	while travelled < reach:
		travelled += step
		var at: Vector3 = from + way * travelled
		if at.y <= height_at(at.x, at.z):
			var above: Vector3 = last
			var below: Vector3 = at
			for narrowing: int in range(12):
				var middle: Vector3 = (above + below) * 0.5
				if middle.y <= height_at(middle.x, middle.z):
					below = middle
				else:
					above = middle
			return below
		last = at
	return Vector3.INF

# Shows the ground drawn with another ground map for a moment, without taking it as the terrain's
# own: the painter's live preview while it paints, before the map is saved.
func preview_ground_map(texture: Texture2D) -> void:
	if _paint != null:
		_paint.set_shader_parameter(&"ground_on", texture != null)
		_paint.set_shader_parameter(&"ground_map", texture)
	if _relief != null:
		_publish_land(texture if texture != null else ground_map)
	pass

# The camera the ground is being drawn for: the game's, or the editor's own.
func viewing_camera() -> Camera3D:
	return _viewer()

# How many patches of ground are drawn this frame, and at how many levels of detail.
func drawn_patches() -> Vector2i:
	return Vector2i(_drawn + _far_drawn, _levels)

# Where the moon's baked shadows lie on the map (`moon_shade`, MoonShade): the corner of their
# first cell and their size in metres; nothing without any baked or any heights.
func moon_shade_area() -> Vector4:
	if moon_shade == null or columns < 2:
		return Vector4.ZERO
	var start: Vector2 = _corner + Vector2(global_position.x, global_position.z) \
			- Vector2.ONE * MoonShade.CELL * 0.5
	return Vector4(start.x, start.y, float(moon_shade.get_width()) * MoonShade.CELL,
			float(moon_shade.get_height()) * MoonShade.CELL)

# How many of the patches drawn this frame cast the moon's shadows: the near ones alone.
func casting_patches() -> int:
	return _drawn

# Reads the heightmap and builds the ground again: the patches, their heights and the collision.
func rebuild() -> void:
	for part: Node in _parts:
		if is_instance_valid(part):
			remove_child(part)
			part.queue_free()
	_parts.clear()
	_patches = null
	_far_patches = null
	_eye = Vector3.INF
	_read_heights()
	_paint = paint.duplicate() as ShaderMaterial if paint != null else ShaderMaterial.new()
	if _paint.shader != null:
		Outcrops.lay_limestone(_paint)
	if columns >= 2 and rows >= 2:
		_build_relief()
	else:
		_build_flat()
	_build_body()
	pass

# -------------------------------------------------------------------------------------------------

# Takes a new heightmap and rebuilds, following the file if it is reimported in the editor.
func set_heightmap(value: Texture2D) -> void:
	if heightmap != null and heightmap.changed.is_connected(_on_heightmap_changed):
		heightmap.changed.disconnect(_on_heightmap_changed)
	heightmap = value
	if heightmap != null and Engine.is_editor_hint():
		heightmap.changed.connect(_on_heightmap_changed)
	_refresh()
	pass

# Takes a new size of pixel, in metres, and rebuilds.
func set_pixel_size(value: float) -> void:
	pixel_size = maxf(value, 0.01)
	_refresh()
	pass

# Takes a new height scale, for heightmaps that are not stored in metres, and rebuilds.
func set_height_scale(value: float) -> void:
	height_scale = value
	_refresh()
	pass

# Takes a new height offset, for heightmaps whose zero is not the tower's floor, and rebuilds.
func set_height_offset(value: float) -> void:
	height_offset = value
	_refresh()
	pass

# Takes a new ground map, the image saying where rock, damp and living ground lie: handed to the
# drawn ground at once if it is already built, or built with it.
func set_ground_map(value: Texture2D) -> void:
	ground_map = value
	_ground_image = null
	_ground_bytes = PackedByteArray()
	_take_snapshot()
	if _relief != null and _paint != null:
		_paint.set_shader_parameter(&"ground_on", ground_map != null)
		_paint.set_shader_parameter(&"ground_map", ground_map)
		_publish_land(ground_map)
		return
	_refresh()
	pass

# Hands an imported colour map to the drawn ground without changing its gameplay control map.
func set_colour_map(value: Texture2D) -> void:
	if colour_map != null and colour_map.changed.is_connected(_on_colour_map_changed):
		colour_map.changed.disconnect(_on_colour_map_changed)
	colour_map = value
	_colour_image = null
	if colour_map != null:
		colour_map.changed.connect(_on_colour_map_changed)
	if _paint != null:
		_paint.set_shader_parameter(&"colour_on", colour_map != null)
		_paint.set_shader_parameter(&"colour_map", colour_map)
	pass

# Invalidates CPU colours when an imported texture is rebuilt or updated in place.
func _on_colour_map_changed() -> void:
	_colour_image = null
	pass

# Takes a new look for the sand and rebuilds.
func set_paint(value: ShaderMaterial) -> void:
	paint = value
	_painted.clear()
	_refresh()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the ground once the terrain enters the tree, and follows its place from then on.
func _ready() -> void:
	set_notify_transform(true)
	rebuild()
	pass

# Takes the land again wherever the terrain is moved to.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		_take_snapshot()
	pass

# Picks which patches to draw, and how finely, around the camera looking at them, again whenever
# the camera moves or turns enough to change what it sees. The camera is read where it is drawn
# from, which an interpolated camera reaches a frame late, so its frustum is never stale.
func _process(_delta: float) -> void:
	if _patches == null:
		return
	var eye: Camera3D = _viewer()
	if eye == null:
		return
	var seat: Transform3D = eye.get_camera_transform()
	var at: Vector3 = seat.origin
	var gaze: Vector3 = -seat.basis.z
	_paint.set_shader_parameter(&"lod_eye", at)
	if at.distance_to(_eye) < RESELECT and gaze.distance_to(_gaze) < RETURN:
		return
	_eye = at
	_gaze = gaze
	_view = eye.get_frustum()
	_select(at)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Hands every shader the heights and a ground map as global uniforms (`land_heights`, `land_map`,
# `land_area`), so dressing standing on the land (the rock meshes) can read the ground under it,
# and the moon's baked shadows over it (`moon_shade`, `moon_shade_area`; MoonShade), none for a
# ground with none baked.
func _publish_land(map: Texture2D) -> void:
	var corner: Vector2 = _corner + Vector2(global_position.x, global_position.z) \
			- Vector2.ONE * pixel_size * 0.5
	RenderingServer.global_shader_parameter_set(&"land_heights", _relief)
	RenderingServer.global_shader_parameter_set(&"land_map", map)
	RenderingServer.global_shader_parameter_set(&"land_area", Vector4(corner.x, corner.y,
			float(columns) * pixel_size, float(rows) * pixel_size))
	RenderingServer.global_shader_parameter_set(&"moon_shade", moon_shade)
	RenderingServer.global_shader_parameter_set(&"moon_shade_area", moon_shade_area())
	pass

# Rebuilds after an export changes, but only once the terrain is in the tree.
func _refresh() -> void:
	if is_inside_tree():
		rebuild()
	pass

# Rebuilds when the editor reimports the heightmap file.
func _on_heightmap_changed() -> void:
	_refresh()
	pass

# The camera the ground is being drawn for: the game's, or in the editor the editor's own view,
# never a camera standing in the edited scene, which would cull the ground to what it sees rather
# than to where the editor looks. The editor is reached by name, since an exported game has no
# editor to name.
func _viewer() -> Camera3D:
	if Engine.is_editor_hint() and Engine.has_singleton(&"EditorInterface"):
		var editor: Object = Engine.get_singleton(&"EditorInterface")
		var view: SubViewport = editor.call(&"get_editor_viewport_3d", 0) as SubViewport
		var looking: Camera3D = view.get_camera_3d() if view != null else null
		if looking != null:
			return looking
	return get_viewport().get_camera_3d() if get_viewport() != null else null

# Reads the heights into metres and notes the lowest and the highest.
func _read_heights() -> void:
	_heights = PackedFloat32Array()
	columns = 0
	rows = 0
	_corner = Vector2.ZERO
	_lowest = 0.0
	_highest = 0.0
	if heightmap == null:
		_take_snapshot()
		return
	var image: Image = heightmap.get_image()
	if image == null or image.is_empty():
		_take_snapshot()
		return
	if image.is_compressed():
		image.decompress()
	image.convert(Image.FORMAT_RF)
	columns = image.get_width()
	rows = image.get_height()
	_heights = image.get_data().to_float32_array()
	if height_scale != 1.0 or height_offset != 0.0:
		for index: int in range(_heights.size()):
			_heights[index] = _heights[index] * height_scale + height_offset
	_measure_range()
	_corner = -Vector2(float(columns - 1), float(rows - 1)) * pixel_size * 0.5
	_take_snapshot()
	pass

# Takes a new snapshot of the land as it stands, which the lookups answer from and worker threads
# read; the one handed out before is left as it was.
func _take_snapshot() -> void:
	var land: TerrainSnapshot = TerrainSnapshot.new()
	land.origin = global_position if is_inside_tree() else position
	land.corner = Vector2(land.origin.x, land.origin.z) + _corner
	land.pixel_size = pixel_size
	land.columns = columns
	land.rows = rows
	land.heights = _heights
	if _ground_image != null:
		land.ground = _ground_bytes
		land.ground_width = _ground_image.get_width()
		land.ground_height = _ground_image.get_height()
	_snapshot = land
	pass

# Notes the lowest and the highest ground from every third sample each way, a margin wider: the
# range only bounds what is drawn and searched, and reading all sixteen million of a continent's
# samples one at a time costs a third of a second.
func _measure_range() -> void:
	var lowest: float = INF
	var highest: float = -INF
	for row: int in range(0, rows, RANGE_STRIDE):
		var first: int = row * columns
		for column: int in range(0, columns, RANGE_STRIDE):
			var height: float = _heights[first + column]
			lowest = minf(lowest, height)
			highest = maxf(highest, height)
	_lowest = lowest - RANGE_MARGIN
	_highest = highest + RANGE_MARGIN
	pass

# The heights under a turned rectangle, every few metres, edges included.
func _sample_rectangle(centre: Vector3, yaw: float, size: Vector2) -> PackedFloat32Array:
	var turn: Basis = Basis(Vector3.UP, yaw)
	var steps_x: int = maxi(ceili(size.x / SAMPLE_STEP), 1)
	var steps_z: int = maxi(ceili(size.y / SAMPLE_STEP), 1)
	var found: PackedFloat32Array = PackedFloat32Array()
	for step_z: int in range(steps_z + 1):
		for step_x: int in range(steps_x + 1):
			var local: Vector3 = Vector3(
					(float(step_x) / float(steps_x) - 0.5) * size.x, 0.0,
					(float(step_z) / float(steps_z) - 0.5) * size.y)
			var spot: Vector3 = centre + turn * local
			found.append(height_at(spot.x, spot.z))
	return found

# One cell of the marching squares: the segment where the ground inside it crosses a height.
func _contour_cell(left: int, top: int, step: int, level: float,
		found: PackedVector2Array) -> void:
	var corners: Array[Vector2i] = [Vector2i(left, top), Vector2i(left + step, top),
			Vector2i(left + step, top + step), Vector2i(left, top + step)]
	var crossings: PackedVector2Array = PackedVector2Array()
	for side: int in range(4):
		var from: Vector2i = corners[side]
		var to: Vector2i = corners[(side + 1) % 4]
		var low: float = _heights[from.y * columns + from.x]
		var high: float = _heights[to.y * columns + to.x]
		if (low < level) == (high < level):
			continue
		var share: float = (level - low) / (high - low)
		var sample: Vector2 = Vector2(from).lerp(Vector2(to), share)
		crossings.append(_corner + sample * pixel_size
				+ Vector2(global_position.x, global_position.z))
	for index: int in range(0, crossings.size() - 1, 2):
		found.append(crossings[index])
		found.append(crossings[index + 1])
	pass

# Where the ground between two samples of a distance field crosses a height, how near each of
# them lies to the crossing, kept if it is the nearest either has yet.
func _seed_crossing(sampled: PackedFloat32Array, field: PackedFloat32Array, index: int,
		next: int, level: float, spacing: float) -> void:
	if (sampled[index] < level) == (sampled[next] < level):
		return
	var share: float = (level - sampled[index]) / (sampled[next] - sampled[index])
	field[index] = minf(field[index], share * spacing)
	field[next] = minf(field[next], (1.0 - share) * spacing)
	pass

# Adds a built piece as an internal child, so the editor never saves it into the scene.
func _attach(part: Node) -> void:
	add_child(part, false, Node.INTERNAL_MODE_BACK)
	_parts.append(part)
	pass

# Lays the patches the ground is drawn with, hands the shader its heights, and works out how many
# levels of detail reach the horizon.
func _build_relief() -> void:
	var field: Image = Image.create_from_data(columns, rows, false, Image.FORMAT_RF,
			_heights.to_byte_array())
	field.generate_mipmaps()
	_relief = ImageTexture.create_from_image(field)
	share_relief(_paint)
	_paint.set_shader_parameter(&"ground_on", ground_map != null)
	_paint.set_shader_parameter(&"ground_map", ground_map)
	_paint.set_shader_parameter(&"colour_on", colour_map != null)
	_paint.set_shader_parameter(&"colour_map", colour_map)
	_publish_land(ground_map)
	var finest: float = float(PATCH) * pixel_size
	var reach: float = maxf(extent().size.x, extent().size.y) * 0.5 + HORIZON
	_levels = clampi(ceili(log(reach * 2.0 / finest) / log(2.0)) + 1, 1, 16)
	_root = finest * pow(2.0, float(_levels - 1))
	_ranges = PackedFloat32Array()
	for level: int in range(_levels):
		_ranges.append(finest * FINE_REACH * pow(2.0, float(level)))
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE
	sheet.subdivide_width = PATCH - 1
	sheet.subdivide_depth = PATCH - 1
	_patches = _patch_sheet(sheet)
	_far_patches = _patch_sheet(sheet)
	for far: bool in [false, true]:
		var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
		drawn.name = "FarPatches" if far else "Patches"
		drawn.multimesh = _far_patches if far else _patches
		drawn.material_override = _paint
		if far:
			drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var middle: Vector2 = _middle()
		drawn.custom_aabb = AABB(Vector3(middle.x - _root, _lowest - 1.0, middle.y - _root),
				Vector3(_root * 2.0, _highest - _lowest + 2.0, _root * 2.0))
		_attach(drawn)
	pass

# A MultiMesh of patches of the ground, as many as `PATCH_ROOM`, none shown yet.
func _patch_sheet(sheet: PlaneMesh) -> MultiMesh:
	var patches: MultiMesh = MultiMesh.new()
	patches.transform_format = MultiMesh.TRANSFORM_3D
	patches.use_custom_data = true
	patches.mesh = sheet
	patches.instance_count = PATCH_ROOM
	patches.visible_instance_count = 0
	return patches

# The middle of the heightmap in the terrain's own frame.
func _middle() -> Vector2:
	return _corner + Vector2(float(columns - 1), float(rows - 1)) * pixel_size * 0.5

# Chooses the patches for an eye: fine near it, twice as coarse at every doubling of distance.
func _select(eye: Vector3) -> void:
	_drawn = 0
	_far_drawn = 0
	var local: Vector3 = eye - global_position
	if not _select_node(_middle(), _root, _levels - 1, local):
		_emit(_middle(), _root, _levels - 1)
	_patches.visible_instance_count = _drawn
	_far_patches.visible_instance_count = _far_drawn
	pass

# One node of the level-of-detail quadtree: drawn whole, or split into four finer children. A
# node beyond the heightmap's reach, or out of the camera's sight by more than a shadow's length,
# counts as handled and draws nothing.
func _select_node(middle: Vector2, size: float, level: int, eye: Vector3) -> bool:
	if not _within(middle, size, eye, _ranges[level]):
		return false
	if not _worth_drawing(middle, size):
		return true
	if level == 0 or not _within(middle, size, eye, _ranges[level - 1]):
		_emit(middle, size, level)
		return true
	var quarter: float = size * 0.25
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0),
			Vector2(1.0, 1.0)]:
		var child: Vector2 = middle + corner * quarter
		if not _select_node(child, size * 0.5, level - 1, eye):
			_emit(child, size * 0.5, level)
	return true

# Whether a node overlaps the ground there is to draw and can be seen, with a margin for the
# shadows cast into view from just outside it. The camera's planes face outward, so a node is out
# of sight when even its corner furthest inside one plane is still beyond it.
func _worth_drawing(middle: Vector2, size: float) -> bool:
	var half: float = size * 0.5
	var reach: Rect2 = Rect2(_corner, Vector2(float(columns - 1), float(rows - 1)) * pixel_size) \
			.grow(HORIZON)
	if not reach.intersects(Rect2(middle - Vector2.ONE * half, Vector2.ONE * size)):
		return false
	var low: Vector3 = Vector3(middle.x - half, _lowest, middle.y - half) + global_position
	var high: Vector3 = Vector3(middle.x + half, _highest, middle.y + half) + global_position
	for plane: Plane in _view:
		var nearest: Vector3 = Vector3(low.x if plane.normal.x > 0.0 else high.x,
				low.y if plane.normal.y > 0.0 else high.y,
				low.z if plane.normal.z > 0.0 else high.z)
		if plane.distance_to(nearest) > VIEW_MARGIN:
			return false
	return true

# Whether any part of a node lies within a distance of the eye, heights included, all in the
# terrain's own frame.
func _within(middle: Vector2, size: float, eye: Vector3, reach: float) -> bool:
	var half: float = size * 0.5
	var near: Vector3 = Vector3(clampf(eye.x, middle.x - half, middle.x + half),
			clampf(eye.y, _lowest, _highest), clampf(eye.z, middle.y - half, middle.y + half))
	return near.distance_to(eye) <= reach

# Queues one patch to draw: where it stands, how big it is, the spacing of its level's grid, and
# when its vertices start folding into the next coarser grid. A quarter of a node drawn at its
# parent's level carries the parent's spacing, and the shader snaps its vertices onto it. The
# finest levels (to `CAST_LEVEL`, everything within reach of the moon's shadow maps) go among the
# patches that cast its shadows; the rest are shaded by its baked shadows alone (MoonShade) and
# never drawn into its shadow maps.
func _emit(middle: Vector2, size: float, level: int) -> void:
	var far: bool = level > CAST_LEVEL
	var index: int = _far_drawn if far else _drawn
	if index >= PATCH_ROOM:
		return
	var patches: MultiMesh = _far_patches if far else _patches
	patches.set_instance_transform(index, Transform3D(Basis.from_scale(Vector3(size, 1.0, size)),
			Vector3(middle.x, 0.0, middle.y)))
	var reach: float = _ranges[level]
	patches.set_instance_custom_data(index, Color(pixel_size * pow(2.0, float(level)),
			reach * (1.0 - MORPH_SHARE), reach, float(level)))
	if far:
		_far_drawn += 1
	else:
		_drawn += 1
	pass

# Lays one plain sheet of sand to the horizon, for a battle standing on nothing else. It casts
# no shadow, having nothing under it to cast one on, and so stays out of the shadow maps, every
# texel of which it would fill.
func _build_flat() -> void:
	_relief = null
	_paint.set_shader_parameter(&"relief", false)
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = Vector2.ONE * FLAT_REACH
	var piece: MeshInstance3D = MeshInstance3D.new()
	piece.name = "Sheet"
	piece.mesh = sheet
	piece.material_override = _paint
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_attach(piece)
	pass

# The solid ground walkers stand on: the heightmap as heightfields, or an endless floor. The
# heightmap is cut into square tiles (`COLLISION_TILE` samples between edges, each sharing its edge
# samples with the next), since Jolt builds a square heightfield in a fraction of the time it
# takes over any other shape (which it falls back to building as a mesh); the tiles past the map's
# edge stand at its lowest. A heightfield's samples lie a unit apart, so it is fed the heights over
# the pixel size and scaled back up; update_map_data_from_image maps 0 to 1 onto the range it is
# given, and any other height along the same line, which does that division in one call.
func _build_body() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "Ground"
	body.collision_layer = LAYER
	body.collision_mask = 0
	if not ground.is_empty():
		body.add_to_group(ground)
	if columns >= 2 and rows >= 2:
		var heights: Image = Image.create_from_data(columns, rows, false, Image.FORMAT_RF,
				_heights.to_byte_array())
		for top: int in range(0, rows - 1, COLLISION_TILE):
			for left: int in range(0, columns - 1, COLLISION_TILE):
				body.add_child(_tile_hull(heights, Vector2i(left, top)))
	else:
		var hull: CollisionShape3D = CollisionShape3D.new()
		hull.name = "Hull"
		hull.shape = WorldBoundaryShape3D.new()
		body.add_child(hull)
	_attach(body)
	pass

# One square tile of the ground's heightfield, from a sample of the heightmap, laid where it lies.
func _tile_hull(heights: Image, first: Vector2i) -> CollisionShape3D:
	var side: int = COLLISION_TILE + 1
	var tile: Image = Image.create(side, side, false, Image.FORMAT_RF)
	tile.fill(Color(_lowest, 0.0, 0.0))
	var inside: Vector2i = Vector2i(mini(side, columns - first.x), mini(side, rows - first.y))
	tile.blit_rect(heights, Rect2i(first, inside), Vector2i.ZERO)
	var field: HeightMapShape3D = HeightMapShape3D.new()
	field.update_map_data_from_image(tile, 0.0, 1.0 / pixel_size)
	var hull: CollisionShape3D = CollisionShape3D.new()
	hull.name = "Hull_%d_%d" % [first.x, first.y]
	hull.shape = field
	hull.scale = Vector3.ONE * pixel_size
	var middle: Vector2 = _corner + (Vector2(first) + Vector2.ONE * float(COLLISION_TILE) * 0.5) \
			* pixel_size
	hull.position = Vector3(middle.x, 0.0, middle.y)
	return hull

# One of the ground shader's authored values as the terrain's material holds it, or as the
# shader's own code sets it where the material does not, remembered until the material changes.
# The code is read rather than the rendering server asked (`shader_get_parameter_default()`),
# which answers nothing on the headless renderer the probes run on.
func _painted_value(called: StringName) -> Variant:
	if _painted.has(called):
		return _painted[called]
	var material: ShaderMaterial = paint
	var value: Variant = null
	if material != null and material.shader != null:
		value = material.get_shader_parameter(called)
		if value == null:
			value = Terrain._authored_default(material.shader, called)
	_painted[called] = value
	return value

# The value a shader's code gives one of its uniforms (`uniform vec4 name ... = vec4(...);`), as
# a colour for four numbers and a number for one; null where it gives none.
static func _authored_default(shader: Shader, called: StringName) -> Variant:
	var pattern: RegEx = RegEx.create_from_string(
			"uniform\\s+\\w+\\s+%s\\b[^=;]*=\\s*([^;]+);" % called)
	var found: RegExMatch = pattern.search(shader.code)
	if found == null:
		return null
	var said: String = found.get_string(1).strip_edges()
	var numbers: PackedFloat64Array = said.trim_prefix("vec4(").trim_suffix(")").split_floats(",")
	if said.begins_with("vec4(") and numbers.size() == 4:
		return Color(numbers[0], numbers[1], numbers[2], numbers[3])
	if said.is_valid_float():
		return float(said)
	return null

# One of the ground shader's authored colours as the shader receives it, in linear light (a
# `source_color` is written as picked, in sRGB); white where it has none.
func _painted_colour(called: StringName) -> Color:
	var value: Variant = _painted_value(called)
	return (value as Color).srgb_to_linear() if value is Color else Color.WHITE

# One of the ground shader's authored numbers, nothing where it has none.
func _painted_number(called: StringName) -> float:
	var value: Variant = _painted_value(called)
	return float(value) if value is float or value is int else 0.0
