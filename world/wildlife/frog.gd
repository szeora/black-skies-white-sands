class_name Frog
extends Critter

# A frog sitting at the water's edge, facing the water: it breathes (its idle clip), croaks now
# and then, and when a walker comes close it hops into the water and is gone under it, and
# Wildlife seats another somewhere else.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SHY: float = 3.5
const HOP_TIME: float = 0.5
const HOP_HIGH: float = 0.45
const SINK_TIME: float = 0.6
const CROAK_LEAST: float = 3.0
const CROAK_MOST: float = 11.0
const VOICE_SIZE: float = 3.0
const VOICE_REACH: float = 26.0

# -------------------------------------------------------------------------------------------------

var water: Vector3 = Vector3.ZERO
var done: bool = false

var rolls: RandomNumberGenerator = RandomNumberGenerator.new()

var _hopping: bool = false
var _croak: float = 0.0
var _voice: AudioStreamPlayer3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# Seats the frog at a spot on the bank facing a spot in the water it will hop into.
func sit(bank: Vector3, pond: Vector3, scene: PackedScene, length: float, turn: float) -> void:
	water = pond
	global_position = bank
	var way: Vector3 = Walker.flat(pond - bank)
	rotation.y = atan2(-way.x, -way.z)
	wear(scene, length, turn)
	loop("Idle", rolls.randf_range(0.8, 1.1))
	_croak = rolls.randf_range(0.0, CROAK_MOST)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Readies its croak on the sound bus.
func _ready() -> void:
	_voice = AudioStreamPlayer3D.new()
	_voice.name = "Voice"
	_voice.bus = AudioManager.SOUND_BUS
	_voice.unit_size = VOICE_SIZE
	_voice.max_distance = VOICE_REACH
	_voice.stream = AudioManager.get_sound(&"croak")
	add_child(_voice)
	pass

# Croaks now and then, and hops into the water once a walker comes close.
func _process(delta: float) -> void:
	if _hopping:
		return
	_croak -= delta
	if _croak <= 0.0:
		_croak = rolls.randf_range(CROAK_LEAST, CROAK_MOST)
		_voice.pitch_scale = rolls.randf_range(0.85, 1.15)
		_voice.play()
	if Critter.nearest_walker(get_tree(), global_position) < SHY:
		_hop()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Hops in an arc into the water, then sinks out of sight and is done.
func _hop() -> void:
	_hopping = true
	once("Jump", 1.4)
	var from: Vector3 = global_position
	var leap: Tween = create_tween()
	leap.tween_method(func(share: float) -> void:
			global_position = from.lerp(water, share) + Vector3.UP * sin(share * PI) * HOP_HIGH,
			0.0, 1.0, HOP_TIME)
	leap.tween_property(self, ^"global_position:y", water.y - 0.6, SINK_TIME)
	leap.tween_callback(func() -> void: done = true)
	pass
