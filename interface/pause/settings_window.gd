class_name SettingsWindow
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()

# -------------------------------------------------------------------------------------------------

@onready var strip: TabStrip = %Strip
@onready var shut: Button = %Shut

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the window and refreshes whichever page is up.
func open() -> void:
	show()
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
	hide()
	pass

# The focus keys turn its pages while it is open.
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

# Repaints a page and puts focus on it when the strip turns to it.
func _on_turned(page: MenuTab) -> void:
	if page == null:
		return
	page.refresh(null)
	page.take_focus()
	pass
