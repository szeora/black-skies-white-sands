class_name Surf
extends Node3D

# Waves crashing on whoever stands in them, and on rock. Every body standing in the sea's surf is
# watched, and so is every spot where the ground rises steeply out of the sea
# (WaterBody.steep_waterline(), found once); the moment a wave's crest reaches one
# (WaterBody.wave_at(), timed by the same clock the sea is drawn by) the wave breaks on it: spray
# is thrown up off the crest, a ring is pushed out round it and churns up foam (WaterRipples), and
# a splash is heard, all as hard as the wave has broken there, and harder on rock. A body in water
# too deep for the surf, or on dry sand, is left alone, and so is rock too far off to be seen.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal crashed(at: Vector3, force: float)

# -------------------------------------------------------------------------------------------------

const SURF_SHALLOWEST: float = 0.05
const SURF_DEEPEST: float = 1.6
const SPRAY_MOST: int = 64
const SPRAY_RISE: float = 3.2
const SPRAY_SPREAD: float = 1.4
const SPRAY_RING: float = 0.55
const RING_REACH: float = 0.7
const RING_PRESS: float = 0.01
const HEARD_FROM: float = 0.25
const VOICE_SIZE: float = 4.0
const VOICE_REACH: float = 40.0
const ROCK_SLOPE: float = 0.6
const ROCK_WATCH: float = 60.0
const ROCK_FORCE: float = 1.4

# -------------------------------------------------------------------------------------------------

@export var sea: WaterBody = null
@export var ripples: WaterRipples = null

# -------------------------------------------------------------------------------------------------

@onready var spray: GPUParticles3D = %Spray
@onready var voice: AudioStreamPlayer3D = %Voice

var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var rocks: PackedVector3Array = PackedVector3Array()

var _since: Dictionary[int, float] = {}
var _rock_since: Dictionary[int, float] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# How hard a wave breaks on a body standing where it is broken this much, 0 to 1.
static func force_of(broken: float) -> float:
	return clampf(0.25 + broken * 0.75, 0.0, 1.0)

# Finds again where the ground rises steeply out of the sea, for after the shore has changed.
func find_rocks() -> void:
	rocks = sea.steep_waterline(ROCK_SLOPE) if sea != null else PackedVector3Array()
	_rock_since.clear()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Readies the splash sound on the sound bus and finds the rock the waves break on.
func _ready() -> void:
	find_rocks()
	voice.stream = AudioManager.get_sound(&"splash")
	voice.bus = AudioManager.SOUND_BUS
	voice.unit_size = VOICE_SIZE
	voice.max_distance = VOICE_REACH
	pass

# Watches every body in the surf for the moment a wave's crest reaches it.
func _physics_process(_delta: float) -> void:
	if sea == null:
		return
	var seen: Dictionary[int, bool] = {}
	for node: Node in get_tree().get_nodes_in_group(Avatar.GROUP):
		var figure: Avatar = node as Avatar
		if figure == null or not figure.is_visible_in_tree():
			continue
		var spot: Vector3 = figure.global_position
		var depth: float = sea.depth_at(spot.x, spot.z)
		if depth < SURF_SHALLOWEST or depth > SURF_DEEPEST:
			continue
		var key: int = figure.get_instance_id()
		seen[key] = true
		var wave: Vector2 = sea.wave_at(spot.x, spot.z)
		var was: float = _since.get(key, wave.x)
		_since[key] = wave.x
		if wave.x < was - 0.5:
			crash(Vector3(spot.x, sea.level, spot.z), force_of(wave.y))
	for key: int in _since.keys():
		if not seen.has(key):
			_since.erase(key)
	_watch_rocks()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Crashes each wave on the rock within sight of the camera as its crest arrives.
func _watch_rocks() -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if rocks.is_empty() or eye == null:
		return
	for index: int in range(rocks.size()):
		var rock: Vector3 = rocks[index]
		if Walker.flat(rock - eye.global_position).length() > ROCK_WATCH:
			_rock_since.erase(index)
			continue
		var wave: Vector2 = sea.wave_at(rock.x, rock.z)
		var was: float = _rock_since.get(index, wave.x)
		_rock_since[index] = wave.x
		if wave.x < was - 0.5:
			crash(rock, minf(Surf.force_of(wave.y) * ROCK_FORCE, 1.0), ROCK_FORCE)
	pass

# A wave breaking at a spot on the water with a force from 0 to 1: spray thrown up round it, a
# ring and its foam pushed out, and the splash heard once it is worth hearing; `height` throws
# the spray higher, as rock does.
func crash(at: Vector3, force: float, height: float = 1.0) -> void:
	var count: int = roundi(float(SPRAY_MOST) * force)
	for index: int in range(count):
		var turn: float = rolls.randf_range(0.0, TAU)
		var out: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var lift: float = SPRAY_RISE * force * height * rolls.randf_range(0.5, 1.0)
		var velocity: Vector3 = out * SPRAY_SPREAD * rolls.randf_range(0.3, 1.0) \
				+ Vector3.UP * lift
		var from: Vector3 = at + out * SPRAY_RING * rolls.randf_range(0.15, 1.0) \
				+ Vector3.UP * rolls.randf_range(0.0, 0.3)
		spray.emit_particle(Transform3D(Basis(), from), velocity,
				Color.WHITE, Color.BLACK,
				GPUParticles3D.EMIT_FLAG_POSITION | GPUParticles3D.EMIT_FLAG_VELOCITY)
	if ripples != null:
		ripples.press(Vector2(at.x, at.z), RING_REACH, RING_PRESS * force)
	if force >= HEARD_FROM and voice.stream != null:
		voice.global_position = at
		voice.volume_db = linear_to_db(force)
		voice.pitch_scale = rolls.randf_range(0.9, 1.1)
		voice.play()
	crashed.emit(at, force)
	pass
