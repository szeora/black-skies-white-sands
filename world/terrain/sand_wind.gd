class_name SandWind
extends Node3D

# The wind taking the desert's sand with it, the way Journey, Uncharted 3 and Assassin's Creed
# Origins let it blow: where a gust of the one wind (the shaders' own, ShaderNoise.wind_gust())
# runs over a dune's crest, a plume of sand streams off it downwind; where a strong gust runs over
# the flat, a low veil of sand is driven along the ground; and now and then a dust devil rises on
# the open sand, wanders downwind a while, and dies away. All of it happens only on the white
# desert's dry sand (the ground map's region, rock and damp), only round whoever it follows, and
# never while a fight stands. Every look and number is a placeholder.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TICK: float = 0.1
const REACH: float = 34.0
const TRIES: int = 36
const DESERT_FROM: float = 0.9
const ROCK_MOST: float = 0.15
const DAMP_MOST: float = 0.08
const CREST_FROM: float = 0.3
const CREST_REACH: float = 2.5
const PLUME_FROM: float = 1.15
const VEIL_FROM: float = 1.35
const PLUMES_A_CREST: Vector2i = Vector2i(2, 4)
const PLUME_SPEED: Vector2 = Vector2(2.5, 5.0)
const PLUME_RISE: Vector2 = Vector2(0.3, 0.9)
const VEIL_SPEED: Vector2 = Vector2(5.0, 8.0)
const DEVIL_REACH: Vector2 = Vector2(18.0, 40.0)
const DEVIL_LIFE: Vector2 = Vector2(12.0, 20.0)
const DEVIL_PACE: Vector2 = Vector2(1.2, 2.6)
const DEVIL_EASE: float = 2.0
const DEVIL_STEEP: float = 18.0
const DEVIL_LOST: float = 70.0

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var plumes: GPUParticles3D = null
@export var veils: GPUParticles3D = null
@export var devil: PackedScene = null
@export var devils_most: int = 2
@export var devil_every: Vector2 = Vector2(16.0, 36.0)
@export var seed_value: int = 71

# -------------------------------------------------------------------------------------------------

var focus: Node3D = null
var plumed: int = 0
var veiled: int = 0
var raised: int = 0
var devils: Array[GPUParticles3D] = []

var _clock: float = 0.0
var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_devil: float = 0.0
var _ages: PackedFloat32Array = PackedFloat32Array()
var _lives: PackedFloat32Array = PackedFloat32Array()
var _ways: PackedVector2Array = PackedVector2Array()
var _paces: PackedFloat32Array = PackedFloat32Array()

# =================================================================================================
# METHODS
# =================================================================================================

# Follows someone: the sand blows round them.
func follow(one: Node3D) -> void:
	focus = one
	pass

# Blows at one spot of the map now: a plume off a crest or a veil over the flat, as the gust there
# and the ground say; how many puffs it threw.
func blow(spot: Vector2, now: float) -> int:
	var laid: Color = terrain.laid_at(spot.x, spot.y)
	if laid.a < DESERT_FROM or laid.r > ROCK_MOST or laid.g > DAMP_MOST:
		return 0
	var gust: float = ShaderNoise.wind_gust(spot, now)
	if gust < PLUME_FROM:
		return 0
	var way: Vector2 = ShaderNoise.wind_way()
	var height: float = terrain.height_at(spot.x, spot.y)
	if height - _around(spot) > CREST_FROM:
		var count: int = _rolls.randi_range(PLUMES_A_CREST.x, PLUMES_A_CREST.y)
		for index: int in range(count):
			var pushed: Vector2 = way * _rolls.randf_range(PLUME_SPEED.x, PLUME_SPEED.y) * gust
			_emit(plumes, Vector3(spot.x, height + 0.15, spot.y), Vector3(pushed.x,
					_rolls.randf_range(PLUME_RISE.x, PLUME_RISE.y), pushed.y))
		plumed += count
		return count
	if gust > VEIL_FROM and _rolls.randf() < gust - VEIL_FROM:
		var driven: Vector2 = way * _rolls.randf_range(VEIL_SPEED.x, VEIL_SPEED.y)
		_emit(veils, Vector3(spot.x, height + 0.4, spot.y), Vector3(driven.x, 0.0, driven.y))
		veiled += 1
		return 1
	return 0

# Raises a dust devil at a spot of the map if the open sand there will take one; whether it did.
func raise_devil(spot: Vector2) -> bool:
	if devil == null or devils.size() >= devils_most:
		return false
	var laid: Color = terrain.laid_at(spot.x, spot.y)
	if laid.a < DESERT_FROM or laid.r > ROCK_MOST or laid.g > DAMP_MOST \
			or terrain.slope_at(spot.x, spot.y) > DEVIL_STEEP:
		return false
	var column: GPUParticles3D = devil.instantiate() as GPUParticles3D
	column.top_level = true
	add_child(column)
	column.global_position = terrain.ground_at(Vector3(spot.x, 0.0, spot.y))
	column.reset_physics_interpolation()
	devils.append(column)
	_ages.append(0.0)
	_lives.append(_rolls.randf_range(DEVIL_LIFE.x, DEVIL_LIFE.y))
	_ways.append(ShaderNoise.wind_way().rotated(_rolls.randf_range(-0.6, 0.6)))
	_paces.append(_rolls.randf_range(DEVIL_PACE.x, DEVIL_PACE.y))
	raised += 1
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Seeds its luck and schedules the first dust devil.
func _ready() -> void:
	_rolls.seed = seed_value
	_next_devil = _rolls.randf_range(devil_every.x * 0.3, devil_every.y * 0.5)
	pass

# Carries every dust devil on, and a few times a second tries the sand round the one it follows.
func _process(delta: float) -> void:
	if focus == null or terrain == null or not is_visible_in_tree():
		return
	_carry_devils(delta)
	_clock += delta
	if _clock < TICK:
		return
	var passed: float = _clock
	_clock = 0.0
	var here: Vector3 = focus.global_position
	global_position = here
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	for index: int in range(TRIES):
		var off: Vector2 = Vector2.from_angle(_rolls.randf() * TAU) * sqrt(_rolls.randf()) * REACH
		blow(Vector2(here.x, here.z) + off, now)
	_next_devil -= passed
	if _next_devil <= 0.0:
		_next_devil = _rolls.randf_range(devil_every.x, devil_every.y)
		var way: Vector2 = Vector2.from_angle(_rolls.randf() * TAU) \
				* _rolls.randf_range(DEVIL_REACH.x, DEVIL_REACH.y)
		raise_devil(Vector2(here.x, here.z) + way)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The mean height of the ground a few metres round a spot, for telling a crest from the flat.
func _around(spot: Vector2) -> float:
	var total: float = 0.0
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var at: Vector2 = spot + way * CREST_REACH
		total += terrain.height_at(at.x, at.y)
	return total * 0.25

# Throws one puff of sand from a point at a velocity.
func _emit(particles: GPUParticles3D, at: Vector3, velocity: Vector3) -> void:
	if particles == null:
		return
	particles.emit_particle(Transform3D(Basis(), at), velocity, Color.WHITE, Color.BLACK,
			GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
	pass

# Walks every dust devil downwind over the ground, fades it in as it rises and out as it dies,
# and lets it go once its time is up, it has wandered off the open sand, or it is far behind.
func _carry_devils(delta: float) -> void:
	for index: int in range(devils.size() - 1, -1, -1):
		var column: GPUParticles3D = devils[index]
		_ages[index] += delta
		var age: float = _ages[index]
		var step: Vector2 = _ways[index] * _paces[index] * delta
		var at: Vector3 = column.global_position + Vector3(step.x, 0.0, step.y)
		column.global_position = terrain.ground_at(at)
		var laid: Color = terrain.laid_at(at.x, at.z)
		var strayed: bool = laid.a < DESERT_FROM or laid.g > DAMP_MOST or focus == null \
				or Walker.flat(at - focus.global_position).length() > DEVIL_LOST
		if strayed and age < _lives[index] - DEVIL_EASE:
			_lives[index] = age + DEVIL_EASE
		var strength: float = clampf(minf(age, _lives[index] - age) / DEVIL_EASE, 0.0, 1.0)
		(column.process_material as ShaderMaterial).set_shader_parameter(&"strength", strength)
		if age >= _lives[index]:
			column.queue_free()
			devils.remove_at(index)
			_ages.remove_at(index)
			_lives.remove_at(index)
			_ways.remove_at(index)
			_paces.remove_at(index)
	pass
