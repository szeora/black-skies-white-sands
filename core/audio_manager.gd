extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MUSIC_BUS: StringName = &"Music"
const SOUND_BUS: StringName = &"Sound"
const BED_BUS: StringName = &"Ambience"
const VOICES: int = 8
const FADE_TIME: float = 1.5
const BED_TIME: float = 2.5
const BED_LEVEL: float = -12.0
const QUIET: float = -48.0
const GROUNDS: Array[StringName] = [&"sand", &"stone", &"grass", &"water"]
const TREADS: int = 3
const MUFFLE_TIME: float = 0.35
const MUFFLE_CUTOFF: float = 520.0
const MUFFLE_DROP: float = -5.0
const MUFFLE_ECHO: float = 0.16
const OPEN_CUTOFF: float = 20500.0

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
	&"jump": "res://assets/audio/jump_placeholder.wav",
	&"land": "res://assets/audio/land_placeholder.wav",
	&"dash": "res://assets/audio/dash_placeholder.wav",
	&"slide": "res://assets/audio/slide_placeholder.wav",
	&"wave1": "res://assets/audio/wave1_placeholder.wav",
	&"wave2": "res://assets/audio/wave2_placeholder.wav",
	&"wave3": "res://assets/audio/wave3_placeholder.wav",
	&"wave4": "res://assets/audio/wave4_placeholder.wav",
	&"call_scops": "res://assets/audio/call_scops_placeholder.wav",
	&"call_tawny": "res://assets/audio/call_tawny_placeholder.wav",
	&"croak": "res://assets/audio/croak_placeholder.wav",
	&"move": "res://assets/audio/ui_move_placeholder.wav",
	&"confirm": "res://assets/audio/ui_confirm_placeholder.wav",
	&"back": "res://assets/audio/ui_back_placeholder.wav",
	&"page": "res://assets/audio/ui_page_placeholder.wav",
	&"open": "res://assets/audio/ui_open_placeholder.wav",
	&"close": "res://assets/audio/ui_close_placeholder.wav",
	&"refuse": "res://assets/audio/ui_refuse_placeholder.wav",
	&"end_turn": "res://assets/audio/ui_end_turn_placeholder.wav",
	&"empower": "res://assets/audio/ui_empower_placeholder.wav",
	&"empower_off": "res://assets/audio/ui_empower_off_placeholder.wav",
	&"equip": "res://assets/audio/ui_equip_placeholder.wav",
	&"unequip": "res://assets/audio/ui_unequip_placeholder.wav",
	&"use": "res://assets/audio/ui_use_placeholder.wav",
	&"save": "res://assets/audio/ui_save_placeholder.wav",
	&"start": "res://assets/audio/ui_start_placeholder.wav",
}

const LOOPING_STINGS: Array[StringName] = [&"slide"]

# -------------------------------------------------------------------------------------------------

const SOUND_META: StringName = &"sound"
const PRESS_SOUND: StringName = &"confirm"
const MOVE_SOUND: StringName = &"move"
const PAGE_SOUND: StringName = &"page"
const SILENT: StringName = &""
const SLIDE_GAP: int = 6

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

var last_press: StringName = &""

var _voices: Array[AudioStreamPlayer] = []
var _music: AudioStreamPlayer = null
var _spare: AudioStreamPlayer = null
var _bed: AudioStreamPlayer = null
var _bed_spare: AudioStreamPlayer = null
var _swap: Tween = null
var _bed_swap: Tween = null
var _next: int = 0
var _muffles: Array[Array] = []
var _muffling: Tween = null
var _muffled: bool = false
var _heard_on: Dictionary[StringName, int] = {}
var _pressed_on: int = -8
var _stirred_on: int = -8
var _slid_on: int = -8

# =================================================================================================
# METHODS
# =================================================================================================

# Plays a one-shot sound on the next voice, round-robin across the eight, so a ninth cuts the
# oldest. A sound asked for again in the same frame (a blow landing on four foes at once) plays
# once: four copies would only stack louder and take half the voices.
func play_sound(key: StringName) -> void:
	var stream: AudioStream = stings.get(key, null)
	if stream == null or _voices.is_empty():
		return
	var frame: int = Engine.get_process_frames()
	if _heard_on.get(key, -1) == frame:
		return
	_heard_on[key] = frame
	var voice: AudioStreamPlayer = _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = stream
	voice.play()
	pass

# Plays an interface sound that is not a move of the focus (a press, a page turned, a menu opened
# or shut, a ring put on), and holds the focus's own sound back for the frame it would otherwise
# play over it: opening a menu moves the focus too, and should be heard once.
func play_press(key: StringName) -> void:
	if key == SILENT:
		return
	_pressed_on = Engine.get_process_frames()
	last_press = key
	play_sound(key)
	pass

# Names the sound a button makes when pressed in place of the common one: End Turn's, a ring's
# going on. `SILENT` (empty) is for a button whose handler plays its own.
func give_sound(button: Control, key: StringName) -> void:
	button.set_meta(SOUND_META, key)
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

# Muffles the music and the ambience as if heard through a wall (the pause menu), or clears them
# again, easing either way; the menu's own sounds stay clear.
func muffle(on: bool) -> void:
	if on == _muffled or _muffles.is_empty():
		return
	_muffled = on
	if _muffling != null:
		_muffling.kill()
	if on:
		_switch_muffle(true)
	_muffling = create_tween().set_parallel(true)
	for chain: Array in _muffles:
		_muffling.tween_property(chain[1], "cutoff_hz", MUFFLE_CUTOFF if on else OPEN_CUTOFF,
				MUFFLE_TIME).set_trans(Tween.TRANS_EXPO)
		_muffling.tween_property(chain[2], "volume_db", MUFFLE_DROP if on else 0.0, MUFFLE_TIME)
		_muffling.tween_property(chain[3], "wet", MUFFLE_ECHO if on else 0.0, MUFFLE_TIME)
	if not on:
		_muffling.chain().tween_callback(_switch_muffle.bind(false))
	pass

# Whether the music and the ambience are muffled now.
func muffled() -> bool:
	return _muffled

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts listening for every control that joins the tree from here on, which is everything but
# the autoloads before this one: an autoload enters the tree ahead of the pause menu and of every
# scene, and listening from `_ready()` would be too late for the buttons those are born with.
func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)
	get_tree().root.gui_focus_changed.connect(_on_focus_changed)
	pass

# Builds the buses, the four music and bed players and the eight voices. It runs through a pause,
# so the music plays on (muffled) behind the pause menu and the menu's own sounds are heard.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fill_placeholders()
	_raise_bus(MUSIC_BUS)
	_raise_bus(SOUND_BUS)
	_raise_bus(BED_BUS, SOUND_BUS)
	_muffles.append(_muffler(MUSIC_BUS))
	_muffles.append(_muffler(BED_BUS))
	_music = _player("Music", MUSIC_BUS)
	_spare = _player("Music2", MUSIC_BUS)
	_bed = _player("Bed", BED_BUS)
	_bed_spare = _player("Bed2", BED_BUS)
	for index: int in range(VOICES):
		_voices.append(_player("Voice%d" % (index + 1), SOUND_BUS))
	pass

# Notes that the player touched a key, a button or a stick, so a focus that moves this frame or
# the next moved by their hand and is heard; a focus a menu sets as it opens is not, nor one a
# click moves, which sounds as a press.
func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event is InputEventMouse:
		_stirred_on = Engine.get_process_frames()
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

# Every control that joins the tree is wired to sound, wherever it is made, so no screen has to
# remember to: a button when pressed (its own sound if it names one, `give_sound()`), a picker
# when an item is chosen, a row of tabs when turned, a slider as it moves, and every viewport's
# focus as it moves.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		(node as BaseButton).pressed.connect(_on_pressed.bind(node))
	if node is OptionButton:
		(node as OptionButton).item_selected.connect(func(_index: int) -> void:
				play_press(PRESS_SOUND))
	elif node is TabBar:
		(node as TabBar).tab_changed.connect(func(_index: int) -> void: play_press(PAGE_SOUND))
	elif node is TabContainer:
		(node as TabContainer).tab_changed.connect(func(_index: int) -> void:
				play_press(PAGE_SOUND))
	elif node is Slider:
		(node as Slider).value_changed.connect(_on_slid)
	elif node is SubViewport:
		(node as SubViewport).gui_focus_changed.connect(_on_focus_changed)
	pass

# A button pressed: the sound it names (`give_sound()`) at once, or else the common one at the
# frame's end, unless what the press did has sounded for itself by then (a ring going on, a save
# written, a refusal). A picker's button only opens its list.
func _on_pressed(button: BaseButton) -> void:
	if button is OptionButton or button.disabled:
		return
	if button.has_meta(SOUND_META):
		play_press(button.get_meta(SOUND_META))
		return
	_common_press.call_deferred(Engine.get_process_frames())
	pass

# Plays the common press, if nothing else of the interface has sounded since it was asked for.
func _common_press(asked_on: int) -> void:
	if _pressed_on < asked_on:
		play_press(PRESS_SOUND)
	pass

# The focus moving to another control by the player's hand: the soft tick of a cursor.
func _on_focus_changed(_control: Control) -> void:
	var frame: int = Engine.get_process_frames()
	if frame - _stirred_on > 1 or frame - _pressed_on <= 1:
		return
	play_sound(MOVE_SOUND)
	pass

# A slider dragged or stepped: a tick, a few frames apart at the least.
func _on_slid(_value: float) -> void:
	var frame: int = Engine.get_process_frames()
	var by_hand: bool = frame - _stirred_on <= 1 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if not by_hand or frame - _slid_on < SLIDE_GAP:
		return
	_slid_on = frame
	play_sound(MOVE_SOUND)
	pass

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

# Loads a CC0 placeholder for every key nothing has been authored for yet, the ones that play as
# a held loop (the slide's hiss) set looping.
func _fill_placeholders() -> void:
	for key: StringName in PLACEHOLDER_STINGS:
		if not stings.has(key):
			stings[key] = _looping(PLACEHOLDER_STINGS[key]) if LOOPING_STINGS.has(key) \
					else load(PLACEHOLDER_STINGS[key]) as AudioStream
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

# Adds a bus of that name routed to another (Master by default), if the project does not define
# one.
func _raise_bus(bus: StringName, into: StringName = &"Master") -> void:
	if AudioServer.get_bus_index(bus) >= 0:
		return
	AudioServer.add_bus()
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, into)
	pass

# Lays the muffle on a bus, switched off until wanted: a low-pass, a drop in level and a small
# room's echo; hands back the bus and the three effects.
func _muffler(bus: StringName) -> Array:
	var index: int = AudioServer.get_bus_index(bus)
	var low: AudioEffectLowPassFilter = AudioEffectLowPassFilter.new()
	low.cutoff_hz = OPEN_CUTOFF
	low.resonance = 0.6
	var drop: AudioEffectAmplify = AudioEffectAmplify.new()
	var room: AudioEffectReverb = AudioEffectReverb.new()
	room.room_size = 0.25
	room.damping = 0.7
	room.dry = 1.0
	room.wet = 0.0
	for effect: AudioEffect in [low, drop, room]:
		AudioServer.add_bus_effect(index, effect)
		AudioServer.set_bus_effect_enabled(index, AudioServer.get_bus_effect_count(index) - 1,
				false)
	return [bus, low, drop, room]

# Switches the muffle's effects (the last three on each of its buses) on, or off once it has
# cleared so they cost nothing while unheard.
func _switch_muffle(on: bool) -> void:
	for chain: Array in _muffles:
		var index: int = AudioServer.get_bus_index(chain[0])
		var count: int = AudioServer.get_bus_effect_count(index)
		for effect: int in range(count - 3, count):
			AudioServer.set_bus_effect_enabled(index, effect, on)
	pass
