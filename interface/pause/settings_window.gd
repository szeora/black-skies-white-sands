class_name SettingsWindow
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()

# -------------------------------------------------------------------------------------------------

@onready var strip: TabStrip = %Strip
@onready var hint: Label = %Hint
@onready var shut: Button = %Shut

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the window and refreshes whichever page is up, naming the keys that turn its tabs.
func open() -> void:
	show()
	hint.text = SystemTab.tab_hint()
	_on_turned(strip.current())
	pass

# Turns its strip one page along.
func cycle(step: int) -> void:
	strip.cycle(step)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the close button and the strip, then starts hidden.
func _ready() -> void:
	shut.pressed.connect(func() -> void: closed.emit())
	AudioManager.give_sound(shut, &"back")
	strip.turned.connect(_on_turned)
	strip.gather()
	Settings.device_changed.connect(func(_pad: bool) -> void: hint.text = SystemTab.tab_hint())
	hide()
	pass

# Steps between the page and its tab row before the focus moves on its own (TabStrip.steer()).
func _input(event: InputEvent) -> void:
	if visible and strip.steer(event):
		get_viewport().set_input_as_handled()
	pass

# The shoulder buttons turn its pages while it is open.
func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"focus_right"):
		cycle(1)
	elif event.is_action_pressed(&"focus_left"):
		cycle(-1)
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
