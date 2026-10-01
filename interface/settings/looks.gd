class_name LooksPage
extends SettingsPage

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var whole: CheckButton = %Whole
@onready var shake: CheckButton = %Shake
@onready var compass: CheckButton = %Compass
@onready var sizes: OptionButton = %Sizes
@onready var quality: OptionButton = %Quality
@onready var edges: OptionButton = %Edges
@onready var effects: VBoxContainer = %Effects

var _pips: Dictionary[StringName, CheckButton] = {}

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the fullscreen, size, shake, corner map, quality, antialiasing and effect controls, and
# repaints whenever a setting changes, since a tier moves the others.
func _ready() -> void:
	whole.toggled.connect(func(on: bool) -> void: Settings.set_fullscreen(on))
	shake.toggled.connect(func(on: bool) -> void: Settings.set_shake(on))
	compass.toggled.connect(func(on: bool) -> void: Settings.set_map_turns(on))
	sizes.item_selected.connect(_on_size)
	for index: int in range(Settings.QUALITIES.size()):
		quality.add_item(Settings.QUALITIES[index], index)
	quality.item_selected.connect(func(index: int) -> void: Settings.set_quality(index))
	for index: int in range(Settings.SMOOTHINGS.size()):
		edges.add_item(Settings.SMOOTHINGS[index], index)
	edges.item_selected.connect(func(index: int) -> void: Settings.set_smoothing(index))
	Settings.changed.connect(repaint)
	_build_effects()
	pass

# Puts every graphics control where the stored settings are.
func repaint() -> void:
	whole.set_pressed_no_signal(Settings.fullscreen)
	shake.set_pressed_no_signal(Settings.screen_shake)
	compass.set_pressed_no_signal(Settings.map_turns)
	sizes.clear()
	var offered: Array[Vector2i] = Settings.offered_sizes()
	for index: int in range(offered.size()):
		sizes.add_item("%d x %d" % [offered[index].x, offered[index].y], index)
		if offered[index] == Settings.window_size:
			sizes.selected = index
	sizes.disabled = Settings.fullscreen
	quality.selected = Settings.quality
	edges.selected = Settings.smoothing
	for mark: StringName in _pips:
		_pips[mark].set_pressed_no_signal(Settings.look(mark))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one checkbox per night effect.
func _build_effects() -> void:
	Widgets.clear(effects)
	_pips.clear()
	for mark: StringName in Settings.LOOKS:
		var pip: CheckButton = CheckButton.new()
		pip.text = Settings.LOOKS[mark]
		pip.focus_mode = Control.FOCUS_ALL
		pip.add_theme_font_size_override(&"font_size", 18)
		pip.toggled.connect(func(on: bool) -> void: Settings.set_look(mark, on))
		effects.add_child(pip)
		_pips[mark] = pip
	pass

# Sets the window size from the picker.
func _on_size(index: int) -> void:
	var offered: Array[Vector2i] = Settings.offered_sizes()
	if index >= 0 and index < offered.size():
		Settings.set_window_size(offered[index])
	pass
