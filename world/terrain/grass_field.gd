@tool
class_name GrassField
extends Node3D

# Grass on the land, laid the way Breath of the Wild and Ghost of Tsushima lay theirs: one
# continuous field of blades round the camera instead of tufts scattered once over the whole
# island. Where it grows is either the ground map's life (for a green biome, the ground turning to
# soil under it) or a mask of its own handed to it (`set_mask()`: on this island, the blue grass
# BranchingGrowth spreads from the Tower, lying on the sand). The land is cut into square tiles; at
# load the field notes every tile with any grass in it, and whenever the camera moves or turns it
# draws the tiles in view in three rings: the closest, round the party, with the densest mesh of
# curved blades; the rest of the near ones with every other one of those blades, straight and
# wider, so they cover the ground about as thickly for far fewer vertices (what grass costs is its
# vertices, drawn or folded); and the far ones with a sparse, plainer mesh of wider blades still.
# The close ring turns into the near one blade by blade before its edge (the shader's `handover`),
# so a tile passing between them changes nothing on screen; the near ring dithers into the far.
# Every tile of a ring draws the same mesh; each blade works out in the shader
# (assets/shaders/meadow.gdshader) whether it grows, how high the ground under it is, and how it
# looks and moves, so no blade is ever stored and the cost is only what is in view. The tiles are
# never interpolated between physics steps: they are handed out afresh as the camera moves, and
# an interpolated tile slid across from the one it was last frame, flashing the grass. The look
# comes from a Flora resource, its density the blades a square metre where the grass grows fullest.
# It runs in the editor too, round the editor's camera, so grass shows while the terrain painter
# lays life on the ground (`refresh()`); a field that grows only from a mask grows nothing there,
# since its mask is handed to it only in the game.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Subset { ALL, CHECKERED, MARKED }

# -------------------------------------------------------------------------------------------------

const SHADER: Shader = preload("res://assets/shaders/meadow.gdshader")
const TILE: float = 2.0
const BLOCK: int = 8
const NEAR_TO: float = 42.0
const FAR_FROM: float = 36.0
const FAR_TO: float = 100.0
const FADE_OVER: float = 6.0
const EYE_CLEAR: float = 0.75
const EYE_FADE: float = 1.25
const CLOSE_TO: float = 20.0
const NEAR_WIDER: float = 2.0
const FAR_SHARE: float = 0.125
const FAR_WIDER: float = 3.0
const SEGMENTS_CLOSE: int = 2
const SEGMENTS_NEAR: int = 1
const SEGMENTS_FAR: int = 1
const TILES_MOST: int = 4096
const RESELECT: float = 1.0
const RETURN: float = 0.02
const ROCK_FROM: float = 0.25
const DAMP_MOST: float = 0.55
const SEED: int = 5113
const CLOSE_FROM: float = 16.0

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var sea: WaterBody = null
@export var grass: Flora = null
@export var density: float = 1.0
@export var grows_from: float = 0.12
@export var grows_full: float = 0.75
@export var grows_most: float = 2.0
@export var masked_only: bool = false
@export var regions: Vector2 = Vector2(-1.0, 2.0)
@export var reach: float = 1.0
@export var blend: float = 0.0

# -------------------------------------------------------------------------------------------------

var tiles: int = 0
var drawn: Vector3i = Vector3i.ZERO

var _map: Image = null
var _map_bytes: PackedByteArray = PackedByteArray()
var _mask: Image = null
var _mask_texture: ImageTexture = null
var _mask_area: Rect2 = Rect2()
var _blocks: Dictionary[Vector2i, PackedVector3Array] = {}
var _block_heights: Dictionary[Vector2i, Vector2] = {}
var _block_corner: Vector2 = Vector2.ZERO
var _close: MultiMesh = null
var _near: MultiMesh = null
var _far: MultiMesh = null
var _close_buffer: PackedFloat32Array = PackedFloat32Array()
var _near_buffer: PackedFloat32Array = PackedFloat32Array()
var _far_buffer: PackedFloat32Array = PackedFloat32Array()
var _eye: Vector3 = Vector3.INF
var _gaze: Vector3 = Vector3.ZERO

# =================================================================================================
# METHODS
# =================================================================================================

# How much grass grows at a spot of the map, 0 to 1, read the way the shader reads it: as the
# mask says, or as alive as the ground map says without one; none on rock, on wet ground or under
# the sea.
func richness_at(x: float, z: float) -> float:
	if _map == null or terrain == null:
		return 0.0
	var corner: Vector2 = terrain.extent().position
	var pixel: Vector2i = Vector2i(((Vector2(x, z) - corner) / terrain.pixel_size).round())
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= _map.get_width() or pixel.y >= _map.get_height():
		return 0.0
	var laid: Color = _map.get_pixel(pixel.x, pixel.y)
	var level: float = sea.level if sea != null else -INF
	if terrain.height_at(x, z) < level + 0.1:
		return 0.0
	var grows: float = _mask_at(Vector2(x, z)) if _mask != null else laid.b \
			* (1.0 if laid.a >= regions.x and laid.a <= regions.y else 0.0)
	return smoothstep(grows_from, grows_full, grows) \
			* (1.0 - smoothstep(ROCK_FROM - 0.1, ROCK_FROM, laid.r)) \
			* (1.0 - smoothstep(DAMP_MOST - 0.1, DAMP_MOST, laid.g))

# Grows the grass where a mask says rather than where the ground map's life does: one float a
# pixel over `area` of the map, 0 for none. Handed over before the field lays itself.
func set_mask(image: Image, area: Rect2) -> void:
	_mask = image
	_mask_area = area
	pass

# Lays the field again over a ground map just painted (the image, and the texture the ground shows
# it with), so the grass follows the paint.
func refresh(map: Image, shown: Texture2D) -> void:
	if _close == null or _mask != null:
		return
	_map = map.duplicate() as Image
	_map.clear_mipmaps()
	_map.convert(Image.FORMAT_RGBA8)
	_map_bytes = _map.get_data()
	_blocks.clear()
	_block_heights.clear()
	tiles = 0
	_note_tiles()
	for part: MultiMesh in [_close, _near, _far]:
		var paint: ShaderMaterial = (_part_of(part)).material_override as ShaderMaterial
		paint.set_shader_parameter(&"ground_map", shown)
	_eye = Vector3.INF
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lays the field out once the whole scene is ready, the ground map in its final form included,
# drawn as far as the chosen graphics quality asks (Settings.draw_reach(), all of it in the
# editor).
func _ready() -> void:
	if terrain == null or grass == null or (masked_only and Engine.is_editor_hint()):
		return
	if not Engine.is_editor_hint():
		reach *= Settings.draw_reach()
	_lay.call_deferred()
	pass

# Draws the tiles in view again whenever the camera has moved or turned enough to change them.
func _process(_delta: float) -> void:
	if _close == null:
		return
	var eye: Camera3D = terrain.viewing_camera()
	if eye == null:
		return
	var seat: Transform3D = eye.get_camera_transform()
	var gaze: Vector3 = -seat.basis.z
	if seat.origin.distance_to(_eye) < RESELECT and gaze.distance_to(_gaze) < RETURN:
		return
	_eye = seat.origin
	_gaze = gaze
	_select(eye.get_frustum())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Notes every tile of the land with any life in it, by blocks of tiles, and makes the two meshes
# and materials the field is drawn with.
func _lay() -> void:
	_map = terrain.ground_image()
	if _map == null:
		return
	_map_bytes = _map.get_data()
	if _mask != null:
		_mask_texture = ImageTexture.create_from_image(_mask)
		_note_masked_tiles()
	elif not masked_only:
		_note_tiles()
	var close_paint: ShaderMaterial = _paint(Vector4(EYE_CLEAR, EYE_CLEAR + EYE_FADE, 1000.0,
			1001.0), false)
	close_paint.set_shader_parameter(&"handover", Vector3(CLOSE_FROM, CLOSE_TO, NEAR_WIDER))
	var near_paint: ShaderMaterial = _paint(Vector4(-1.0, 0.0, NEAR_TO * reach - FADE_OVER,
			NEAR_TO * reach), false)
	var far_paint: ShaderMaterial = _paint(Vector4(FAR_FROM * reach, FAR_FROM * reach + FADE_OVER,
			FAR_TO * reach - FADE_OVER * 2.0, FAR_TO * reach), true)
	var blades: int = maxi(roundi(grass.density * float(grass.blades) * TILE * TILE * density), 1)
	_close = _field_part("Close", _tile_mesh(blades, SEGMENTS_CLOSE, 1.0, Subset.MARKED),
			close_paint)
	_near = _field_part("Near", _tile_mesh(blades, SEGMENTS_NEAR, NEAR_WIDER, Subset.CHECKERED),
			near_paint)
	_far = _field_part("Far", _tile_mesh(maxi(roundi(float(blades) * FAR_SHARE), 1),
			SEGMENTS_FAR, FAR_WIDER, Subset.ALL), far_paint)
	_close_buffer.resize(TILES_MOST * 12)
	_near_buffer.resize(TILES_MOST * 12)
	_far_buffer.resize(TILES_MOST * 12)
	pass

# Walks the ground map a tile at a time and keeps each tile that holds life enough for grass above
# the sea: a mip of the map that averages each tile's pixels picks the tiles worth a look (against
# half the life grass needs, so a thin line of life is never missed), a tile whose average alone
# is enough is kept at once, and for the rest the most life in any of a tile's own pixels decides
# (so ground alive enough for soil but not for grass holds none).
func _note_tiles() -> void:
	var step: int = maxi(roundi(TILE / terrain.pixel_size), 1)
	var level: int = roundi(log(float(step)) / log(2.0))
	var coarse: Image = _map.duplicate() as Image
	coarse.generate_mipmaps()
	var size: Vector2i = Vector2i(maxi(coarse.get_width() >> level, 1),
			maxi(coarse.get_height() >> level, 1))
	var data: PackedByteArray = coarse.get_data()
	var start: int = coarse.get_mipmap_offset(level) if level > 0 else 0
	var floor_level: float = sea.level + 0.1 if sea != null else -INF
	var tile_size: float = terrain.pixel_size * float(step)
	_block_corner = terrain.extent().position - Vector2.ONE * terrain.pixel_size * 0.5
	for down: int in range(size.y):
		for across: int in range(size.x):
			var at: int = start + (down * size.x + across) * 4
			if data[at + 2] < maxi(roundi(grows_from * 127.0), 2) \
					or data[at] > roundi(ROCK_FROM * 255.0) or data[at + 1] > 240 \
					or data[at + 3] < roundi((regions.x - 0.1) * 255.0) \
					or data[at + 3] > roundi((regions.y + 0.1) * 255.0):
				continue
			if data[at + 2] < roundi(grows_from * 255.0) \
					and _most_life(Vector2i(across, down) * step, step) < grows_from:
				continue
			var origin: Vector2 = _block_corner + Vector2(float(across), float(down)) * tile_size
			var middle: Vector2 = origin + Vector2.ONE * tile_size * 0.5
			var ground: float = terrain.height_at(middle.x, middle.y)
			if ground < floor_level - 1.0:
				continue
			@warning_ignore("integer_division")
			_add_tile(Vector2i(across / BLOCK, down / BLOCK), origin, ground)
	pass

# The most life in any pixel of the ground map in a square `step` pixels a side from a corner.
func _most_life(corner: Vector2i, step: int) -> float:
	var most: int = 0
	var width: int = _map.get_width()
	for row: int in range(corner.y, mini(corner.y + step, _map.get_height())):
		for column: int in range(corner.x, mini(corner.x + step, width)):
			most = maxi(most, _map_bytes[(row * width + column) * 4 + 2])
	return float(most) / 255.0

# Walks the mask a pixel at a time and keeps each tile, on the same grid as the ground map's,
# that holds any of it.
func _note_masked_tiles() -> void:
	_block_corner = terrain.extent().position - Vector2.ONE * terrain.pixel_size * 0.5
	var pixel: Vector2 = _mask_area.size / Vector2(_mask.get_size())
	var noted: Dictionary[Vector2i, bool] = {}
	for row: int in range(_mask.get_height()):
		for column: int in range(_mask.get_width()):
			if _mask.get_pixel(column, row).r <= 0.02:
				continue
			var spot: Vector2 = _mask_area.position + (Vector2(column, row) + Vector2.ONE * 0.5) \
					* pixel
			noted[Vector2i(((spot - _block_corner) / TILE).floor())] = true
	for cell: Vector2i in noted:
		var origin: Vector2 = _block_corner + Vector2(cell) * TILE
		var middle: Vector2 = origin + Vector2.ONE * TILE * 0.5
		@warning_ignore("integer_division")
		_add_tile(Vector2i(cell.x / BLOCK, cell.y / BLOCK), origin,
				terrain.height_at(middle.x, middle.y))
	pass

# What the mask holds at a spot of the map, 0 outside it.
func _mask_at(spot: Vector2) -> float:
	var pixel: Vector2i = Vector2i(((spot - _mask_area.position) / _mask_area.size
			* Vector2(_mask.get_size())).floor())
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= _mask.get_width() or pixel.y >= _mask.get_height():
		return 0.0
	return _mask.get_pixel(pixel.x, pixel.y).r

# Keeps one tile in its block, widening the block's heights to take it in.
func _add_tile(key: Vector2i, origin: Vector2, ground: float) -> void:
	if not _blocks.has(key):
		_blocks[key] = PackedVector3Array()
		_block_heights[key] = Vector2(ground, ground)
	_blocks[key].append(Vector3(origin.x, ground, origin.y))
	_block_heights[key] = Vector2(minf(_block_heights[key].x, ground),
			maxf(_block_heights[key].y, ground))
	tiles += 1
	pass

# Picks the tiles in view for the close, the near and the far meshes, by blocks: only the blocks
# within the far reach of the eye are looked up, and one out of the view is passed over whole.
func _select(view: Array[Plane]) -> void:
	var counts: Vector3i = Vector3i.ZERO
	var block_span: float = TILE * float(BLOCK)
	var reach_most: float = FAR_TO * reach + block_span
	var first: Vector2i = Vector2i(((Vector2(_eye.x, _eye.z) - Vector2.ONE * reach_most
			- _block_corner) / block_span).floor())
	var last: Vector2i = Vector2i(((Vector2(_eye.x, _eye.z) + Vector2.ONE * reach_most
			- _block_corner) / block_span).floor())
	for down: int in range(first.y, last.y + 1):
		for across: int in range(first.x, last.x + 1):
			var key: Vector2i = Vector2i(across, down)
			if _blocks.has(key) and _block_seen(key, _block_heights[key], block_span, view):
				counts = _select_block(key, counts)
	_close.buffer = _close_buffer
	_close.visible_instance_count = counts.x
	_near.buffer = _near_buffer
	_near.visible_instance_count = counts.y
	_far.buffer = _far_buffer
	_far.visible_instance_count = counts.z
	drawn = counts
	pass

# Writes the tiles of one block into the close, the near and the far meshes by their distance
# from the eye, a tile in both the near and the far where they dither into each other, and hands
# back how many each now holds.
func _select_block(key: Vector2i, counts: Vector3i) -> Vector3i:
	var held: Vector3i = counts
	for origin: Vector3 in _blocks[key]:
		var gap: float = (origin + Vector3(TILE * 0.5, 0.0, TILE * 0.5)).distance_to(_eye)
		if gap < CLOSE_TO + TILE:
			if held.x < TILES_MOST:
				_write_tile(_close_buffer, held.x, origin)
				held.x += 1
		elif gap < NEAR_TO * reach + TILE and held.y < TILES_MOST:
			_write_tile(_near_buffer, held.y, origin)
			held.y += 1
		if gap > FAR_FROM * reach - TILE and gap < FAR_TO * reach + TILE \
				and held.z < TILES_MOST:
			_write_tile(_far_buffer, held.z, origin)
			held.z += 1
	return held

# Whether any of a block could be in view and within the far reach of the eye: its box, from the
# lowest to the highest of its tiles, grown by a margin for the ground between tile middles and
# the blades' height and lean.
func _block_seen(key: Vector2i, heights: Vector2, span: float, view: Array[Plane]) -> bool:
	var key_corner: Vector2 = _block_corner + Vector2(key) * span
	var middle: Vector2 = key_corner + Vector2.ONE * span * 0.5
	if Vector2(middle.x - _eye.x, middle.y - _eye.z).length() > FAR_TO * reach + span:
		return false
	var low: Vector3 = Vector3(key_corner.x - 1.0, heights.x - 1.5, key_corner.y - 1.0)
	var high: Vector3 = Vector3(key_corner.x + span + 1.0, heights.y + 2.0,
			key_corner.y + span + 1.0)
	for plane: Plane in view:
		var nearest: Vector3 = Vector3(low.x if plane.normal.x > 0.0 else high.x,
				low.y if plane.normal.y > 0.0 else high.y,
				low.z if plane.normal.z > 0.0 else high.z)
		if plane.distance_to(nearest) > 0.0:
			return false
	return true

# Writes one tile's place into a buffer of transforms, a plain translation to its corner.
func _write_tile(buffer: PackedFloat32Array, index: int, origin: Vector3) -> void:
	var at: int = index * 12
	buffer[at] = 1.0
	buffer[at + 1] = 0.0
	buffer[at + 2] = 0.0
	buffer[at + 3] = origin.x
	buffer[at + 4] = 0.0
	buffer[at + 5] = 1.0
	buffer[at + 6] = 0.0
	buffer[at + 7] = origin.y
	buffer[at + 8] = 0.0
	buffer[at + 9] = 0.0
	buffer[at + 10] = 1.0
	buffer[at + 11] = origin.z
	pass

# One half of the field: a MultiMesh of tiles sharing a mesh and a material, none drawn yet.
func _field_part(title: String, mesh: ArrayMesh, paint: ShaderMaterial) -> MultiMesh:
	var many: MultiMesh = MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = TILES_MOST
	many.visible_instance_count = 0
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.name = title
	shown.multimesh = many
	shown.material_override = paint
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(shown, false, Node.INTERNAL_MODE_BACK)
	return many

# The instance a half of the field is drawn by.
func _part_of(part: MultiMesh) -> MultiMeshInstance3D:
	for child: Node in get_children(true):
		var shown: MultiMeshInstance3D = child as MultiMeshInstance3D
		if shown != null and shown.multimesh == part:
			return shown
	return null

# The material one half of the field is drawn with: the field's shader, given the grass's look,
# the terrain's heights and ground map, and the distances it shows between.
func _paint(shown_between: Vector4, flipped: bool) -> ShaderMaterial:
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = SHADER
	terrain.share_relief(paint)
	paint.set_shader_parameter(&"ground_map", terrain.ground_map)
	if _mask != null:
		paint.set_shader_parameter(&"masked", true)
		paint.set_shader_parameter(&"growth_mask", _mask_texture)
		paint.set_shader_parameter(&"mask_area", Vector4(_mask_area.position.x,
				_mask_area.position.y, _mask_area.size.x, _mask_area.size.y))
	paint.set_shader_parameter(&"regions", regions)
	paint.set_shader_parameter(&"life_from", grows_from)
	paint.set_shader_parameter(&"life_full", grows_full)
	paint.set_shader_parameter(&"life_most", grows_most)
	paint.set_shader_parameter(&"rock_from", ROCK_FROM)
	paint.set_shader_parameter(&"damp_most", DAMP_MOST)
	paint.set_shader_parameter(&"sea_level", sea.level if sea != null else -1000.0)
	paint.set_shader_parameter(&"root_tint", grass.root_tint)
	paint.set_shader_parameter(&"tip_tint", grass.tip_tint)
	paint.set_shader_parameter(&"dry_tint", grass.dry_tint)
	paint.set_shader_parameter(&"blade_height", grass.height)
	paint.set_shader_parameter(&"blade_width", grass.width)
	paint.set_shader_parameter(&"height_swing", grass.height_swing)
	paint.set_shader_parameter(&"lean", grass.lean)
	paint.set_shader_parameter(&"sway", grass.sway)
	paint.set_shader_parameter(&"flutter", grass.flutter)
	paint.set_shader_parameter(&"motion", int(Flora.Motion.WIND))
	paint.set_shader_parameter(&"shown_between", shown_between)
	paint.set_shader_parameter(&"dither_flipped", flipped)
	paint.set_shader_parameter(&"blend", blend)
	return paint

# One tile's mesh: blades spread evenly over the tile (one to each cell of a grid, jittered in
# it), each a strip of `segments` rows running 0 at its root to 1 at its tip, which is a single
# point since a blade tapers to nothing there, carrying where it stands in the tile, which way it
# faces and how tall it is (CUSTOM0), and how wide, how far it leans, whether it is an extra and
# its luck (CUSTOM1), for the shader to build it from. The same count lays the same blades, so
# `CHECKERED` keeps every other cell's and `MARKED` keeps them all, marking the others as extras.
func _tile_mesh(blades: int, segments: int, wider: float, subset: Subset) -> ArrayMesh:
	var luck: RandomNumberGenerator = RandomNumberGenerator.new()
	luck.seed = SEED + blades
	var side: int = ceili(sqrt(float(blades)))
	var cell: float = TILE / float(side)
	var build: SurfaceTool = SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	build.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	build.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var first: int = 0
	for index: int in range(blades):
		@warning_ignore("integer_division")
		var spot: Vector2 = (Vector2(float(index % side), float(index / side))
				+ Vector2(luck.randf(), luck.randf())) * cell
		var stand: Color = Color(spot.x, spot.y, luck.randf_range(0.0, TAU),
				luck.randf_range(0.7, 1.3))
		@warning_ignore("integer_division")
		var extra: bool = (index % side + index / side) % 2 == 1
		var shape: Color = Color(luck.randf_range(0.7, 1.3) * wider, luck.randf_range(-0.4, 0.4),
				1.0 if extra and subset == Subset.MARKED else 0.0, luck.randf())
		if extra and subset == Subset.CHECKERED:
			continue
		for row: int in range(segments + 1):
			var columns: PackedFloat32Array = PackedFloat32Array([0.5])
			if row < segments:
				columns = PackedFloat32Array([0.0, 1.0])
			for column: float in columns:
				build.set_custom(0, stand)
				build.set_custom(1, shape)
				build.set_uv(Vector2(column, float(row) / float(segments)))
				build.set_normal(Vector3.UP)
				build.add_vertex(Vector3(spot.x, 0.0, spot.y))
		for row: int in range(segments):
			var base: int = first + row * 2
			build.add_index(base)
			build.add_index(base + 2)
			build.add_index(base + 1)
			if row < segments - 1:
				build.add_index(base + 1)
				build.add_index(base + 2)
				build.add_index(base + 3)
		first += segments * 2 + 1
	var mesh: ArrayMesh = build.commit()
	mesh.custom_aabb = AABB(Vector3(-1.0, -10.0, -1.0), Vector3(TILE + 2.0, 20.0, TILE + 2.0))
	return mesh
