@tool
class_name WaterBody
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUP: StringName = &"waters"
const REACH: float = 20000.0
const SAMPLE_STEP: float = 4.0
const SWASH_TOP: float = 0.75
const SHEET_LIFT: float = 0.1
const FIELD_CELL: float = 4.0
const FIELD_REACH: float = 200.0
const RIVERS: StringName = &"rivers"
const CALM_EDGE: float = 6.0
const MOUTH_CALM: float = 32.0
const TIDE_CYCLES: float = 512.0
const WAVE_SPEED_SHALLOW: float = 2.0
const WAVE_SPEEDING: float = 20.0
const WAVE_REACH: float = 160.0
const SHOAL_DEPTH: float = 3.0
const SHOAL_MOST: float = 1.8
const BREAK_RATIO: float = 0.78
const SKY_NAMES: Dictionary[StringName, StringName] = {
	&"deep_tint": &"sky_deep", &"rim_tint": &"sky_rim", &"rim_fall": &"rim_fall",
	&"band_normal": &"band_normal", &"band_tint": &"band_tint", &"band_width": &"band_width",
	&"band_strength": &"band_strength", &"star_scale": &"star_scale", &"star_cut": &"star_cut",
	&"star_sigma": &"star_sigma", &"star_glow": &"star_glow", &"star_spread": &"star_spread",
	&"far_scale": &"far_scale", &"far_cut": &"far_cut", &"star_tint": &"star_tint",
	&"wash_strength": &"wash_strength", &"wash_scale": &"wash_scale",
	&"wash_cover": &"wash_cover", &"wash_deep": &"wash_deep", &"wash_violet": &"wash_violet",
	&"wash_rose": &"wash_rose", &"wash_pale": &"wash_pale", &"wash_dust": &"wash_dust",
	&"wash_drift": &"wash_drift",
	&"moon_size": &"moon_size", &"moon_apart": &"moon_apart", &"crescent": &"moon_crescent",
	&"hollow": &"moon_hollow", &"moon_tint": &"moon_tint",
}

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var level: float = -3.0:
	set = set_level
@export var size: Vector2 = Vector2.ZERO:
	set = set_size
@export var swash: float = 0.0
@export var wave_period: float = 7.0
@export var wave_spread: float = 0.02
@export var surf: float = 0.0
@export var paint: ShaderMaterial = null

# -------------------------------------------------------------------------------------------------

var tide: float = 0.0

var _paint: ShaderMaterial = null
var _surface: MeshInstance3D = null
var _shore: Image = null
var _shore_values: PackedFloat32Array = PackedFloat32Array()
var _shore_grid: Vector3 = Vector3.ZERO
var _calm: PackedFloat32Array = PackedFloat32Array()
var _parts: Array[Node] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The deepest water over a spot on the map among every water in the tree, as the height it rests
# at there and how deep it stands over the ground; -INF for both where there is none.
static func deepest_at(tree: SceneTree, x: float, z: float) -> Vector2:
	var found: Vector2 = Vector2(-INF, -INF)
	for node: Node in tree.get_nodes_in_group(GROUP):
		var body: WaterBody = node as WaterBody
		if body == null:
			continue
		var depth: float = body.depth_at(x, z)
		if depth > found.y:
			found = Vector2(body.surface_at(x, z), depth)
	return found

# Whether this water has no edge at all: the sea, which reaches the horizon.
func is_endless() -> bool:
	return size == Vector2.ZERO

# Whether a spot on the map lies inside this water's round edge, `size` across; the sea has none.
func covers(x: float, z: float) -> bool:
	if is_endless():
		return true
	var off: Vector2 = Vector2(x - global_position.x, z - global_position.z) / (size * 0.5)
	return off.length_squared() <= 1.0

# The height this water rests at over a spot on the map, before any wave.
func surface_at(_x: float, _z: float) -> float:
	return level

# Where the shore's waves stand over a spot of this water right now, exactly as its shader draws
# them (water.gdshader, whose constants these mirror): x how far the current wave is through its
# cycle, 0 the moment its crest arrives, and y how broken it is there, 0 whole to 1 broken;
# (1, 0) where no wave comes.
func wave_at(x: float, z: float) -> Vector2:
	var ahead: float = maxf(_shore_reach(x, z), 0.0)
	if surf <= 0.0 or _shore == null or ahead >= WAVE_REACH or calm_at(x, z) > 0.5:
		return Vector2(1.0, 0.0)
	var at: Vector2 = Vector2(x, z)
	var phase: float = tide / wave_period + ShaderNoise.value(at * wave_spread) * 2.0
	var travel: float = WAVE_SPEEDING / WAVE_SPEED_SHALLOW * log(1.0 + ahead / WAVE_SPEEDING)
	var wave: float = phase + travel / wave_period
	var depth: float = maxf(depth_at(x, z), 0.01)
	var strength: float = 0.6 + 0.4 * ShaderNoise.value(at / 30.0
			+ Vector2(floorf(wave) * 7.31, 3.7))
	var height: float = surf * strength * clampf(pow(SHOAL_DEPTH / maxf(depth, 0.05), 0.25),
			1.0, SHOAL_MOST)
	return Vector2(wave - floorf(wave), smoothstep(0.85, 1.1, height / (BREAK_RATIO * depth)))

# How calm this water lies at a spot of the map because a river runs into it there, 0 to 1: over a
# river's bed and on out past its mouth, where the sea breaks no waves, runs up no swash and
# foams at no edge, so the river's water merges into it; 0 anywhere else, and for a water with no
# waves.
func calm_at(x: float, z: float) -> float:
	if _calm.is_empty() or _shore == null:
		return 0.0
	var cell: Vector2i = Vector2i(((Vector2(x, z) - Vector2(_shore_grid.x, _shore_grid.y))
			/ _shore_grid.z).round())
	if cell.x < 0 or cell.y < 0 or cell.x >= _shore.get_width() or cell.y >= _shore.get_height():
		return 0.0
	return _calm[cell.y * _shore.get_width() + cell.x]

# Which way is out to sea from a spot, as a unit on the map, read off the shore field; toward +z
# where there is none.
func seaward_at(x: float, z: float) -> Vector2:
	if _shore == null:
		return Vector2(0.0, 1.0)
	var step: float = _shore_grid.z
	var rise: Vector2 = Vector2(_shore_reach(x + step, z) - _shore_reach(x - step, z),
			_shore_reach(x, z + step) - _shore_reach(x, z - step))
	return rise.normalized() if rise.length() > 0.0001 else Vector2(0.0, 1.0)

# The spots along this water's waterline where the ground rises out of it steeper than `slope`
# (metres up a metre in): rock the waves break against, or, with no slope at all (-INF), the
# whole waterline. Read off the shore field, one spot a cell at most, at the waterline itself;
# none for a water without waves.
func steep_waterline(slope: float) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	if _shore == null or terrain == null:
		return found
	var cell: float = _shore_grid.z
	var grid: Vector2i = _shore.get_size()
	for down: int in range(1, grid.y - 1):
		for across: int in range(1, grid.x - 1):
			var at: int = down * grid.x + across
			var reach: float = _shore_values[at]
			if reach < 0.0 or reach >= cell:
				continue
			var seaward: Vector2 = Vector2(_shore_values[at + 1] - _shore_values[at - 1],
					_shore_values[at + grid.x] - _shore_values[at - grid.x])
			if seaward.length() < 0.001:
				continue
			seaward = seaward.normalized()
			var spot: Vector2 = Vector2(_shore_grid.x, _shore_grid.y) \
					+ Vector2(across, down) * cell - seaward * reach
			var foot: float = terrain.height_at(spot.x, spot.y)
			var above: Vector2 = spot - seaward * 2.0
			if (terrain.height_at(above.x, above.y) - foot) / 2.0 > slope:
				found.append(Vector3(spot.x, level, spot.y))
	return found

# The rectangle of the map this water can reach, empty for the endless sea.
func extent() -> Rect2:
	if is_endless():
		return Rect2()
	return Rect2(Vector2(global_position.x, global_position.z) - size * 0.5, size)

# How deep this water stands over a spot on the map: negative on dry land, -INF outside it.
func depth_at(x: float, z: float) -> float:
	if terrain == null or not covers(x, z):
		return -INF
	return surface_at(x, z) - terrain.height_at(x, z)

# Whether the ground under every part of a turned rectangle stands clear of this water, by at
# least a margin.
func is_dry(centre: Vector3, yaw: float, area: Vector2, margin: float) -> bool:
	if terrain == null:
		return true
	if is_endless():
		return terrain.lowest_under(centre, yaw, area) >= level + margin
	if not extent().grow(area.length() * 0.5).has_point(Vector2(centre.x, centre.z)):
		return true
	var turn: Basis = Basis(Vector3.UP, yaw)
	var steps: Vector2i = Vector2i(maxi(ceili(area.x / SAMPLE_STEP), 1),
			maxi(ceili(area.y / SAMPLE_STEP), 1))
	for step_z: int in range(steps.y + 1):
		for step_x: int in range(steps.x + 1):
			var spot: Vector3 = centre + turn * Vector3(
					(float(step_x) / float(steps.x) - 0.5) * area.x, 0.0,
					(float(step_z) / float(steps.y) - 0.5) * area.y)
			if covers(spot.x, spot.z) \
					and terrain.height_at(spot.x, spot.z) < surface_at(spot.x, spot.z) + margin:
				return false
	return true

# Lays the water's surface.
func rebuild() -> void:
	for part: Node in _parts:
		if is_instance_valid(part):
			remove_child(part)
			part.queue_free()
	_parts.clear()
	_paint = paint.duplicate(true) as ShaderMaterial if paint != null else ShaderMaterial.new()
	for key: StringName in [&"level", &"swash", &"surf"]:
		_set_everywhere(key, get(key))
	_set_everywhere(&"swash_period", wave_period)
	_set_everywhere(&"swash_spread", wave_spread)
	_set_everywhere(&"open_water", 1.0 if surf > 0.0 else 0.0)
	_set_everywhere(&"sloped", false)
	_borrow_sky()
	if terrain != null:
		for one: ShaderMaterial in _passes():
			terrain.share_relief(one)
		if is_endless():
			terrain.set_shoreline(level, swash, wave_period, wave_spread)
			if surf > 0.0:
				_share_shore_field()
	_surface = MeshInstance3D.new()
	_surface.name = "Surface"
	_surface.mesh = _make_sheet()
	_surface.material_override = _paint
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_surface.top_level = true
	_attach(_surface)
	_place_surface()
	pass

# -------------------------------------------------------------------------------------------------

# Takes a new level for the water and rebuilds.
func set_level(value: float) -> void:
	level = value
	_refresh()
	pass

# Takes a new size for the water, across its round edge, zero for water without one, and
# rebuilds.
func set_size(value: Vector2) -> void:
	size = value
	_refresh()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the water once it enters the tree, after the terrain it reads, follows its node from then
# on, and joins the waters walkers ask about.
func _ready() -> void:
	add_to_group(GROUP)
	set_notify_transform(true)
	rebuild()
	pass

# Runs the waves' clock, which the water and the sand draw them by (the `tide_clock` shader
# global) and the splashes are timed by (wave_at()); only the sea has waves.
func _process(delta: float) -> void:
	if not is_endless() or swash <= 0.0:
		return
	tide = fmod(tide + delta, wave_period * TIDE_CYCLES)
	RenderingServer.global_shader_parameter_set(&"tide_clock", tide)
	pass

# Keeps the surface under the node when the node is moved.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and _surface != null:
		_place_surface()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Rebuilds after an export changes, but only once the water is in the tree.
func _refresh() -> void:
	if is_inside_tree():
		rebuild()
	pass

# Adds a built piece as an internal child, so the editor never saves it into the scene.
func _attach(part: Node) -> void:
	add_child(part, false, Node.INTERNAL_MODE_BACK)
	_parts.append(part)
	pass

# Every pass of the water's material: its own, and whatever is drawn after it.
func _passes() -> Array[ShaderMaterial]:
	var found: Array[ShaderMaterial] = []
	var one: Material = _paint
	while one is ShaderMaterial:
		found.append(one as ShaderMaterial)
		one = one.next_pass
	return found

# Sets one value on every pass of the water's material.
func _set_everywhere(key: StringName, value: Variant) -> void:
	for one: ShaderMaterial in _passes():
		one.set_shader_parameter(key, value)
	pass

# Copies the sky's colours and stars into the water, so what it gives back is the sky there is.
func _borrow_sky() -> void:
	var world: World3D = get_world_3d() if is_inside_tree() else null
	var setting: Environment = world.environment if world != null else null
	var sky: ShaderMaterial = setting.sky.sky_material as ShaderMaterial \
			if setting != null and setting.sky != null else null
	if sky == null:
		return
	for key: StringName in SKY_NAMES:
		var value: Variant = sky.get_shader_parameter(key)
		if value != null:
			_set_everywhere(SKY_NAMES[key], value)
	pass

# Hands the water how far every spot lies from its shore, which the waves come in along.
func _share_shore_field() -> void:
	var field: Image = terrain.distance_field(level, FIELD_CELL, FIELD_REACH)
	if field == null:
		return
	var corner: Vector2 = terrain.extent().position
	_shore = field
	_shore_values = field.get_data().to_float32_array()
	_shore_grid = Vector3(corner.x, corner.y,
			maxf(roundf(FIELD_CELL / terrain.pixel_size), 1.0) * terrain.pixel_size)
	_set_everywhere(&"shore_field", ImageTexture.create_from_image(field))
	_set_everywhere(&"shore_grid", _shore_grid)
	_calm = _calm_field(field.get_width(), field.get_height())
	_set_everywhere(&"river_calm", ImageTexture.create_from_image(Image.create_from_data(
			field.get_width(), field.get_height(), false, Image.FORMAT_RF, _calm.to_byte_array())))
	pass

# Where the rivers run into this water, on the shore field's grid (calm_at()): each river's bed
# stamped along its course and on out past its mouth the way it was flowing, fading out over
# `MOUTH_CALM` there and over `CALM_EDGE` beyond its banks. Rivers are found by their group, which
# they join on entering the tree, so the sea finds them however its siblings are ordered.
func _calm_field(across: int, down: int) -> PackedFloat32Array:
	var calm: PackedFloat32Array = PackedFloat32Array()
	calm.resize(across * down)
	var spacing: float = _shore_grid.z
	for node: Node in get_tree().get_nodes_in_group(RIVERS):
		var river: River = node as River
		if river == null or river == self or river.course == null \
				or river.course.point_count < 2:
			continue
		var length: float = river.course.get_baked_length()
		var mouth: Vector3 = river.to_global(river.course.sample_baked(length, true))
		var before: Vector3 = river.to_global(river.course.sample_baked(maxf(length - spacing,
				0.0), true))
		var onward: Vector3 = Vector3(mouth.x - before.x, 0.0, mouth.z - before.z).normalized()
		var steps: int = ceili((length + MOUTH_CALM) / (spacing * 0.5))
		for step: int in range(steps + 1):
			var along: float = float(step) * spacing * 0.5
			var spot: Vector3 = mouth + onward * (along - length)
			var strength: float = 1.0 - (along - length) / MOUTH_CALM
			if along <= length:
				spot = river.to_global(river.course.sample_baked(along, true))
				strength = 1.0
			_stamp_calm(calm, across, down, Vector2(spot.x, spot.z), river.width * 0.5,
					strength)
	return calm

# Stamps one disc of calm into the field: full across a half-width, fading out over `CALM_EDGE`.
func _stamp_calm(calm: PackedFloat32Array, across: int, down: int, middle: Vector2,
		half: float, strength: float) -> void:
	var spacing: float = _shore_grid.z
	var reach: float = half + CALM_EDGE
	var centre: Vector2 = (middle - Vector2(_shore_grid.x, _shore_grid.y)) / spacing
	var span: int = ceili(reach / spacing)
	for row: int in range(maxi(floori(centre.y) - span, 0), mini(ceili(centre.y) + span + 1,
			down)):
		for column: int in range(maxi(floori(centre.x) - span, 0), mini(ceili(centre.x) + span
				+ 1, across)):
			var gap: float = Vector2(float(column), float(row)).distance_to(centre) * spacing
			var value: float = strength * (1.0 - smoothstep(half, reach, gap))
			var index: int = row * across + column
			calm[index] = maxf(calm[index], value)
	pass

# How far a spot lies seaward of the shore, in metres, read off the shore field between its
# samples the way the shader's filter reads it; below zero inland. It reads the field's numbers
# straight: through get_pixel, the seagrass along a continent's coast took seconds to lay.
func _shore_reach(x: float, z: float) -> float:
	if _shore == null:
		return -1.0
	var place: Vector2 = (Vector2(x, z) - Vector2(_shore_grid.x, _shore_grid.y)) / _shore_grid.z
	var width: int = _shore.get_width()
	var most: Vector2i = _shore.get_size() - Vector2i.ONE
	var low: Vector2i = Vector2i(clampi(floori(place.x), 0, most.x),
			clampi(floori(place.y), 0, most.y))
	var high: Vector2i = Vector2i(mini(low.x + 1, most.x), mini(low.y + 1, most.y))
	var part: Vector2 = (place - Vector2(low)).clamp(Vector2.ZERO, Vector2.ONE)
	var top: float = lerpf(_shore_values[low.y * width + low.x],
			_shore_values[low.y * width + high.x], part.x)
	var bottom: float = lerpf(_shore_values[high.y * width + low.x],
			_shore_values[high.y * width + high.x], part.x)
	return lerpf(top, bottom, part.y)

# The sheet the water is drawn on: one flat plane, across its round edge or to the horizon.
func _make_sheet() -> Mesh:
	var sheet: PlaneMesh = PlaneMesh.new()
	sheet.size = size if not is_endless() else Vector2.ONE * REACH * 2.0
	return sheet

# Stands the surface a little over the water, or at the highest a wave carries it, level with the
# node on the map, and tells the shader where its round edge now lies. Drawn over the water, the
# sheet is never pierced by the ground's triangles, so the shader's own smooth waterline shows.
func _place_surface() -> void:
	_surface.global_transform = Transform3D(Basis(), Vector3(global_position.x,
			level + maxf(swash * SWASH_TOP, SHEET_LIFT), global_position.z))
	_set_everywhere(&"bounds", Vector4(global_position.x, global_position.z, size.x * 0.5,
			size.y * 0.5))
	pass
