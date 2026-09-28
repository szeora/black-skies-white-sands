class_name WaterRipples
extends ScrollingField

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: RDShaderFile = preload("res://assets/shaders/ripples.glsl")
const CELLS: int = 512
const SPAN: float = 32.0
const RING_SPEED: float = 2.0
const KEEP: float = 0.985
const STAMPS_MOST: int = 64
const LIMB_REACH: float = 0.14
const LIMB_PRESS: float = 0.0006
const PLUNGE_PRESS: float = 0.003
const SURFACE_BAND: float = 0.3
const BODY_REACH: float = 0.3
const BODY_PRESS: float = 0.0002
const FIDGET: float = 0.00015
const FIDGET_RATE: float = 3.0
const WADE_FROM: float = 0.05
const FOAM_GAIN: float = 2.5
const FOAM_KEEP: float = 0.99
const LEAP: float = 1.0

# -------------------------------------------------------------------------------------------------

var waters: Array[WaterBody] = []

var _clock: float = 0.0
var _pressed: PackedFloat32Array = PackedFloat32Array()
var _limbs_were: Dictionary[int, Vector3] = {}
var _sampled: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# Starts following someone across these waters, so the rings walkers leave near them show.
func watch(bodies: Array[WaterBody], leader: Node3D) -> void:
	waters = bodies
	focus = leader
	pass

# Presses the water for the next step at a spot on the map, over a reach and by a depth in metres,
# for whatever stirs it that is not a walker.
func press(spot: Vector2, reach: float, depth: float) -> void:
	_pressed.append_array([spot.x, spot.y, reach, depth])
	pass

# How deep the water stands over a spot on the map, in whichever water is deepest there.
func depth_at(spot: Vector2) -> float:
	var deepest: float = -INF
	for body: WaterBody in waters:
		deepest = maxf(deepest, body.depth_at(spot.x, spot.y))
	return deepest

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The wave equation (assets/shaders/ripples.glsl).
func _field_shader() -> RDShaderFile:
	return SHADER

# 512 cells a side.
func _cells() -> int:
	return CELLS

# 32 metres across.
func _span() -> float:
	return SPAN

# The water's height now and a step ago, and its foam.
func _field_format() -> RenderingDevice.DataFormat:
	return RenderingDevice.DATA_FORMAT_R32G32B32A32_SFLOAT

# The water reads the rings through `ripple_map`.
func _map_name() -> StringName:
	return &"ripple_map"

# And finds where they lie through `ripple_area`.
func _area_name() -> StringName:
	return &"ripple_area"

# Up to 64 presses a step, four numbers each.
func _stamp_room() -> Vector2i:
	return Vector2i(STAMPS_MOST, 4)

# How far a ring runs in a step, squared in cells, how much of its height it keeps, how much foam
# a press raises and how much of its foam the water keeps a step.
func _step_values() -> PackedFloat32Array:
	var reach: float = RING_SPEED * STEP / cell_size()
	return PackedFloat32Array([reach * reach, KEEP, FOAM_GAIN, FOAM_KEEP])

# Everything pressing the water this step, as four numbers each: where in cells of the square,
# how far round it presses, and how hard. A body moves the water with its limbs (_limb_stamps()),
# and whatever else stirs it presses it through press().
func _gather_stamps(cell: float) -> PackedFloat32Array:
	_clock += STEP
	var found: PackedFloat32Array = PackedFloat32Array()
	var frame: int = Engine.get_process_frames()
	if frame != _sampled:
		_sampled = frame
		for node: Node in get_tree().get_nodes_in_group(Avatar.GROUP):
			var figure: Avatar = node as Avatar
			if figure != null and figure.is_visible_in_tree():
				_limb_stamps(figure, cell, found)
	for index: int in range(0, _pressed.size(), 4):
		if found.size() >= STAMPS_MOST * 4:
			break
		var local: Vector2 = Vector2(_pressed[index], _pressed[index + 1]) / cell - Vector2(_corner)
		found.append_array([local.x, local.y, _pressed[index + 2] / cell, _pressed[index + 3]])
	_pressed.clear()
	return found

# How one body moves the water this frame: each limb near the surface pushes it as hard as the
# limb moves through it, one coming down into the water from above plunges a ring out, and the
# hips stir a low wake and fidget once the water has come up to them. A body with no limbs to
# follow (a capsule) presses where it stands, as its hips would. A limb that jumped further than
# LEAP in a frame was set down there, not moved, and presses nothing.
func _limb_stamps(figure: Avatar, cell: float, found: PackedFloat32Array) -> void:
	var middle: Vector3 = figure.global_position
	var water: Vector2 = WaterBody.deepest_at(get_tree(), middle.x, middle.z)
	if water.y < WADE_FROM:
		return
	var points: PackedVector3Array = figure.limbs()
	var hips: int = Avatar.LIMBS.find(&"Hips")
	if points.is_empty():
		points = PackedVector3Array([middle + Vector3.UP * 0.9])
		hips = 0
	var elapsed: float = maxf(get_process_delta_time(), STEP)
	for index: int in range(points.size()):
		var point: Vector3 = points[index]
		var key: int = figure.get_instance_id() * 8 + index
		var was: Vector3 = _limbs_were.get(key, point)
		_limbs_were[key] = point
		if was.distance_to(point) > LEAP:
			continue
		var local: Vector2 = Vector2(point.x, point.z) / cell - Vector2(_corner)
		if local.x < 0.0 or local.y < 0.0 or local.x >= float(CELLS) \
				or local.y >= float(CELLS) or found.size() >= STAMPS_MOST * 4:
			continue
		var under: float = water.x - point.y
		var speed: float = Walker.flat(point - was).length() / elapsed
		var pressure: float = 0.0
		if under > -0.05:
			pressure += LIMB_PRESS * speed * exp(-maxf(under, 0.0) / SURFACE_BAND)
		if was.y > water.x and point.y <= water.x:
			pressure += PLUNGE_PRESS * (was.y - point.y) / elapsed
		var reach: float = LIMB_REACH
		if index == hips and under > 0.0:
			pressure = maxf(pressure * 0.3, BODY_PRESS * speed) \
					+ FIDGET * sin(_clock * FIDGET_RATE + float(figure.get_instance_id() % 7))
			reach = BODY_REACH
		if absf(pressure) > 0.00001:
			found.append_array([local.x, local.y, reach / cell, pressure])
	pass
