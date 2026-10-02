class_name LooksPage
extends SettingsPage

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PICKER_SIZE: Vector2 = Vector2(240.0, 40.0)
const FONT_SIZE: int = 18

# -------------------------------------------------------------------------------------------------

@onready var whole: CheckButton = %Whole
@onready var shake: CheckButton = %Shake
@onready var compass: CheckButton = %Compass
@onready var sizes: OptionButton = %Sizes
@onready var quality: OptionButton = %Quality
@onready var options: GridContainer = %Options
@onready var note: Label = %Note

var pickers: Dictionary[StringName, OptionButton] = {}

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the fullscreen, size, shake, corner map and quality controls, builds a picker for every
# graphics option, and repaints whenever a setting changes, since a tier moves the options and
# an option moved by hand turns the tier to Custom.
func _ready() -> void:
	whole.toggled.connect(func(on: bool) -> void: Settings.set_fullscreen(on))
	shake.toggled.connect(func(on: bool) -> void: Settings.set_shake(on))
	compass.toggled.connect(func(on: bool) -> void: Settings.set_map_turns(on))
	sizes.item_selected.connect(_on_size)
	for index: int in range(Graphics.TIERS.size()):
		quality.add_item(Graphics.TIERS[index], index)
	quality.set_item_disabled(Graphics.Tier.CUSTOM, true)
	quality.item_selected.connect(func(index: int) -> void: Settings.set_quality(index))
	Settings.changed.connect(repaint)
	_build_options()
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
	quality.selected = Settings.quality()
	for option: StringName in pickers:
		pickers[option].selected = Settings.option(option)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one named picker per graphics option, holding the choices it offers on this machine;
# the one under the cursor or the focus has what it does written in the note below.
func _build_options() -> void:
	Widgets.clear(options)
	pickers.clear()
	for option: StringName in Graphics.OPTIONS:
		var called: Label = Label.new()
		called.text = Graphics.NAMES[option]
		called.add_theme_font_size_override(&"font_size", FONT_SIZE)
		options.add_child(called)
		var picker: OptionButton = OptionButton.new()
		picker.name = String(option).to_pascal_case()
		picker.custom_minimum_size = PICKER_SIZE
		var offered: Array[String] = Graphics.offered(option)
		for index: int in range(offered.size()):
			picker.add_item(offered[index], index)
		picker.item_selected.connect(func(index: int) -> void: Settings.set_option(option, index))
		picker.focus_entered.connect(_describe.bind(option))
		picker.mouse_entered.connect(_describe.bind(option))
		options.add_child(picker)
		pickers[option] = picker
	pass

# Writes what an option does in the note under the pickers.
func _describe(option: StringName) -> void:
	note.text = Graphics.NOTES[option]
	pass

# Sets the window size from the picker.
func _on_size(index: int) -> void:
	var offered: Array[Vector2i] = Settings.offered_sizes()
	if index >= 0 and index < offered.size():
		Settings.set_window_size(offered[index])
	pass
