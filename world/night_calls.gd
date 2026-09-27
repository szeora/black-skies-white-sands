class_name NightCalls
extends Node3D

# The night's creatures heard round the party: now and then, from somewhere a little way off and
# up in the trees, one of the calls of the region the leader stands in (`CALLS`: the forest's
# scops owls and tawny owls, the mountains' scops owls, nothing over the sands), each call from a
# spot of its own, so the night never repeats the way a looping bed does. The calls are placeholder
# sounds (assets/audio).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CALLS: Dictionary[StringName, Array] = {
	&"forest": [&"call_scops", &"call_scops", &"call_tawny"],
	&"mountains": [&"call_scops"],
}
const GAP_LEAST: float = 6.0
const GAP_MOST: float = 20.0
const NEAR: float = 16.0
const FAR: float = 44.0
const PERCH: float = 6.0
const VOICE_SIZE: float = 12.0
const VOICE_REACH: float = 70.0
const VOICES: int = 2
const SEED: int = 811

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null

var subject: Node3D = null
var rolls: RandomNumberGenerator = RandomNumberGenerator.new()

var _voices: Array[AudioStreamPlayer3D] = []
var _next: int = 0
var _wait: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Takes the body the calls are heard round.
func follow(one: Node3D) -> void:
	subject = one
	_wait = rolls.randf_range(GAP_LEAST, GAP_MOST)
	pass

# The region's name a spot of the map lies in, for its calls: forest, mountains or sands.
func region_of(at: Vector3) -> StringName:
	if terrain == null:
		return &"sands"
	var region: float = terrain.region_at(at.x, at.z)
	if region < 0.25:
		return &"forest"
	return &"mountains" if region < 0.75 else &"sands"

# =================================================================================================
# HOOKS
# =================================================================================================

# Seeds its randomness, so a walk replays alike, and readies the voices the calls are heard from,
# on the sound bus.
func _ready() -> void:
	rolls.seed = SEED
	for index: int in range(VOICES):
		var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
		voice.name = "Voice%d" % index
		voice.bus = AudioManager.SOUND_BUS
		voice.unit_size = VOICE_SIZE
		voice.max_distance = VOICE_REACH
		add_child(voice)
		_voices.append(voice)
	pass

# Counts down to the next call, and makes it.
func _process(delta: float) -> void:
	if subject == null or not is_instance_valid(subject):
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = rolls.randf_range(GAP_LEAST, GAP_MOST)
	_call(region_of(subject.global_position))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Makes one of a region's calls from a spot a little way off round the subject, perched in the
# trees; nothing where the region has none.
func _call(region: StringName) -> void:
	var calls: Array = CALLS.get(region, [])
	if calls.is_empty():
		return
	var stream: AudioStream = AudioManager.get_sound(calls[rolls.randi() % calls.size()])
	if stream == null:
		return
	var way: Vector2 = Vector2.from_angle(rolls.randf_range(0.0, TAU)) \
			* rolls.randf_range(NEAR, FAR)
	var spot: Vector3 = subject.global_position + Vector3(way.x, 0.0, way.y)
	if terrain != null:
		spot.y = terrain.height_at(spot.x, spot.z)
	var voice: AudioStreamPlayer3D = _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = stream
	voice.global_position = spot + Vector3.UP * PERCH
	voice.pitch_scale = rolls.randf_range(0.94, 1.06)
	voice.play()
	pass
