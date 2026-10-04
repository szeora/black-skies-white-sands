class_name SettingsWindow
extends Control

# The settings as the title offers them: a whole page laid out the way the pause menu's System
# page is — its name at the top left, its pages (sound, graphics, controls, accessibility) along
# a centred tab row (TabStrip) over the one in hand, each in the settings' shared column — with
# the key that goes back named along the foot, on a button the pointer can press.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()

# -------------------------------------------------------------------------------------------------

@onready var strip: TabStrip = %Strip
@onready var hint: Label = %Hint
@onready var shut: PromptButton = %Shut

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the page on whichever of its pages is up, the focus on that page's tab, and names its
# keys.
func open() -> void:
	show()
	_name_keys()
	var page: MenuTab = strip.current()
	if page != null:
		page.refresh(null)
	var pip: Button = strip.current_pip()
	if pip != null:
		pip.grab_focus()
	pass

# Turns its strip one page along.
func cycle(step: int) -> void:
	strip.cycle(step)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the back button and the strip, then starts hidden.
func _ready() -> void:
	shut.pressed.connect(func() -> void: closed.emit())
	AudioManager.give_sound(shut, &"back")
	strip.turned.connect(_on_turned)
	strip.gather()
	Settings.device_changed.connect(func(_pad: bool) -> void: _name_keys())
	hide()
	pass

# Steps between the page and its tab row before the focus moves on its own (TabStrip.steer()).
func _input(event: InputEvent) -> void:
	if visible and strip.steer(event):
		get_viewport().set_input_as_handled()
	pass

# The shoulder buttons turn its pages while it is open, and back closes it.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"focus_right"):
		cycle(1)
	elif event.is_action_pressed(&"focus_left"):
		cycle(-1)
	elif event.is_action_pressed(&"cancel"):
		AudioManager.play_press(&"back")
		closed.emit()
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints a page when the strip turns to it, and puts focus on it unless the focus is moving
# along the tabs.
func _on_turned(page: MenuTab) -> void:
	if page == null:
		return
	page.refresh(null)
	if not strip.holds_focus():
		page.take_focus()
	pass

# Names the keys for the device in hand: what turns the tabs, and what goes back.
func _name_keys() -> void:
	hint.text = SystemTab.tab_hint()
	shut.say(Settings.hint_for(&"cancel"), tr("Back"))
	pass
