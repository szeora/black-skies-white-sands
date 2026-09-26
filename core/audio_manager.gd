extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MUSIC_BUS: StringName = &"Music"
const SOUND_BUS: StringName = &"Sound"
const VOICES: int = 8
const FADE_TIME: float = 1.5
const BED_TIME: float = 2.5
const BED_LEVEL: float = -12.0
const QUIET: float = -48.0
const GROUNDS: Array[StringName] = [&"sand", &"stone", &"grass", &"water"]
const TREADS: int = 3

# -------------------------------------------------------------------------------------------------

const PLACEHOLDER_STINGS: Dictionary[StringName, String] = {
	&"hit": "res://assets/audio/hit_placeholder.ogg",
	&"crit": "res://assets/audio/crit_placeholder.ogg",
	&"fell": "res://assets/audio/fell_placeholder.ogg",
	&"turn": "res://assets/audio/turn_placeholder.ogg",
	&"pick": "res://assets/audio/pick_placeholder.ogg",
	&"shift": "res://assets/audio/shift_placeholder.ogg",
	&"weather": "res://assets/audio/weather_placeholder.ogg",
	&"gather": "res://assets/audio/gather_placeholder.ogg",
	&"raise": "res://assets/audio/raise_placeholder.ogg",
	&"rest": "res://assets/audio/rest_placeholder.ogg",
	&"won": "res://assets/audio/win_placeholder.ogg",
	&"step_sand1": "res://assets/audio/step_sand1_placeholder.ogg",
	&"step_sand2": "res://assets/audio/step_sand2_placeholder.ogg",
	&"step_sand3": "res://assets/audio/step_sand3_placeholder.ogg",
	&"step_stone1": "res://assets/audio/step_stone1_placeholder.ogg",
	&"step_stone2": "res://assets/audio/step_stone2_placeholder.ogg",
	&"step_stone3": "res://assets/audio/step_stone3_placeholder.ogg",
	&"step_grass1": "res://assets/audio/step_grass1_placeholder.ogg",
	&"step_grass2": "res://assets/audio/step_grass2_placeholder.ogg",
	&"step_grass3": "res://assets/audio/step_grass3_placeholder.ogg",
	&"step_water1": "res://assets/audio/step_water1_placeholder.wav",
	&"step_water2": "res://assets/audio/step_water2_placeholder.wav",
	&"step_water3": "res://assets/audio/step_water3_placeholder.wav",
	&"splash": "res://assets/audio/splash_placeholder.wav",
}

const PLACEHOLDER_TRACKS: Dictionary[StringName, String] = {
	&"title": "res://assets/audio/music_title_placeholder.mp3",
	&"world": "res://assets/audio/music_world_placeholder.ogg",
	&"battle": "res://assets/audio/music_battle_placeholder.mp3",
	&"hub": "res://assets/audio/music_hub_placeholder.ogg",
}

const PLACEHOLDER_BEDS: Dictionary[StringName, String] = {
	&"sands": "res://assets/audio/amb_sands_placeholder.wav",
	&"mountains": "res://assets/audio/amb_mountains_placeholder.wav",
	&"forest": "res://assets/audio/amb_forest_placeholder.wav",
	&"tower": "res://assets/audio/amb_tower_placeholder.wav",
	&"battle": "res://assets/audio/amb_battle_placeholder.wav",
}

# -------------------------------------------------------------------------------------------------

@export var stings: Dictionary[StringName, AudioStream] = {}
@export var tracks: Dictionary[StringName, AudioStream] = {}
@export var beds: Dictionary[StringName, AudioStream] = {}

var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer = null
var _spare: AudioStreamPlayer = null
var _bed: AudioStreamPlayer = null
var _bed_spare: AudioStreamPlayer = null
var _swap: Tween = null
var _bed_swap: Tween = null
var _next: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Plays a one-shot sound on the next free voice, round-robin across the eight.
func play_sound(key: StringName) -> void:
	var stream: AudioStream = stings.get(key, null)
	if stream == null or _voices.is_empty():
		return
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = stream
	voice.play()
	pass

# The stream registered under that key, or null.
func get_sound(key: StringName) -> AudioStream:
	return stings.get(key, null)

# One of the three footfall samples for a ground material, wrapping on the index.
func get_footstep(ground: StringName, index: int) -> AudioStream:
	return get_sound(StringName("step_%s%d" % [ground, posmod(index, TREADS) + 1]))

# -------------------------------------------------------------------------------------------------

# Crossfades to a music track, unless it is already the one playing.
func play_music(key: StringName) -> void:
	var stream: AudioStream = tracks.get(key, null)
	if stream == null or _music == null or (_music.stream == stream and _music.playing):
		return
	var rising: AudioStreamPlayer = _spare
	_spare = _music
	_music = rising
	_swap = _blend(_swap, _music, _spare, stream, FADE_TIME, 0.0)
	pass

# Fades the current track down to silence and stops it.
func fade_music(time: float = FADE_TIME) -> void:
	if _music == null or not _music.playing:
		return
	if _swap != null:
		_swap.kill()
	_swap = create_tween()
	_swap.tween_property(_music, "volume_db", QUIET, time)
	_swap.tween_callback(_music.stop)
	pass

# Cuts both music players dead, with no fade.
func stop_music() -> void:
	if _swap != null:
		_swap.kill()
	for player: AudioStreamPlayer in [_music, _spare]:
		if player != null:
			player.stop()
	pass

# -------------------------------------------------------------------------------------------------

# Crossfades the ambience bed under the music; an unknown key fades the bed out.
func play_ambience(key: StringName) -> void:
	var stream: AudioStream = beds.get(key, null)
	if _bed == null:
		return
	elif stream == null:
		_calm(BED_TIME)
		return
	elif _bed.stream == stream and _bed.playing:
		return
	var rising: AudioStreamPlayer = _bed_spare
	_bed_spare = _bed
	_bed = rising
	_bed_swap = _blend(_bed_swap, _bed, _bed_spare, stream, BED_TIME, BED_LEVEL)
	pass

# -------------------------------------------------------------------------------------------------

# Sets one audio bus to a 0..1 level, converted to decibels.
func set_bus_volume(bus: StringName, loud: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(clampf(loud, 0.0, 1.0)))
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the bus pair, the four music and bed players and the eight voices.
func _ready() -> void:
	_fill_placeholders()
	_raise_bus(MUSIC_BUS)
	_raise_bus(SOUND_BUS)
	_music = _player("Music", MUSIC_BUS)
	_spare = _player("Music2", MUSIC_BUS)
	_bed = _player("Bed", SOUND_BUS)
	_bed_spare = _player("Bed2", SOUND_BUS)
	for index: int in range(VOICES):
		_voices.append(_player("Voice%d" % (index + 1), SOUND_BUS))
	pass

# Stops every player and drops the stream references so the autoload frees cleanly.
func _exit_tree() -> void:
	for player: AudioStreamPlayer in [_music, _spare, _bed, _bed_spare]:
		if player != null:
			player.stop()
			player.stream = null
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
		voice.stream = null
	stings.clear()
	tracks.clear()
	beds.clear()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Adds a named AudioStreamPlayer on a bus and returns it.
func _player(called: String, bus: StringName) -> AudioStreamPlayer:
	var made: AudioStreamPlayer = AudioStreamPlayer.new()
	made.name = called
	made.bus = bus
	add_child(made)
	return made

# Raises one player while lowering the other over a time, stopping the faded one.
func _blend(running: Tween, rising: AudioStreamPlayer, falling: AudioStreamPlayer,
		stream: AudioStream, time: float, loud: float) -> Tween:
	if running != null:
		running.kill()
	rising.stream = stream
	rising.volume_db = QUIET
	rising.play()
	var beat: Tween = create_tween()
	beat.set_parallel(true)
	beat.tween_property(rising, "volume_db", loud, time)
	if falling.playing:
		beat.tween_property(falling, "volume_db", QUIET, time)
		beat.chain().tween_callback(falling.stop)
	return beat

# Fades the ambience bed out over a time and stops it.
func _calm(time: float) -> void:
	if _bed == null or not _bed.playing:
		return
	if _bed_swap != null:
		_bed_swap.kill()
	_bed_swap = create_tween()
	_bed_swap.tween_property(_bed, "volume_db", QUIET, time)
	_bed_swap.tween_callback(_bed.stop)
	pass

# Loads a CC0 placeholder for every key nothing has been authored for yet.
func _fill_placeholders() -> void:
	for key: StringName in PLACEHOLDER_STINGS:
		if not stings.has(key):
			stings[key] = load(PLACEHOLDER_STINGS[key]) as AudioStream
	for key: StringName in PLACEHOLDER_TRACKS:
		if not tracks.has(key):
			tracks[key] = _looping(PLACEHOLDER_TRACKS[key])
	for key: StringName in PLACEHOLDER_BEDS:
		if not beds.has(key):
			beds[key] = _looping(PLACEHOLDER_BEDS[key])
	pass

# Loads a stream and turns looping on, whichever of the three formats it is.
func _looping(path: String) -> AudioStream:
	var stream: AudioStream = load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
	elif stream is AudioStreamWAV:
		var wave: AudioStreamWAV = stream as AudioStreamWAV
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin = 0
		wave.loop_end = roundi(wave.get_length() * float(wave.mix_rate))
	return stream

# Adds a bus of that name routed to Master, if the project does not define one.
func _raise_bus(bus: StringName) -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")
	pass
