class_name AccessPage
extends SettingsPage

# Accessibility: the language the game speaks; the whole screen corrected for a colour vision
# deficiency (Settings.Vision) at a strength; and the switches for motion and moving: screen
# shake, hit stop, the menus arriving at once with the sky behind them held still, running kept
# up after a dash, the camera turning or tilting the other way, and the world's HUD kept on the
# screen all the while.
# The control under the pointer or the focus has what it does written under the page.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NOTES: Dictionary[StringName, String] = {
	&"language": "The language the game speaks.",
	&"vision": "Corrects the whole screen, so colours a kind of colour blindness runs together stay"
			+ " apart.",
	&"strength": "How strongly the screen is corrected.",
	&"screen_shake": "The camera shakes when the leader takes a blow.",
	&"hit_stop": "Time all but stops for a moment as a blow lands.",
	&"reduce_motion": "Menus arrive at once, and the sky behind them stands still.",
	&"keep_running": "After a dash, keep running until you stop walking, without holding the"
			+ " button.",
	&"invert_turn": "Pushing right turns the camera left.",
	&"invert_tilt": "Pushing up tilts the camera down.",
	&"hud_always": "The party, the spells and the Sora stay on the screen, where they would "
			+ "show only in a fight or as they change.",
}

# -------------------------------------------------------------------------------------------------

@onready var language: OptionButton = %Language
@onready var vision: OptionButton = %Vision
@onready var strength: HSlider = %Strength
@onready var share: Label = %Share
@onready var note: Label = %Note
@onready var switches: Dictionary[StringName, CheckButton] = {
	&"screen_shake": %Shake, &"hit_stop": %Stop, &"reduce_motion": %Calm,
	&"keep_running": %Running, &"invert_turn": %Turn, &"invert_tilt": %Tilt,
	&"hud_always": %Hud,
}

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires every control to its setting and to its note, chains them top to bottom, and repaints
# whenever a setting changes.
func _ready() -> void:
	language.item_selected.connect(func(index: int) -> void:
			Settings.set_language(Settings.languages()[index]))
	for index: int in range(Settings.VISIONS.size()):
		vision.add_item(Settings.VISIONS[index], index)
	vision.item_selected.connect(func(index: int) -> void: Settings.set_colour_vision(index))
	strength.value_changed.connect(func(level: float) -> void:
			Settings.set_vision_strength(level))
	_explain(language, &"language")
	_explain(vision, &"vision")
	_explain(strength, &"strength")
	var chain: Array[Control] = [language, vision, strength]
	for setting: StringName in switches:
		var pip: CheckButton = switches[setting]
		pip.toggled.connect(func(on: bool) -> void: Settings.set_switch(setting, on))
		_explain(pip, setting)
		chain.append(pip)
	for index: int in range(chain.size()):
		var above: Control = chain[maxi(index - 1, 0)]
		var below: Control = chain[mini(index + 1, chain.size() - 1)]
		chain[index].focus_neighbor_top = chain[index].get_path_to(above)
		chain[index].focus_neighbor_bottom = chain[index].get_path_to(below)
	Settings.changed.connect(repaint)
	pass

# Puts every control where the stored settings are; the strength only moves while the screen is
# corrected at all.
func repaint() -> void:
	language.clear()
	var codes: PackedStringArray = Settings.languages()
	for index: int in range(codes.size()):
		language.add_item(Settings.language_name(codes[index]), index)
	language.select(maxi(codes.find(Settings.language), 0))
	vision.select(Settings.colour_vision)
	strength.set_value_no_signal(Settings.vision_strength)
	strength.editable = Settings.colour_vision != Settings.Vision.TYPICAL
	share.text = "%d%%" % roundi(Settings.vision_strength * 100.0)
	for setting: StringName in switches:
		switches[setting].set_pressed_no_signal(bool(Settings.get(setting)))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Writes what a control does under the page while it holds the focus or the pointer.
func _explain(part: Control, setting: StringName) -> void:
	var say: Callable = func() -> void: note.text = tr(NOTES[setting])
	part.focus_entered.connect(say)
	part.mouse_entered.connect(say)
	pass
