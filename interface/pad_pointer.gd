class_name PadPointer
extends Node

# The right stick as a mouse, whenever an interface shows the pointer: pushing it moves the
# pointer, faster the further it is pushed, and pressing it in (R3) clicks where it stands, so a
# controller reaches what only the mouse can (a pin on the map, a card under the pointer). Out in
# the world the pointer is hidden and the stick turns the camera, so nothing here acts. The click
# it makes is marked as emulated, so it never makes the game name its keys for the keyboard.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const DEAD_ZONE: float = 0.2
const SPEED: float = 1200.0
const CURVE: float = 2.0
const CLICK: JoyButton = JOY_BUTTON_RIGHT_STICK

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs while the game is paused too, as the menus do.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pass

# Moves the pointer by the right stick while the pointer is shown.
func _process(delta: float) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return
	var push: Vector2 = _push()
	if push == Vector2.ZERO:
		return
	var view: Viewport = get_viewport()
	var at: Vector2 = view.get_mouse_position() + push * SPEED * delta
	view.warp_mouse(at.clamp(Vector2.ZERO, view.get_visible_rect().size))
	pass

# The stick pressed in clicks where the pointer stands, while the pointer is shown; the press goes
# on to whoever else listens, so the game still knows a controller is in hand.
func _input(event: InputEvent) -> void:
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button == null or button.button_index != CLICK \
			or Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		return
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.device = InputEvent.DEVICE_ID_EMULATION
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = button.pressed
	click.button_mask = MOUSE_BUTTON_MASK_LEFT if button.pressed else 0
	click.position = get_viewport().get_mouse_position()
	click.global_position = click.position
	Input.parse_input_event(click)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How far the right stick of any controller is pushed, past its dead zone and eased so a small
# push moves the pointer finely.
func _push() -> Vector2:
	for pad: int in Input.get_connected_joypads():
		var raw: Vector2 = Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X),
				Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		var reach: float = raw.length()
		if reach > DEAD_ZONE:
			var eased: float = pow((minf(reach, 1.0) - DEAD_ZONE) / (1.0 - DEAD_ZONE), CURVE)
			return raw / reach * eased
	return Vector2.ZERO
