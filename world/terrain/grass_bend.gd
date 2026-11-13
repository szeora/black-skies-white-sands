class_name GrassBend
extends ScrollingField

# Where grass has been pushed aside (assets/shaders/grass_bend.glsl): a square of the map round
# the party, each cell the way and how far the grass there leans. Every body's feet, knees and
# hips push the grass round them straight away from them as they pass, and it springs back over
# about a second once they have gone. The grass reads it through `bend_map` and `bend_area`.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: RDShaderFile = preload("res://assets/shaders/grass_bend.glsl")
const CELLS: int = 256
const SPAN: float = 32.0
const SPRING: float = 0.8
const STAMPS_MOST: int = 48
const LIMB_REACH: float = 0.45
const HIPS_REACH: float = 0.6
const PUSH: float = 0.35
const BODY_REACH: float = 2.0
const REACHED: Array[StringName] = [&"LeftFoot", &"RightFoot", &"LeftLowerLeg", &"RightLowerLeg",
		&"Hips"]

# -------------------------------------------------------------------------------------------------

var _gathered: PackedFloat32Array = PackedFloat32Array()
var _gathered_on: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# Follows someone, so the grass round them answers.
func follow(one: Node3D) -> void:
	focus = one
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The lean and its spring back (assets/shaders/grass_bend.glsl).
func _field_shader() -> RDShaderFile:
	return SHADER

# 256 cells a side.
func _cells() -> int:
	return CELLS

# 32 metres across, 12.5 cm a cell.
func _span() -> float:
	return SPAN

# Which way the grass leans, along x and along z.
func _field_format() -> RenderingDevice.DataFormat:
	return RenderingDevice.DATA_FORMAT_R32G32_SFLOAT

# The grass reads it through `bend_map`.
func _map_name() -> StringName:
	return &"bend_map"

# And finds where it lies through `bend_area`.
func _area_name() -> StringName:
	return &"bend_area"

# Up to 48 pushes a step, four numbers each.
func _stamp_room() -> Vector2i:
	return Vector2i(STAMPS_MOST, 4)

# How much of its lean the grass keeps a step: it springs back over about a second.
func _step_values() -> PackedFloat32Array:
	return PackedFloat32Array([exp(-STEP / SPRING), 0.0, 0.0, 0.0])

# Every body's feet, knees and hips inside the square, each pushing the grass round it, as four
# numbers each: where in cells of the square, how far round it pushes, and how hard. Only a
# body that stands in the square, or within a body's reach of it, is asked where its limbs
# are: asking has its whole skeleton worked out there and then, and asking everyone in the
# world sixty times a second was most of the frame (20 ms of 25 on the PC, by the bench). They
# are gathered once a frame however many steps the frame owes, since nobody moves between them.
func _gather_stamps(cell: float) -> PackedFloat32Array:
	if _gathered_on == Engine.get_process_frames():
		return _gathered
	_gathered_on = Engine.get_process_frames()
	var found: PackedFloat32Array = PackedFloat32Array()
	var near: float = BODY_REACH / cell
	for node: Node in get_tree().get_nodes_in_group(Avatar.GROUP):
		var figure: Avatar = node as Avatar
		if figure == null or not figure.is_visible_in_tree():
			continue
		var stands: Vector2 = Vector2(figure.global_position.x, figure.global_position.z) \
				/ cell - Vector2(_corner)
		if stands.x < -near or stands.y < -near or stands.x >= float(CELLS) + near \
				or stands.y >= float(CELLS) + near:
			continue
		var points: PackedVector3Array = figure.limbs()
		if points.is_empty():
			points = PackedVector3Array([figure.global_position])
		for index: int in range(mini(points.size(), REACHED.size())):
			var local: Vector2 = Vector2(points[index].x, points[index].z) / cell \
					- Vector2(_corner)
			if local.x < 0.0 or local.y < 0.0 or local.x >= float(CELLS) \
					or local.y >= float(CELLS) or found.size() >= STAMPS_MOST * 4:
				continue
			var hips: bool = REACHED[index] == &"Hips" or points.size() == 1
			found.append_array([local.x, local.y, (HIPS_REACH if hips else LIMB_REACH) / cell,
					PUSH])
	_gathered = found
	return found
