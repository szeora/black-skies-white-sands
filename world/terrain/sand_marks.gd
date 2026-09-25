class_name SandMarks
extends ScrollingField

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: RDShaderFile = preload("res://assets/shaders/sand_marks.glsl")
const CELLS: int = 1024
const SPAN: float = 48.0
const FADE: float = 12.0
const STAMPS_MOST: int = 24
const PRINT_LENGTH: float = 0.19
const PRINT_WIDTH: float = 0.1
const PRINT_DEPTH: float = 1.0
const PRINT_RIM: float = 0.28
const PLANT_HEIGHT: float = 0.12
const LIFT_HEIGHT: float = 0.18
const DRY_BELOW: float = 0.05
const PUFF_RISE: float = 0.6
const PUFF_KICK: float = 0.9
const PUFFS_MOST: int = 3
const PUFF_SPREAD: float = 0.5
const GRAINS_MOST: int = 14
const GRAIN_KICK: float = 1.6
const GRAIN_RISE: float = 1.4

# -------------------------------------------------------------------------------------------------

@export var puffs: GPUParticles3D = null
@export var grains: GPUParticles3D = null

# -------------------------------------------------------------------------------------------------

var rolls: RandomNumberGenerator = RandomNumberGenerator.new()

var _planted: Dictionary[int, bool] = {}
var _prints: PackedFloat32Array = PackedFloat32Array()

# =================================================================================================
# METHODS
# =================================================================================================

# Follows someone, so the marks round them show: the leader walking, or a fight's middle.
func follow(one: Node3D) -> void:
	focus = one
	pass

# The prints pressed since the last step, eight numbers each: the middle on the map, the way the
# foot pointed, its half length and half width, how deep and how high its rim.
func pending() -> PackedFloat32Array:
	return _prints

# =================================================================================================
# HOOKS
# =================================================================================================

# Looks for feet coming down on the sand, then steps the marks.
func _process(delta: float) -> void:
	_find_prints()
	super._process(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The marks and their filling in (assets/shaders/sand_marks.glsl).
func _field_shader() -> RDShaderFile:
	return SHADER

# 1024 cells a side.
func _cells() -> int:
	return CELLS

# 48 metres across, enough for a whole fight.
func _span() -> float:
	return SPAN

# How far the sand is pressed down or heaped up.
func _field_format() -> RenderingDevice.DataFormat:
	return RenderingDevice.DATA_FORMAT_R32_SFLOAT

# The sand reads the marks through `marks_map`.
func _map_name() -> StringName:
	return &"marks_map"

# And finds where they lie through `marks_area`.
func _area_name() -> StringName:
	return &"marks_area"

# Up to 24 prints a step, eight numbers each.
func _stamp_room() -> Vector2i:
	return Vector2i(STAMPS_MOST, 8)

# How much of a mark is left after a step: it fills in over about ten seconds.
func _step_values() -> PackedFloat32Array:
	return PackedFloat32Array([exp(-STEP / FADE), 0.0, 0.0, 0.0])

# The prints pressed since the last step, in cells of the square.
func _gather_stamps(cell: float) -> PackedFloat32Array:
	var found: PackedFloat32Array = PackedFloat32Array()
	for index: int in range(0, _prints.size(), 8):
		var local: Vector2 = Vector2(_prints[index], _prints[index + 1]) / cell - Vector2(_corner)
		found.append_array([local.x, local.y, _prints[index + 2], _prints[index + 3],
				_prints[index + 4] / cell, _prints[index + 5] / cell, _prints[index + 6],
				_prints[index + 7]])
	_prints.clear()
	return found

# Watches every figure's feet: a foot that lifts and comes down again on dry sand presses a print
# where it lands, pointing the way the foot does, and kicks up a little sand.
func _find_prints() -> void:
	for node: Node in get_tree().get_nodes_in_group(Avatar.GROUP):
		var figure: Avatar = node as Avatar
		if figure == null or not figure.is_visible_in_tree() or figure.is_swimming():
			continue
		var feet: PackedVector3Array = figure.feet()
		if feet.is_empty():
			continue
		for side: int in range(2):
			var heel: Vector3 = feet[side * 2]
			var toe: Vector3 = feet[side * 2 + 1]
			var key: int = figure.get_instance_id() * 2 + side
			var height: float = heel.y - figure.global_position.y
			var was: bool = _planted.get(key, true)
			if was and height > LIFT_HEIGHT:
				_planted[key] = false
			elif not was and height < PLANT_HEIGHT:
				_planted[key] = true
				_press(heel, toe)
	pass

# Presses one print between a heel and a toe, unless it lands in water, and kicks up sand.
func _press(heel: Vector3, toe: Vector3) -> void:
	var middle: Vector3 = (heel + toe) * 0.5
	if WaterBody.deepest_at(get_tree(), middle.x, middle.z).y > DRY_BELOW:
		return
	var way: Vector2 = Vector2(toe.x - heel.x, toe.z - heel.z)
	way = way.normalized() if way.length_squared() > 0.0001 else Vector2(0.0, 1.0)
	if _prints.size() >= STAMPS_MOST * 8:
		_prints = _prints.slice(8)
	_prints.append_array([middle.x, middle.z, way.x, way.y, PRINT_LENGTH, PRINT_WIDTH,
			PRINT_DEPTH, PRINT_RIM])
	if puffs != null:
		_kick(Vector3(middle.x, heel.y, middle.z), way)
	pass

# Kicks up a little sand where a foot came down: grains flung forward and up the way the foot
# pointed, fanned out, which fall back and settle on the sand round the print, and a faint puff of
# dust; never the same twice.
func _kick(at: Vector3, way: Vector2) -> void:
	if grains != null:
		for index: int in range(rolls.randi_range(GRAINS_MOST / 2, GRAINS_MOST)):
			var fling: Vector2 = way.rotated(rolls.randf_range(-PUFF_SPREAD * 1.4,
					PUFF_SPREAD * 1.4)) * GRAIN_KICK * rolls.randf_range(0.2, 1.0)
			grains.emit_particle(Transform3D(Basis(), at + Vector3.UP * 0.03),
					Vector3(fling.x, GRAIN_RISE * rolls.randf_range(0.3, 1.0), fling.y),
					Color.WHITE, Color.BLACK,
					GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
	var count: int = rolls.randi_range(PUFFS_MOST / 2, PUFFS_MOST)
	for index: int in range(count):
		var fan: Vector2 = way.rotated(rolls.randf_range(-PUFF_SPREAD, PUFF_SPREAD))
		var throw: float = PUFF_KICK * rolls.randf_range(0.3, 1.0)
		puffs.emit_particle(Transform3D(Basis(), at),
				Vector3(fan.x * throw, PUFF_RISE * rolls.randf_range(0.4, 1.0), fan.y * throw),
				Color.WHITE, Color.BLACK,
				GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
	pass
