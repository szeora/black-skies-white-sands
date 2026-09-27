class_name Surf
extends Node3D

# Waves crashing on whoever stands in them, on rock, and along the shore. Every body standing in
# the sea's surf is watched, and so is every spot where the ground rises steeply out of the sea
# (WaterBody.steep_waterline(), found once); the moment a wave's crest reaches one
# (WaterBody.wave_at(), timed by the same clock the sea is drawn by) the wave breaks on it: spray
# is thrown up off the crest, a ring is pushed out round it and churns up foam (WaterRipples), and
# a splash is heard (on rock, one of the recordings of a wave breaking), all as hard as the wave
# has broken there, and harder on rock. A body in water too deep for the surf, or on dry sand, is
# left alone, and so is rock too far off to be seen.
# Along the waterline near the camera (a spot every `SHORE_STEP` metres of it), each wave is heard
# where it breaks as it reaches the beach, from a few voices of its own, so the sea is heard from
# the breakers the eye sees rather than from somewhere off along the coast.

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
const SHORE_STEP: float = 8.0
const SHORE_HEARD: float = 36.0
const SHORE_VOICES: int = 3
const SHORE_QUIET: float = 0.7
const SHORE_BUCKET: float = 32.0
const WAVE_TAKES: int = 4

# -------------------------------------------------------------------------------------------------

@export var sea: WaterBody = null
@export var ripples: WaterRipples = null

# -------------------------------------------------------------------------------------------------

@onready var spray: GPUParticles3D = %Spray
@onready var voice: AudioStreamPlayer3D = %Voice

var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var rocks: PackedVector3Array = PackedVector3Array()
var shore: PackedVector3Array = PackedVector3Array()

var _since: Dictionary[int, float] = {}
var _rock_since: Dictionary[int, float] = {}
var _shore_since: Dictionary[int, float] = {}
var _shore_buckets: Dictionary[Vector2i, PackedInt32Array] = {}
var _voices: Array[AudioStreamPlayer3D] = []
var _next_voice: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# How hard a wave breaks on a body standing where it is broken this much, 0 to 1.
static func force_of(broken: float) -> float:
	return clampf(0.25 + broken * 0.75, 0.0, 1.0)

# Finds again where the ground rises steeply out of the sea, and where along the waterline the
# waves are heard breaking, for after the shore has changed.
func find_rocks() -> void:
	rocks = sea.steep_waterline(ROCK_SLOPE) if sea != null else PackedVector3Array()
	_rock_since.clear()
	shore = PackedVector3Array()
	_shore_since.clear()
	_shore_buckets.clear()
	if sea == null:
		return
	var taken: Dictionary[Vector2i, bool] = {}
	for spot: Vector3 in sea.steep_waterline(-INF):
		var cell: Vector2i = Vector2i((Vector2(spot.x, spot.z) / SHORE_STEP).floor())
		if taken.has(cell):
			continue
		taken[cell] = true
		var bucket: Vector2i = Vector2i((Vector2(spot.x, spot.z) / SHORE_BUCKET).floor())
		if not _shore_buckets.has(bucket):
			_shore_buckets[bucket] = PackedInt32Array()
		_shore_buckets[bucket].append(shore.size())
		shore.append(spot)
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
	for index: int in range(SHORE_VOICES):
		var shore_voice: AudioStreamPlayer3D = voice.duplicate() as AudioStreamPlayer3D
		shore_voice.name = "Shore%d" % index
		add_child(shore_voice)
		_voices.append(shore_voice)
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
	_listen_shore()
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

# Hears each wave break along the waterline near the camera as its crest reaches the beach: the
# one spot nearest the camera of all those its crest reached this step, from the next of the
# shore's voices, quieter than a wave breaking on someone.
func _listen_shore() -> void:
	var eye: Camera3D = get_viewport().get_camera_3d()
	if shore.is_empty() or eye == null or _voices.is_empty():
		return
	var from: Vector2 = Vector2(eye.global_position.x, eye.global_position.z)
	var home: Vector2i = Vector2i((from / SHORE_BUCKET).floor())
	var reach: int = ceili(SHORE_HEARD / SHORE_BUCKET)
	var nearest: float = INF
	var loudest: Vector3 = Vector3.INF
	var force: float = 0.0
	var seen: Dictionary[int, bool] = {}
	for down: int in range(-reach, reach + 1):
		for across: int in range(-reach, reach + 1):
			var bucket: Vector2i = home + Vector2i(across, down)
			if not _shore_buckets.has(bucket):
				continue
			for index: int in _shore_buckets[bucket]:
				var spot: Vector3 = shore[index]
				var gap: float = from.distance_to(Vector2(spot.x, spot.z))
				if gap > SHORE_HEARD:
					continue
				seen[index] = true
				var wave: Vector2 = sea.wave_at(spot.x, spot.z)
				var was: float = _shore_since.get(index, wave.x)
				_shore_since[index] = wave.x
				if wave.x < was - 0.5 and gap < nearest:
					nearest = gap
					loudest = spot
					force = Surf.force_of(wave.y) * SHORE_QUIET
	for index: int in _shore_since.keys():
		if not seen.has(index):
			_shore_since.erase(index)
	if loudest.is_finite() and force >= HEARD_FROM * SHORE_QUIET:
		var speaking: AudioStreamPlayer3D = _voices[_next_voice]
		_next_voice = (_next_voice + 1) % _voices.size()
		speaking.stream = _wave_take()
		speaking.global_position = loudest
		speaking.volume_db = linear_to_db(force)
		speaking.pitch_scale = rolls.randf_range(0.85, 1.05)
		speaking.play()
	pass

# One of the recordings of a wave breaking, at random.
func _wave_take() -> AudioStream:
	return AudioManager.get_sound(StringName("wave%d" % rolls.randi_range(1, WAVE_TAKES)))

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
	if force >= HEARD_FROM:
		voice.stream = _wave_take() if height > 1.0 else AudioManager.get_sound(&"splash")
		voice.global_position = at
		voice.volume_db = linear_to_db(force)
		voice.pitch_scale = rolls.randf_range(0.9, 1.1)
		voice.play()
	crashed.emit(at, force)
	pass
