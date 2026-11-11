class_name Creature
extends Node3D

# The body of a Beast: its model fitted to its length and turned to face along its own -z as
# every body in the game does, standing, walking or running by how fast it is actually carried
# (it measures itself, as an Avatar does), its step matched to its pace; striking, flinching,
# falling and rising on its own clips; tinted, faded and flashed like the bodies beside it. A
# rider's seat on it is read off the bone that carries the saddle, so whoever sits there rides
# the gait.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUP: StringName = &"creatures"
const FEET: Array[StringName] = [&"FF.L", &"FF.R", &"FFB.L", &"FFB.R"]
const WALK_FROM: float = 0.3
const PACE_EASE: float = 8.0
const BLEND_TIME: float = 0.2
const RATE_LEAST: float = 0.5
const RATE_MOST: float = 2.5
const LOOPS: Array[StringName] = [&"idle", &"walk", &"run", &"swim"]
const FLASH_GLOW: float = 2.0
const FLASH_TIME: float = 0.25
const SWIM_RATE: float = 0.6
const SWIM_STROKE: float = 0.25
const SWIM_BOB: float = 0.05
const SWIM_BOB_RATE: float = 2.2
const FLOAT_EASE: float = 4.0

# -------------------------------------------------------------------------------------------------

var beast: Beast = null
var model: Node3D = null
var airborne: bool = false
var afloat: bool = false

var _player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _seat: int = -1
var _feet: PackedInt32Array = PackedInt32Array()
var _pace: float = 0.0
var _last: Vector3 = Vector3.INF
var _busy: int = 0
var _held: bool = false
var _paints: Array[BaseMaterial3D] = []
var _colours: Array[Color] = []
var _meshes: Array[GeometryInstance3D] = []
var _faded: float = 1.0
var _flare: Color = Color.BLACK
var _bob: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Puts a Beast's model on, in place of whatever was worn; none takes it off.
func wear(kind: Beast) -> void:
	if model != null:
		remove_child(model)
		model.queue_free()
		model = null
	beast = kind
	_player = null
	_skeleton = null
	_seat = -1
	_feet = PackedInt32Array()
	_paints.clear()
	_colours.clear()
	_meshes.clear()
	_busy = 0
	_held = false
	_pace = 0.0
	_last = Vector3.INF
	if kind == null or kind.model == null:
		return
	var figure: Node3D = kind.model.instantiate() as Node3D
	var box: AABB = Critter.bounds_of(figure)
	var longest: float = maxf(maxf(box.size.x, box.size.y), box.size.z)
	figure.scale *= kind.length / maxf(longest, 0.001)
	figure.rotation.y = kind.turn
	model = Node3D.new()
	model.name = "Model"
	model.add_child(figure)
	add_child(model)
	var found: Array[Node] = figure.find_children("*", "AnimationPlayer", true, false)
	_player = found[0] as AnimationPlayer if not found.is_empty() else null
	var bones: Array[Node] = figure.find_children("*", "Skeleton3D", true, false)
	_skeleton = bones[0] as Skeleton3D if not bones.is_empty() else null
	_seat = _skeleton.find_bone(kind.seat_bone) if _skeleton != null else -1
	if _skeleton != null:
		for called: StringName in FEET:
			var bone: int = _skeleton.find_bone(called)
			if bone < 0:
				_feet = PackedInt32Array()
				break
			_feet.append(bone)
	if _player != null:
		for called: StringName in LOOPS:
			var clip: StringName = _clip(called)
			if not clip.is_empty():
				_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_take_materials(figure)
	set_alpha(_faded)
	_step()
	pass

# Where its four feet are in the world, the forefeet then the hind; empty afloat, or for a
# model without them (the four feet of the animal kit's rigs are named `FEET`).
func feet() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	if _skeleton == null or _feet.size() < FEET.size() or afloat:
		return found
	for bone: int in _feet:
		found.append(_skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin)
	return found

# The way it faces on the ground.
func facing() -> Vector3:
	var ahead: Vector3 = -global_basis.z
	return Vector3(ahead.x, 0.0, ahead.z).normalized()

# Where a rider sits, in the world: over the bone that carries the saddle as the gait moves it,
# or over the creature's feet at its seat's height without one.
func seat_point() -> Vector3:
	var lifted: Vector3 = Vector3.UP * (beast.seat_rise if beast != null else 0.0)
	var ahead: Vector3 = -global_basis.z.normalized() * (beast.seat_ahead if beast != null else 0.0)
	if _skeleton == null or _seat < 0:
		return global_position + lifted + ahead
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_seat).origin + lifted \
			+ ahead

# How far under the surface the creature's feet hang while it swims; nothing without a Beast.
func swim_depth() -> float:
	return beast.swim_sunk if beast != null else 0.0

# How fast the creature is being carried, as it measures itself.
func pace() -> float:
	return _pace

# Plays one of its clips once (a strike, a flinch), from its start even while it plays, and
# returns how long it lasts: nothing without the clip.
func act(called: StringName) -> float:
	var clip: StringName = _clip(called)
	if clip.is_empty() or _held:
		return 0.0
	_busy += 1
	var mine: int = _busy
	_player.speed_scale = 1.0
	var again: bool = _player.current_animation == clip
	_player.play(clip, BLEND_TIME)
	if again:
		_player.seek(0.0, true)
	var length: float = _player.get_animation(clip).length
	var wait: Tween = create_tween()
	wait.tween_interval(length)
	wait.tween_callback(func() -> void:
			if _busy == mine:
				_busy = 0)
	return length

# Lays the creature down on its fall's clip and holds it there.
func fall() -> void:
	var clip: StringName = _clip(&"fall")
	_held = true
	if not clip.is_empty():
		_player.speed_scale = 1.0
		_player.play(clip, BLEND_TIME)
	pass

# Stands a fallen creature up again.
func rise() -> void:
	_held = false
	_busy = 0
	_step()
	pass

# Fades the creature, switching its materials to alpha only while it is needed.
func set_alpha(alpha: float) -> void:
	_faded = alpha
	alpha *= beast.opacity if beast != null else 1.0
	for mesh: GeometryInstance3D in _meshes:
		mesh.set_instance_shader_parameter(&"fade", alpha)
	for index: int in range(_paints.size()):
		_paints[index].transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if alpha < 1.0 \
				else BaseMaterial3D.TRANSPARENCY_DISABLED
		_paints[index].albedo_color = Color(_paints[index].albedo_color, alpha)
	pass

# How faded the creature is, 1.0 being solid.
func faded() -> float:
	return _faded

# Blinks the creature a colour and back, as a body struck or healed does.
func flash(color: Color) -> void:
	_flare = color
	var glow: Tween = create_tween()
	glow.tween_method(_glow, 0.0, 1.0, FLASH_TIME * 0.5)
	glow.tween_method(_glow, 1.0, 0.0, FLASH_TIME * 0.5)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Joins the creatures the sand looks for feet among.
func _enter_tree() -> void:
	add_to_group(GROUP)
	pass

# Measures how fast the creature is going, as drawn, and stands, walks, runs or swims it to
# match, bobbing on the water while it is afloat.
func _process(delta: float) -> void:
	if _player == null or delta <= 0.0:
		return
	var at: Vector3 = get_global_transform_interpolated().origin
	if _last.is_finite():
		var travelled: Vector3 = at - _last
		var speed: float = Vector2(travelled.x, travelled.z).length() / delta
		_pace = 0.0 if speed > Avatar.LEAP else lerpf(_pace, speed, 1.0 - exp(-PACE_EASE * delta))
	_last = at
	if model != null:
		_bob += delta * SWIM_BOB_RATE
		var lifted: float = sin(_bob) * SWIM_BOB if afloat else 0.0
		model.position.y = lerpf(model.position.y, lifted, minf(FLOAT_EASE * delta, 1.0))
	if _busy == 0 and not _held:
		_step()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Plays the clip for how the creature is moving: afloat its swimming (a slow paddle, quicker
# under way), in the air its jump, running or walking by its pace with its step in time with the
# ground, standing otherwise.
func _step() -> void:
	if _player == null:
		return
	var called: StringName = &"idle"
	var rate: float = 1.0
	if afloat and not _clip(&"swim").is_empty():
		called = &"swim"
		rate = SWIM_RATE + _pace / beast.walk_pace * SWIM_STROKE
	elif airborne and not _clip(&"jump").is_empty():
		called = &"jump"
	elif _pace > beast.run_from:
		called = &"run"
		rate = _pace / beast.run_pace
	elif _pace > WALK_FROM:
		called = &"walk"
		rate = _pace / beast.walk_pace
	var clip: StringName = _clip(called)
	if clip.is_empty():
		return
	if _player.current_animation != clip:
		_player.play(clip, BLEND_TIME)
	_player.speed_scale = clampf(rate, RATE_LEAST, RATE_MOST)
	pass

# The model's own name for one of the game's clips, or empty without it.
func _clip(called: StringName) -> StringName:
	if _player == null or beast == null or not beast.clips.has(called):
		return &""
	var named: StringName = StringName(beast.clips[called])
	return named if _player.has_animation(named) else &""

# Copies every material of the model so this creature alone can tint, fade and flash them, and
# lays the bodies' painted rim over every mesh.
func _take_materials(figure: Node3D) -> void:
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.material_overlay = Avatar.RIM
		_meshes.append(mesh)
		for index: int in range(mesh.get_surface_override_material_count()):
			var own: BaseMaterial3D = mesh.get_active_material(index) as BaseMaterial3D
			if own == null:
				continue
			var copy: BaseMaterial3D = own.duplicate() as BaseMaterial3D
			copy.albedo_color = own.albedo_color * beast.tint
			copy.emission_enabled = true
			copy.emission = beast.glow
			copy.emission_energy_multiplier = FLASH_GLOW
			mesh.set_surface_override_material(index, copy)
			_paints.append(copy)
			_colours.append(copy.albedo_color)
	pass

# Lights every material with the flash colour, by a share from 0 to 1.
func _glow(share: float) -> void:
	for paint: BaseMaterial3D in _paints:
		paint.emission = (beast.glow if beast != null else Color.BLACK) + _flare * share
	pass
