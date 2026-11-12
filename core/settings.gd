extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal changed()
signal device_changed(pad: bool)

# -------------------------------------------------------------------------------------------------

enum Vision { TYPICAL, PROTANOPIA, DEUTERANOPIA, TRITANOPIA }
enum Overlap { NONE, SHARED, CONFLICT }

# -------------------------------------------------------------------------------------------------

const FILE: String = "settings.json"

const BUSES: Dictionary[StringName, StringName] = {
	&"Master": &"master_volume",
	&"Music": &"music_volume",
	&"Sound": &"sound_volume",
}

const LANGUAGE_DEFAULT: String = "en"
const RENDER_LEAST: float = 0.2
const FINEST: Array[StringName] = [&"resolution", &"smoothing", &"filtering"]
const NATIVE: float = 0.95
const OLD_TOGGLES: Array[StringName] = [&"ambient_occlusion", &"bloom", &"haze", &"shadows",
		&"brushwork", &"global_light", &"indirect_light", &"reflections"]
const SENSITIVITY_LEAST: float = 0.25
const SENSITIVITY_MOST: float = 2.0
const VISIONS: Array[String] = ["Typical", "Protanopia (red-weak)", "Deuteranopia (green-weak)",
		"Tritanopia (blue-weak)"]
const VISION_SHADER: String = "res://interface/colour_vision.gdshader"
const VISION_LAYER: int = 128
const SWITCHES: Array[StringName] = [&"screen_shake", &"hit_stop", &"keep_running", &"invert_turn",
		&"invert_tilt", &"reduce_motion"]

const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080),
		Vector2i(2560, 1440), Vector2i(3840, 2160)]

const BINDABLE: Array[StringName] = [&"move_up", &"move_down", &"move_left", &"move_right",
		&"jump", &"dash", &"crouch", &"attack", &"lock", &"spell_down", &"spell_up",
		&"spell_right", &"spell_left", &"interact", &"mount", &"feature",
		&"select", &"cancel", &"slot_1", &"slot_2", &"slot_3",
		&"slot_4", &"battle_cancel", &"battle_confirm", &"empower", &"defend", &"pause",
		&"map", &"quick_save", &"quick_load", &"tab_left", &"tab_right", &"focus_left",
		&"focus_right"]

const PAD_BUTTONS: Dictionary[int, String] = {
	JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle",
	JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_LEFT_STICK: "L3",
	JOY_BUTTON_RIGHT_STICK: "R3", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_DPAD_UP: "Pad Up", JOY_BUTTON_DPAD_DOWN: "Pad Down",
	JOY_BUTTON_DPAD_LEFT: "Pad Left", JOY_BUTTON_DPAD_RIGHT: "Pad Right",
	JOY_BUTTON_TOUCHPAD: "Touchpad",
}
const PAD_AXES: Dictionary[int, String] = {
	JOY_AXIS_TRIGGER_LEFT: "L2", JOY_AXIS_TRIGGER_RIGHT: "R2",
}
const STICK_PUSH: float = 0.5
const STICK_LET_GO: float = 0.3

const RENAMED_ACTIONS: Dictionary[StringName, StringName] = {&"slide": &"dash"}

const IN_WORLD: int = 1
const IN_MENUS: int = 2
const IN_BATTLE: int = 4
const EVERYWHERE: int = 7
const USED_IN: Dictionary[StringName, int] = {
	&"move_up": IN_WORLD | IN_BATTLE, &"move_down": IN_WORLD | IN_BATTLE,
	&"move_left": IN_WORLD | IN_BATTLE, &"move_right": IN_WORLD | IN_BATTLE,
	&"jump": IN_WORLD, &"dash": IN_WORLD, &"crouch": IN_WORLD, &"attack": IN_WORLD, &"lock": IN_WORLD,
	&"interact": IN_WORLD, &"spell_down": IN_WORLD, &"spell_up": IN_WORLD,
	&"spell_right": IN_WORLD, &"spell_left": IN_WORLD,
	&"mount": IN_WORLD, &"feature": IN_WORLD | IN_MENUS, &"select": IN_MENUS, &"cancel": IN_MENUS,
	&"slot_1": IN_BATTLE, &"slot_2": IN_BATTLE, &"slot_3": IN_BATTLE, &"slot_4": IN_BATTLE,
	&"battle_cancel": IN_BATTLE, &"battle_confirm": IN_BATTLE, &"empower": IN_BATTLE,
	&"defend": IN_BATTLE, &"pause": EVERYWHERE, &"map": IN_WORLD | IN_MENUS,
	&"quick_save": EVERYWHERE, &"quick_load": EVERYWHERE,
	&"tab_left": IN_MENUS, &"tab_right": IN_MENUS,
	&"focus_left": IN_MENUS | IN_BATTLE, &"focus_right": IN_MENUS | IN_BATTLE,
}

const NAMES: Dictionary[StringName, String] = {
	&"move_up": "Walk Up", &"move_down": "Walk Down", &"move_left": "Walk Left",
	&"move_right": "Walk Right", &"jump": "Jump", &"dash": "Dash, Hold to Run",
	&"crouch": "Slide", &"attack": "Attack", &"lock": "Lock On",
	&"spell_down": "Cast: Down Spell", &"spell_up": "Cast: Up Spell",
	&"spell_right": "Cast: Right Spell", &"spell_left": "Cast: Left Spell",
	&"interact": "Interact", &"mount": "Summon or Dismiss Mounts",
	&"feature": "Change Shape or Menu View",
	&"select": "Choose",
	&"cancel": "Back", &"slot_1": "Battle: First Entry", &"slot_2": "Battle: Second Entry",
	&"slot_3": "Battle: Third Entry", &"slot_4": "Battle: Fourth Entry",
	&"battle_cancel": "Battle: Cancel", &"battle_confirm": "Battle: Confirm",
	&"empower": "Battle: Empower", &"defend": "Battle: Defend", &"pause": "Pause",
	&"map": "Map", &"quick_save": "Quick Save", &"quick_load": "Quick Load",
	&"tab_left": "Previous Pocket", &"tab_right": "Next Pocket",
	&"focus_left": "Previous Ally or Tab", &"focus_right": "Next Ally or Tab",
}

# -------------------------------------------------------------------------------------------------

var master_volume: float = 1.0
var music_volume: float = 1.0
var sound_volume: float = 1.0

var fullscreen: bool = false
var window_size: Vector2i = Vector2i(1280, 720)
var screen_shake: bool = true
var camera_sensitivity: float = 1.0
var colour_vision: Vision = Vision.TYPICAL
var vision_strength: float = 1.0
var hit_stop: bool = true
var keep_running: bool = false
var invert_turn: bool = false
var invert_tilt: bool = false
var reduce_motion: bool = false

var graphics: Dictionary[StringName, int] = Graphics.defaults(Graphics.Tier.LOW)
var language: String = LANGUAGE_DEFAULT

var bindings: Dictionary[StringName, Dictionary] = {}
var pad_active: bool = false

var _vision: ColorRect = null
var _full_quality: bool = false
var _latched: Dictionary[StringName, bool] = {}
var _asked: int = 0
var _answers: Dictionary[StringName, bool] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Pushes every stored setting at the engine and tells the interface to repaint.
func apply() -> void:
	for bus: StringName in BUSES:
		_raise_bus(bus, get(BUSES[bus]))
	TranslationServer.set_locale(language)
	apply_display()
	apply_pacing()
	apply_vision()
	changed.emit()
	pass

# Lays the colour vision filter over the whole screen at its strength, or takes it away.
func apply_vision() -> void:
	if _vision == null:
		return
	_vision.visible = colour_vision != Vision.TYPICAL and vision_strength > 0.0
	var paint: ShaderMaterial = _vision.material as ShaderMaterial
	paint.set_shader_parameter(&"kind", int(colour_vision))
	paint.set_shader_parameter(&"strength", vision_strength)
	pass

# Sets the colour vision the screen is corrected for, saves and announces it.
func set_colour_vision(kind: int) -> void:
	colour_vision = clampi(kind, 0, Vision.size() - 1) as Vision
	apply_vision()
	save()
	changed.emit()
	pass

# Sets how strongly the screen is corrected for colour vision, 0..1, saves and announces it.
func set_vision_strength(level: float) -> void:
	vision_strength = clampf(level, 0.0, 1.0)
	apply_vision()
	save()
	changed.emit()
	pass

# Turns one of the plain switches (SWITCHES) on or off, saves and announces it.
func set_switch(key: StringName, on: bool) -> void:
	if not SWITCHES.has(key):
		return
	set(key, on)
	Widgets.still = reduce_motion
	save()
	changed.emit()
	pass

# Which way the camera turns or tilts for a push, flipped where the player asked for it.
func look_sign(tilting: bool) -> float:
	return -1.0 if (invert_tilt if tilting else invert_turn) else 1.0

# Sets one bus level, saves and announces it.
func set_volume(bus: StringName, level: float) -> void:
	if not BUSES.has(bus):
		return
	set(BUSES[bus], clampf(level, 0.0, 1.0))
	_raise_bus(bus, clampf(level, 0.0, 1.0))
	save()
	changed.emit()
	pass

# The stored level of a bus, 0..1.
func volume_of(bus: StringName) -> float:
	return float(get(BUSES[bus])) if BUSES.has(bus) else 1.0

# -------------------------------------------------------------------------------------------------

# Turns fullscreen on or off, saves and announces it.
func set_fullscreen(on: bool) -> void:
	fullscreen = on
	apply_display()
	save()
	changed.emit()
	pass

# Sets the windowed resolution, saves and announces it.
func set_window_size(size: Vector2i) -> void:
	window_size = size
	apply_display()
	save()
	changed.emit()
	pass

# Sets how fast the mouse and the right stick turn the camera, as a share of the usual speed held
# between `SENSITIVITY_LEAST` and `SENSITIVITY_MOST`, saves and announces it.
func set_camera_sensitivity(level: float) -> void:
	camera_sensitivity = clampf(level, SENSITIVITY_LEAST, SENSITIVITY_MOST)
	save()
	changed.emit()
	pass

# Sets one graphics option (`Graphics.OPTIONS`) to one of the choices it offers on this
# machine, saves and announces it.
func set_option(key: StringName, index: int) -> void:
	if not Graphics.OPTIONS.has(key):
		return
	graphics[key] = Graphics.fitted(key, index)
	_apply_graphics()
	pass

# Sets the graphics quality, Low to Ultra: every option a tier has a say in goes to that tier's
# (`Graphics.PRESETS`), and each can be changed again afterwards. Saves and announces it.
func set_quality(tier: int) -> void:
	graphics.merge(Graphics.preset(tier), true)
	_apply_graphics()
	pass

# The languages the game can be played in: English, which it is written in, and every one a
# translation has been added for (Project Settings > Localization > Translations).
func languages() -> PackedStringArray:
	var found: PackedStringArray = [LANGUAGE_DEFAULT]
	for code: String in TranslationServer.get_loaded_locales():
		if not found.has(code):
			found.append(code)
	return found

# A language's own name, as the settings list it.
func language_name(code: String) -> String:
	return TranslationServer.get_locale_name(code)

# Sets the language the game speaks, saves and announces it; one without a translation is
# refused.
func set_language(code: String) -> void:
	if not languages().has(code):
		return
	language = code
	TranslationServer.set_locale(code)
	save()
	changed.emit()
	pass

# The choice a graphics option stands at, as an index into what it offers.
func option(key: StringName) -> int:
	return graphics.get(key, 0)

# The graphics quality the options add up to: a tier, or Custom once one of them has been moved.
func quality() -> int:
	return Graphics.tier_of(graphics)

# How far the dressing, the grass and the like are drawn, as a share of how far they are drawn
# with Draw Distance at High.
func draw_reach() -> float:
	return Graphics.REACH[clampi(option(&"detail"), 0, Graphics.REACH.size() - 1)]

# The window sizes that fit on this screen, never empty.
func offered_sizes() -> Array[Vector2i]:
	var screen: Vector2i = DisplayServer.screen_get_size()
	var offered: Array[Vector2i] = []
	for each: Vector2i in SIZES:
		if each.x <= screen.x and each.y <= screen.y:
			offered.append(each)
	if offered.is_empty():
		offered.append(SIZES[0])
	return offered

# Puts the window into fullscreen, or windowed at the stored size and centred.
func apply_display() -> void:
	if fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(window_size)
	var gap: Vector2 = Vector2(DisplayServer.screen_get_size() - window_size) * 0.5
	DisplayServer.window_set_position(Vector2i(gap))
	pass

# Paces the frames the way the player chose: held to the screen's refresh or not, and to at most
# so many a second.
func apply_pacing() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if option(&"vsync") > 0
			else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = Graphics.CAPS[clampi(option(&"frame_cap"), 0, Graphics.CAPS.size() - 1)]
	pass

# Draws the 3D at the screen's own resolution, smoothed and filtered the finest the options go
# (`FINEST`), whatever the player chose, for as long as a screen that costs little and is looked
# at closely holds it so (the title; Roberto, October 2026), and at the player's own choice
# again once it lets go. The choice itself is never changed. Ultra's own column is not it:
# Ultra draws 1296 lines and scales them up, which any taller screen shows.
func hold_full_quality(on: bool) -> void:
	_full_quality = on
	fit_render_scale()
	pass

# Draws the 3D at the chosen number of lines whatever the screen (Render Resolution, never more
# than the screen has), scaled up to it the chosen way (Upscaling), so a Retina or 4K display
# costs what a 1080p one does; the interface keeps the screen's full resolution. A picture drawn
# at the screen's own lines, or nearly, is not scaled at all. Edges are smoothed the way the
# player chose (`Graphics.Smoothing`), and textures filtered as sharply as they asked; all of it
# at its finest while a screen holds full quality (`hold_full_quality()`). Nothing here works
# over time: temporal antialiasing and the temporal upscalers treat every star as noise while
# the camera turns, so the sky empties and slowly fills again when it stops.
func fit_render_scale() -> void:
	var view: Viewport = get_viewport()
	var tall: float = maxf(float(view.get_texture().get_size().y), 1.0)
	var lines: float = float(Graphics.LINES[clampi(_option_now(&"resolution"), 0,
			Graphics.LINES.size() - 1)])
	var scale: float = clampf(lines / tall, RENDER_LEAST, 1.0) if lines > 0.0 else 1.0
	view.scaling_3d_scale = scale
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	if scale < NATIVE:
		match _option_now(&"upscaling"):
			Graphics.Upscaling.FSR:
				view.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			Graphics.Upscaling.METALFX:
				view.scaling_3d_mode = Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	view.anisotropic_filtering_level = _option_now(&"filtering") \
			as Viewport.AnisotropicFiltering
	smooth(view)
	pass

# Smooths one viewport's edges the way the player chose, the main one or a portrait's.
func smooth(view: Viewport) -> void:
	view.use_taa = false
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	view.msaa_3d = Viewport.MSAA_DISABLED
	match _option_now(&"smoothing"):
		Graphics.Smoothing.FXAA:
			view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		Graphics.Smoothing.SMAA:
			view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
		Graphics.Smoothing.MSAA_2:
			view.msaa_3d = Viewport.MSAA_2X
		Graphics.Smoothing.MSAA_4:
			view.msaa_3d = Viewport.MSAA_4X
		Graphics.Smoothing.SMAA_MSAA:
			view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
			view.msaa_3d = Viewport.MSAA_2X
	pass

# What one graphics option stands at for drawing now: the player's choice, or the last and
# finest it offers while a screen holds full quality (the screen's own lines, both smoothings
# together, the sharpest filtering).
func _option_now(key: StringName) -> int:
	if _full_quality and FINEST.has(key):
		return Graphics.offered(key).size() - 1
	return option(key)

# =================================================================================================
# BINDINGS
# =================================================================================================

# Binds an action to a key or a mouse button, replacing the ones it had (what it answers to on a
# controller stays), and saves.
func rebind(action: StringName, event: InputEvent) -> bool:
	if not InputMap.has_action(action) or not bindable(event):
		return false
	_bind(action, event)
	bindings[action] = _keep(event)
	save()
	changed.emit()
	return true

# Whether an event is one the game will accept as a binding.
func bindable(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton

# The first key or mouse button bound to an action, or null.
func bound_event(action: StringName) -> InputEvent:
	for event: InputEvent in InputMap.action_get_events(action):
		if bindable(event):
			return event
	return null

# Whether an event is a fresh press of an action: a key or a button going down (never an echo),
# or a stick or a trigger pushed past half way after it had been let go. A stick or a trigger
# reports a run of values as it moves, every one of them past its dead zone and so "pressed";
# this answers once for the whole push, as a key does. Asked again about the same event, by
# whoever else it reaches, it gives the same answer.
func fresh_press(event: InputEvent, action: StringName) -> bool:
	if event.get_instance_id() != _asked:
		_asked = event.get_instance_id()
		_answers.clear()
	if _answers.has(action):
		return _answers[action]
	var fresh: bool = false
	if event is InputEventJoypadMotion:
		if event.is_action(action):
			var strength: float = event.get_action_strength(action)
			if strength >= STICK_PUSH and not _latched.get(action, false):
				_latched[action] = true
				fresh = true
			elif strength < STICK_LET_GO:
				_latched[action] = false
	else:
		fresh = event.is_action_pressed(action)
	_answers[action] = fresh
	return fresh

# What the player presses for an action on the device in their hands: the key, or the name of
# the controller's button while a controller is the last thing they touched. The names stand in
# for button icons until those are drawn.
func prompt_for(action: StringName) -> String:
	if not pad_active:
		return label_for(action)
	for event: InputEvent in InputMap.action_get_events(action):
		var button: InputEventJoypadButton = event as InputEventJoypadButton
		var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
		if button != null and PAD_BUTTONS.has(button.button_index):
			return tr(PAD_BUTTONS[button.button_index])
		elif motion != null and PAD_AXES.has(motion.axis):
			return tr(PAD_AXES[motion.axis])
	return label_for(action)

# What a binding reads as on the keys page.
func label_for(action: StringName) -> String:
	var event: InputEvent = bound_event(action)
	if event == null:
		return tr("unbound")
	elif event is InputEventKey:
		return _key_name(event as InputEventKey)
	elif event is InputEventMouseButton:
		return tr("Mouse %d") % (event as InputEventMouseButton).button_index
	return event.as_text()

# What a hint names for an action: the controller's button while a controller is in hand,
# otherwise its first key, rather than a mouse button bound before it (cancel's right click).
func hint_for(action: StringName) -> String:
	if pad_active:
		return prompt_for(action)
	for event: InputEvent in InputMap.action_get_events(action):
		if event is InputEventKey:
			return _key_name(event as InputEventKey)
	return prompt_for(action)

# A key's name on the player's own keyboard layout.
func _key_name(key: InputEventKey) -> String:
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code)

# How an action's binding stands beside the others': alone on its key; sharing it with an action
# used somewhere else (jumping in the world and ending a turn in a fight are both Space, and
# never meet); or in conflict with one used in the same place (USED_IN), where one press would
# mean two things.
func overlap_of(action: StringName) -> Overlap:
	var mine: InputEvent = bound_event(action)
	if mine == null:
		return Overlap.NONE
	var found: Overlap = Overlap.NONE
	for other: StringName in BINDABLE:
		if other == action:
			continue
		var theirs: InputEvent = bound_event(other)
		if theirs == null or not mine.is_match(theirs, false):
			continue
		if USED_IN.get(action, EVERYWHERE) & USED_IN.get(other, EVERYWHERE) != 0:
			return Overlap.CONFLICT
		found = Overlap.SHARED
	return found

# Drops every custom binding back to what the project defines.
func reset_bindings() -> void:
	bindings.clear()
	InputMap.load_from_project_settings()
	save()
	changed.emit()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Reads the window size from the project, loads the file, applies everything, and keeps the 3D
# render scale fitted to the window as it changes; listens under the pause menu too.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	window_size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width", 1280),
			ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	_read()
	_apply_bindings()
	_lay_vision()
	apply()
	get_viewport().size_changed.connect(fit_render_scale)
	fit_render_scale.call_deferred()
	pass

# Notes which device the player last touched, a controller or the keyboard and mouse, and says
# so when it changes, so every prompt on screen can name the right button; and answers the
# platform's fullscreen key (Alt+Enter), which the engine's own handler would switch behind the
# saved setting's back.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_toggle_fullscreen", false, true):
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()
		return
	var motion: InputEventJoypadMotion = event as InputEventJoypadMotion
	var pad: bool = pad_active
	if event is InputEventJoypadButton or (motion != null
			and absf(motion.axis_value) > STICK_PUSH):
		pad = true
	elif (event is InputEventKey or event is InputEventMouseButton) \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		pad = false
	if pad != pad_active:
		pad_active = pad
		device_changed.emit(pad)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays the colour vision filter on a layer over everything, hidden until it is asked for.
func _lay_vision() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "Vision"
	layer.layer = VISION_LAYER
	add_child(layer)
	_vision = ColorRect.new()
	_vision.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vision.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = load(VISION_SHADER) as Shader
	_vision.material = paint
	_vision.hide()
	layer.add_child(_vision)
	pass

# Writes every setting to user://settings.json, by way of AtomicFile so a crash mid-write never
# loses them.
func save() -> void:
	AtomicFile.write_text(UserData.path(FILE), JSON.stringify({
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sound_volume": sound_volume,
		"fullscreen": fullscreen,
		"window_width": window_size.x,
		"window_height": window_size.y,
		"screen_shake": screen_shake,
		"camera_sensitivity": camera_sensitivity,
		"colour_vision": colour_vision,
		"vision_strength": vision_strength,
		"hit_stop": hit_stop,
		"keep_running": keep_running,
		"invert_turn": invert_turn,
		"invert_tilt": invert_tilt,
		"reduce_motion": reduce_motion,
		"graphics": graphics,
		"language": language,
		"bindings": bindings,
	}, "\t"))
	pass

# Reads the settings file over the defaults, clamping what it finds; the backup its last write
# kept stands in when the file will not parse.
func _read() -> void:
	var kept: Dictionary = AtomicFile.read_dictionary(UserData.path(FILE))
	if kept.is_empty():
		return
	master_volume = clampf(float(kept.get("master_volume", master_volume)), 0.0, 1.0)
	music_volume = clampf(float(kept.get("music_volume", music_volume)), 0.0, 1.0)
	sound_volume = clampf(float(kept.get("sound_volume", sound_volume)), 0.0, 1.0)
	fullscreen = bool(kept.get("fullscreen", fullscreen))
	window_size = Vector2i(int(kept.get("window_width", window_size.x)),
			int(kept.get("window_height", window_size.y)))
	screen_shake = bool(kept.get("screen_shake", screen_shake))
	camera_sensitivity = clampf(float(kept.get("camera_sensitivity", camera_sensitivity)),
			SENSITIVITY_LEAST, SENSITIVITY_MOST)
	colour_vision = clampi(int(kept.get("colour_vision", colour_vision)), 0,
			Vision.size() - 1) as Vision
	vision_strength = clampf(float(kept.get("vision_strength", vision_strength)), 0.0, 1.0)
	for key: StringName in [&"hit_stop", &"keep_running", &"invert_turn", &"invert_tilt",
			&"reduce_motion"]:
		set(key, bool(kept.get(String(key), get(key))))
	Widgets.still = reduce_motion
	_read_graphics(kept)
	language = str(kept.get("language", LANGUAGE_DEFAULT))
	if not languages().has(language):
		language = LANGUAGE_DEFAULT
	bindings.clear()
	for action: Variant in kept.get("bindings", {}):
		var called: StringName = RENAMED_ACTIONS.get(StringName(str(action)), StringName(str(action)))
		bindings[called] = (kept.get("bindings", {}) as Dictionary)[action]
	pass

# Reads the graphics options over a tier's own: each stored choice held to what its option
# offers here. A file from before the options were kept one by one gives its tier (`quality`),
# its antialiasing where that is still offered (the temporal one it once had becomes SMAA) and
# the effects it had switched (`OLD_TOGGLES`): one it had off is off, and one it had on stands
# where its tier puts it or, where its tier leaves it off, where Ultra does.
func _read_graphics(kept: Dictionary) -> void:
	var stored: Variant = kept.get("graphics")
	graphics = Graphics.defaults(int(kept.get("quality", Graphics.Tier.LOW)))
	if typeof(stored) == TYPE_DICTIONARY:
		for key: StringName in Graphics.OPTIONS:
			var index: int = int((stored as Dictionary).get(String(key), graphics.get(key, 0)))
			graphics[key] = Graphics.fitted(key, index)
		return
	var edges: int = int(kept.get("antialiasing", graphics[&"smoothing"]))
	graphics[&"smoothing"] = Graphics.fitted(&"smoothing", edges) \
			if edges <= Graphics.Smoothing.SMAA_MSAA else Graphics.Smoothing.SMAA
	var fullest: Dictionary[StringName, int] = Graphics.defaults(Graphics.Tier.ULTRA)
	for key: StringName in OLD_TOGGLES:
		if not kept.has(String(key)):
			continue
		var lit: int = graphics[key] if graphics[key] > 0 else fullest[key]
		graphics[key] = lit if bool(kept[String(key)]) else 0
	pass

# Pushes the graphics options at the viewport and the frame's pacing, saves and announces them
# for the world to take (`GameEnvironment.apply_settings()`).
func _apply_graphics() -> void:
	fit_render_scale()
	apply_pacing()
	save()
	changed.emit()
	pass

# Pushes the stored bindings into the InputMap.
func _apply_bindings() -> void:
	for action: StringName in bindings:
		if not InputMap.has_action(action):
			continue
		var event: InputEvent = _revive(bindings[action])
		if event == null:
			continue
		_bind(action, event)
	pass

# Puts a key or a mouse button on an action in place of the ones it had, leaving what it answers
# to on a controller alone.
func _bind(action: StringName, event: InputEvent) -> void:
	for old: InputEvent in InputMap.action_get_events(action):
		if bindable(old):
			InputMap.action_erase_event(action, old)
	InputMap.action_add_event(action, event)
	pass

# One input event as a dictionary JSON can hold.
func _keep(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		return {"kind": "key", "code": key.physical_keycode if key.physical_keycode != KEY_NONE
				else key.keycode}
	elif event is InputEventMouseButton:
		return {"kind": "mouse", "code": (event as InputEventMouseButton).button_index}
	return {}

# Rebuilds an input event from its stored dictionary.
func _revive(kept: Variant) -> InputEvent:
	if typeof(kept) != TYPE_DICTIONARY:
		return null
	var raw: Dictionary = kept as Dictionary
	var code: int = int(raw.get("code", 0))
	match str(raw.get("kind", "")):
		"key":
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = code as Key
			return key
		"mouse":
			var click: InputEventMouseButton = InputEventMouseButton.new()
			click.button_index = code as MouseButton
			return click
	return null

# Sets a bus to a 0..1 level and mutes it at zero.
func _raise_bus(bus: StringName, level: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	if index < 0:
		return
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.0001)))
	AudioServer.set_bus_mute(index, level <= 0.0)
	pass
