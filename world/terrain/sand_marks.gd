class_name SandMarks
extends ScrollingField

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHADER: RDShaderFile = preload("res://assets/shaders/sand_marks.glsl")
const CELLS: int = 1024
const SPAN: float = 48.0
const FADE: float = 12.0
const DRY_FADE: float = 25.0
const STAMPS_MOST: int = 24
const PRINT_FLOATS: int = 12
const PRINT_LENGTH: float = 0.19
const PRINT_WIDTH: float = 0.1
const PRINT_DEPTH: float = 1.0
const PRINT_RIM: float = 0.28
const FOOT_PLANT: float = 0.08
const FOOT_LIFT: float = 0.16
const HOOF_PLANT: float = 0.1
const HOOF_LIFT: float = 0.2
const TOE_SHORT: float = 0.08
const STONE_PROBE: float = 0.4
const DRY_BELOW: float = 0.05
const PUFF_RISE: float = 0.12
const PUFF_KICK: float = 0.35
const PUFFS_MOST: int = 2
const PUFF_SPREAD: float = 0.5
const PUFF_LIFT: float = 0.04
const GRAINS_MOST: int = 5
const GRAIN_KICK: float = 0.6
const GRAIN_RISE: float = 0.5
const SLIDE_FROM: float = 0.4
const SLIDE_LENGTH: float = 0.5
const SLIDE_WIDTH: float = 0.13
const SLIDE_DEPTH: float = 0.45
const SLIDE_RIM: float = 0.12
const SLIDE_GRAINS: int = 18
const SLIDE_SPEED: Vector2 = Vector2(1.0, 2.6)
const DRIPS_A_SECOND: float = 6.0
const DRIP_FROM: float = 0.2
const DRIP_REACH: float = 0.35
const DRIP_SIZE: Vector2 = Vector2(0.03, 0.07)
const KICKED: int = GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY \
		| GPUParticles3D.EMIT_FLAG_COLOR

# -------------------------------------------------------------------------------------------------

@export var puffs: GPUParticles3D = null
@export var grains: GPUParticles3D = null
@export var terrain: Terrain = null

# -------------------------------------------------------------------------------------------------

var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var slides: int = 0
var footprints: int = 0
var hoofprints: int = 0

var drips: int = 0

var _planted: Dictionary[int, bool] = {}
var _prints: PackedFloat32Array = PackedFloat32Array()

# =================================================================================================
# METHODS
# =================================================================================================

# Follows someone, so the marks round them show: the leader walking, or a fight's middle.
func follow(one: Node3D) -> void:
	focus = one
	pass

# The prints pressed since the last step, `PRINT_FLOATS` numbers each: the middle on the map, the
# way the foot pointed, its half length and half width, how deep and how high its rim, and how wet
# it leaves the sand (and three spare).
func pending() -> PackedFloat32Array:
	return _prints

# =================================================================================================
# HOOKS
# =================================================================================================

# Looks for feet coming down on the sand and wet bodies dripping on it, then steps the marks.
func _process(delta: float) -> void:
	_find_prints(delta)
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

# How far the sand is pressed down or heaped up, and how wet the prints and drips left it.
func _field_format() -> RenderingDevice.DataFormat:
	return RenderingDevice.DATA_FORMAT_R32G32_SFLOAT

# The sand reads the marks through `marks_map`.
func _map_name() -> StringName:
	return &"marks_map"

# And finds where they lie through `marks_area`.
func _area_name() -> StringName:
	return &"marks_area"

# Up to 24 prints a step, twelve numbers each.
func _stamp_room() -> Vector2i:
	return Vector2i(STAMPS_MOST, PRINT_FLOATS)

# How much of a mark is left after a step: it fills in over about ten seconds, and the wet it
# left dries over about twice as long.
func _step_values() -> PackedFloat32Array:
	return PackedFloat32Array([exp(-STEP / FADE), exp(-STEP / DRY_FADE), 0.0, 0.0])

# The prints pressed since the last step, in cells of the square.
func _gather_stamps(cell: float) -> PackedFloat32Array:
	var found: PackedFloat32Array = PackedFloat32Array()
	for index: int in range(0, _prints.size(), PRINT_FLOATS):
		var local: Vector2 = Vector2(_prints[index], _prints[index + 1]) / cell - Vector2(_corner)
		found.append_array([local.x, local.y, _prints[index + 2], _prints[index + 3],
				_prints[index + 4] / cell, _prints[index + 5] / cell, _prints[index + 6],
				_prints[index + 7], _prints[index + 8], 0.0, 0.0, 0.0])
	_prints.clear()
	return found

# Watches every foot on the sand, a person's, a mount's, a companion's or a shape's: one that
# lifts off it and comes down again presses a print where it lands (`_came_down()`), a person's
# shaped and pointed as their foot, wet as they still are, and only while they walk or run (a
# dash or a slide drags its own streak, and the air presses nothing), a beast's the shape of its
# hoof or paw and pointed the way it faces; and kicks up a little sand. A figure still wet drips
# round itself as it goes.
func _find_prints(delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(Avatar.GROUP):
		var figure: Avatar = node as Avatar
		if figure == null or not figure.is_visible_in_tree() or figure.is_swimming():
			continue
		if figure.wetness > DRIP_FROM and rolls.randf() < DRIPS_A_SECOND * delta \
				* figure.wetness:
			_drip(figure)
		var feet: PackedVector3Array = figure.feet()
		if feet.is_empty():
			continue
		var stepping: bool = figure.motion == Avatar.Motion.GROUND \
				or figure.motion == Avatar.Motion.SPRINT
		for side: int in range(2):
			var heel: Vector3 = feet[side * 2]
			var toe: Vector3 = feet[side * 2 + 1]
			var low: Vector3 = heel if heel.y < toe.y else toe
			if _came_down(figure.get_instance_id() * 4 + side, low, figure.global_position.y,
					FOOT_PLANT, FOOT_LIFT) and stepping:
				_press(heel, toe, _way_of(heel, toe, figure.global_basis), figure.wetness,
						Vector2(PRINT_LENGTH, PRINT_WIDTH), PRINT_DEPTH)
				footprints += 1
	for node: Node in get_tree().get_nodes_in_group(Creature.GROUP):
		var creature: Creature = node as Creature
		if creature == null or creature.beast == null or not creature.is_visible_in_tree():
			continue
		var paws: PackedVector3Array = creature.feet()
		for index: int in range(paws.size()):
			var paw: Vector3 = paws[index]
			if _came_down(creature.get_instance_id() * 4 + index, paw, creature.global_position.y,
					HOOF_PLANT, HOOF_LIFT):
				var facing: Vector3 = creature.facing()
				_press(paw, paw, Vector2(facing.x, facing.z), 0.0, creature.beast.print_size,
						creature.beast.print_depth)
				hoofprints += 1
	pass

# Whether a foot has just come down on the ground: it had lifted off it (higher over the ground
# under it than `lift`) and now stands within `plant` of it. Measured against the ground itself,
# not the body, which bobs as it runs, and by the lowest point of the foot, since a runner lands
# on the ball of it; and by height alone, since a foot slides a little even in its stride when a
# clip is stretched to how fast its body is carried (a sprint, a mount catching up). On a floor
# over the ground, nothing comes down on the sand at all.
func _came_down(key: int, foot: Vector3, body_height: float, plant: float,
		lift: float) -> bool:
	var ground: float = terrain.height_at(foot.x, foot.z) if terrain != null else body_height
	var over: float = foot.y - ground
	if _planted.get(key, true):
		if over > lift:
			_planted[key] = false
		return false
	if over < plant:
		_planted[key] = true
		return true
	return false

# The way a person's foot points on the ground, heel to toe, or the way they face when the foot
# stands too steep to say (a runner up on their toes).
func _way_of(heel: Vector3, toe: Vector3, body: Basis) -> Vector2:
	var way: Vector2 = Vector2(toe.x - heel.x, toe.z - heel.z)
	if way.length() >= TOE_SHORT:
		return way.normalized()
	var ahead: Vector3 = -body.z
	var flat: Vector2 = Vector2(ahead.x, ahead.z)
	return flat.normalized() if flat.length_squared() > 0.0001 else Vector2(0.0, 1.0)

# Presses one print between a heel and a toe (the same point for a hoof or a paw), pointing a
# way, its half length and half width `size` and as deep as asked, as wet as the foot is, unless
# it lands in water; and kicks up sand. On a dune's slip face the sand gives way under it and
# slides.
func _press(heel: Vector3, toe: Vector3, way: Vector2, wet: float, size: Vector2,
		depth: float) -> void:
	var middle: Vector3 = (heel + toe) * 0.5
	if WaterBody.deepest_at(get_tree(), middle.x, middle.z).y > DRY_BELOW or _on_stone(middle):
		return
	_stamp(PackedFloat32Array([middle.x, middle.z, way.x, way.y, size.x, size.y, depth,
			PRINT_RIM, wet]))
	if puffs != null:
		var floor_height: float = terrain.height_at(middle.x, middle.z) if terrain != null \
				else heel.y
		_kick(Vector3(middle.x, minf(floor_height, heel.y), middle.z), way)
	_slide(Vector3(middle.x, heel.y, middle.z))
	pass

# Whether a foot came down on something built rather than the sand: a floor of the Tower, which
# stands only a hand over the sand under it.
func _on_stone(at: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			at + Vector3.UP * STONE_PROBE, at + Vector3.DOWN * STONE_PROBE, PhysicsLayers.WORLD)
	return not get_viewport().find_world_3d().direct_space_state.intersect_ray(query).is_empty()

# Where a foot comes down on the white desert's sand steeper than `SLIDE_FROM`, the sand gives way
# under it, as it does in Uncharted 3's dunes: a shallow streak is dragged down the slope from the
# print, and a trickle of grains and a little dust slide away down it.
func _slide(at: Vector3) -> void:
	if terrain == null:
		return
	var step: float = 0.5
	var fall: Vector2 = -Vector2(terrain.height_at(at.x + step, at.z)
			- terrain.height_at(at.x - step, at.z), terrain.height_at(at.x, at.z + step)
			- terrain.height_at(at.x, at.z - step)) / (step * 2.0)
	var laid: Color = terrain.laid_at(at.x, at.z)
	if fall.length() < SLIDE_FROM or laid.a < 0.9 or laid.r > 0.15 or laid.g > 0.1:
		return
	var down: Vector2 = fall.normalized()
	var middle: Vector2 = Vector2(at.x, at.z) + down * SLIDE_LENGTH * 0.8
	_stamp(PackedFloat32Array([middle.x, middle.y, down.x, down.y, SLIDE_LENGTH, SLIDE_WIDTH,
			SLIDE_DEPTH, SLIDE_RIM, 0.0]))
	slides += 1
	var drop: float = clampf(fall.length(), 0.0, 1.5)
	for index: int in range(rolls.randi_range(floori(SLIDE_GRAINS * 0.5), SLIDE_GRAINS)):
		var spill: Vector2 = down.rotated(rolls.randf_range(-0.35, 0.35)) \
				* rolls.randf_range(SLIDE_SPEED.x, SLIDE_SPEED.y)
		if grains != null:
			grains.emit_particle(Transform3D(Basis(), at + Vector3.UP * 0.02),
					Vector3(spill.x, -spill.length() * drop * 0.6 + 0.2, spill.y), Color.WHITE,
					Color.BLACK, KICKED)
	if puffs != null:
		for index: int in range(2):
			var trail: Vector2 = down * rolls.randf_range(0.4, 1.0)
			puffs.emit_particle(Transform3D(Basis(), at + Vector3(trail.x, 0.05, trail.y)),
					Vector3(trail.x, 0.15, trail.y), Color.WHITE, Color.BLACK, KICKED)
	pass

# Lays one mark (its first nine numbers; the spare ones are filled), dropping the oldest when the
# step's room is full.
func _stamp(numbers: PackedFloat32Array) -> void:
	if _prints.size() >= STAMPS_MOST * PRINT_FLOATS:
		_prints = _prints.slice(PRINT_FLOATS)
	var laid: PackedFloat32Array = numbers.duplicate()
	laid.resize(PRINT_FLOATS)
	_prints.append_array(laid)
	pass

# A drop falling from a wet figure onto the sand round it: a small round wet spot, no dent.
func _drip(figure: Avatar) -> void:
	var off: Vector2 = Vector2.from_angle(rolls.randf() * TAU) * sqrt(rolls.randf()) * DRIP_REACH
	var at: Vector3 = figure.global_position + Vector3(off.x, 0.0, off.y)
	if WaterBody.deepest_at(get_tree(), at.x, at.z).y > DRY_BELOW:
		return
	var size: float = rolls.randf_range(DRIP_SIZE.x, DRIP_SIZE.y)
	_stamp(PackedFloat32Array([at.x, at.z, 1.0, 0.0, size, size, 0.0, 0.0, figure.wetness]))
	drips += 1
	pass

# Kicks up a little sand where a foot came down, from the ground itself and in its colour
# (`Terrain.dust_at()`, which the particles keep: `particle_flag_preserve_color`, Godot 4.8): a
# few grains skidding low along it the way the foot pointed, which settle round the print, and a
# soft, faint puff of dust that hangs low and fades; never the same twice.
func _kick(at: Vector3, way: Vector2) -> void:
	var dust: Color = terrain.dust_at(at.x, at.z) if terrain != null else Color.WHITE
	if grains != null:
		for index: int in range(rolls.randi_range(floori(GRAINS_MOST * 0.5), GRAINS_MOST)):
			var fling: Vector2 = way.rotated(rolls.randf_range(-PUFF_SPREAD * 1.4,
					PUFF_SPREAD * 1.4)) * GRAIN_KICK * rolls.randf_range(0.2, 1.0)
			grains.emit_particle(Transform3D(Basis(), at + Vector3.UP * 0.01),
					Vector3(fling.x, GRAIN_RISE * rolls.randf_range(0.3, 1.0), fling.y),
					dust, Color.BLACK, KICKED)
	var count: int = rolls.randi_range(floori(PUFFS_MOST * 0.5), PUFFS_MOST)
	for index: int in range(count):
		var fan: Vector2 = way.rotated(rolls.randf_range(-PUFF_SPREAD, PUFF_SPREAD))
		var throw: float = PUFF_KICK * rolls.randf_range(0.3, 1.0)
		puffs.emit_particle(Transform3D(Basis(), at + Vector3.UP * PUFF_LIFT),
				Vector3(fan.x * throw, PUFF_RISE * rolls.randf_range(0.4, 1.0), fan.y * throw),
				dust, Color.BLACK, KICKED)
	pass
