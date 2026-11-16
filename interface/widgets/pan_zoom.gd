class_name PanZoom
extends RefCounted

# The hand a chart is looked over with (the pause map's sheet, the tree of skills): how far in
# it is zoomed, what point of the chart stands at the middle of its view and how it is turned,
# as the one mapping between the chart's own coordinates and the pixels of the control that
# draws it. It zooms round a point, keeping what is under it where it is, slides by a number
# of pixels as an image program's hand tool does, and reads the pointer for both (`take()`):
# the wheel and a pinch zoom, a drag or a two-finger swipe slides, and a left click that
# never dragged is said (`clicked`). Whoever owns it says how many pixels one unit of the
# chart takes zoomed all the way out (`fit`) and where on its control the view's middle
# stands (`middle`), and holds the view to its chart when it moves (`moved`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal moved
signal clicked(spot: Vector2)

# -------------------------------------------------------------------------------------------------

const WHEEL_STEP: float = 1.25
const DRAG_FROM: float = 4.0
const PAN_GESTURE: float = 12.0

# -------------------------------------------------------------------------------------------------

var zoom: float = 1.0
var least: float = 1.0
var most: float = 12.0
var centre: Vector2 = Vector2.ZERO
var turn: float = 0.0
var fit: float = 1.0
var middle: Vector2 = Vector2.ZERO

var _pressed_at: Vector2 = Vector2.INF
var _dragged: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Where a point of the chart falls on its control.
func to_pixels(at: Vector2) -> Vector2:
	return middle + (at - centre).rotated(deg_to_rad(turn)) * scale()

# The point of the chart a point of its control stands for.
func place_of(spot: Vector2) -> Vector2:
	return ((spot - middle) / scale()).rotated(-deg_to_rad(turn)) + centre

# Pixels to one unit of the chart, as it is zoomed now.
func scale() -> float:
	return maxf(fit * zoom, 0.000001)

# Zooms by a factor round a point of the control, keeping what is under it where it is.
func zoom_at(spot: Vector2, factor: float) -> void:
	var held: Vector2 = place_of(spot)
	zoom = clampf(zoom * factor, least, most)
	centre += held - place_of(spot)
	moved.emit()
	pass

# Slides the chart by a number of pixels, as the hand tool drags it.
func pan_by(pixels: Vector2) -> void:
	centre -= (pixels / scale()).rotated(-deg_to_rad(turn))
	moved.emit()
	pass

# Centres the chart on a point of it, zoomed in at least so far.
func centre_on(at: Vector2, zoomed: float = 1.0) -> void:
	zoom = clampf(maxf(zoom, zoomed), least, most)
	centre = at
	moved.emit()
	pass

# Shows the whole chart again, a point of it at the middle.
func show_whole(at: Vector2) -> void:
	zoom = least
	centre = at
	moved.emit()
	pass

# Reads one event of the pointer over the chart's control, and says whether it was the
# hand's: the wheel and a pinch zoom round the pointer, a drag with any button (or a
# two-finger swipe) slides the chart under a dragging cursor, and a left release that never
# dragged is a click.
func take(event: InputEvent, on: Control) -> bool:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null:
		_on_button(click, on)
		return true
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		if motion.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE
				| MOUSE_BUTTON_MASK_RIGHT) == 0:
			return false
		if _dragged or motion.position.distance_to(_pressed_at) > DRAG_FROM:
			_dragged = true
			on.mouse_default_cursor_shape = Control.CURSOR_DRAG
			pan_by(motion.relative)
		return true
	var pinch: InputEventMagnifyGesture = event as InputEventMagnifyGesture
	if pinch != null:
		zoom_at(pinch.position, pinch.factor)
		return true
	var swipe: InputEventPanGesture = event as InputEventPanGesture
	if swipe != null:
		pan_by(-swipe.delta * PAN_GESTURE)
		return true
	return false

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One press or release of a mouse button: the wheel zooms (its release is nothing), a press
# starts a possible drag, and a left release that never dragged is a click.
func _on_button(click: InputEventMouseButton, on: Control) -> void:
	if click.pressed:
		match click.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoom_at(click.position, WHEEL_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom_at(click.position, 1.0 / WHEEL_STEP)
			_:
				_pressed_at = click.position
				_dragged = false
		return
	if click.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN,
			MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
		return
	var plain: bool = click.button_index == MOUSE_BUTTON_LEFT and not _dragged \
			and _pressed_at != Vector2.INF
	_pressed_at = Vector2.INF
	_dragged = false
	on.mouse_default_cursor_shape = Control.CURSOR_ARROW
	if plain:
		clicked.emit(click.position)
	pass
