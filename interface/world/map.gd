class_name WorldMap
extends Control

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal marked(at: Vector2)
signal cleared(index: int)

# -------------------------------------------------------------------------------------------------

const SHEET: Texture2D = preload("res://assets/textures/placeholder/world_map.png")
const EDGE_TINT: Color = Palette.MUTED
const BACK_TINT: Color = Palette.PANEL
const PIN_TINT: Color = Palette.GOLD
const PIN_WIDE: float = 6.0
const PIN_GRAB: float = 14.0
const NAME_SIZE: int = 13
const NAME_LIFT: float = 6.0

# -------------------------------------------------------------------------------------------------

@export var turn: float = 45.0
@export var span: float = 2200.0
@export var sheet_middle: Vector2 = Vector2(-428.0, 392.0)
@export var follow: bool = false
@export var view_span: float = 160.0
@export var pinning: bool = false
@export var naming: bool = true

var marks: Array[MapMark] = []
var pins: Array[Vector2] = []
var middle: Vector2 = Vector2.ZERO

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a fresh set of marks and pins, and the spot the map follows, and redraws.
func show_marks(roll: Array[MapMark], stuck: Array[Vector2], centre: Vector2 = Vector2.ZERO) \
		-> void:
	marks = roll
	pins = stuck
	middle = centre
	queue_redraw()
	pass

# Where a world position falls on the map: on the whole sheet, or, while following, on the
# stretch of it round the spot at the middle.
func to_pixels(at: Vector2) -> Vector2:
	var share: Vector2 = (at - _origin()).rotated(deg_to_rad(turn)) / _shown() + Vector2(0.5, 0.5)
	return Vector2(share.x * size.x, share.y * size.y)

# The world position a point on the map stands for.
func place_of(spot: Vector2) -> Vector2:
	var share: Vector2 = Vector2(spot.x / maxf(size.x, 1.0), spot.y / maxf(size.y, 1.0))
	return ((share - Vector2(0.5, 0.5)) * _shown()).rotated(-deg_to_rad(turn)) + _origin()

# The index of the pin under a point, or -1.
func near_pin(spot: Vector2) -> int:
	for index: int in range(pins.size()):
		if to_pixels(pins[index]).distance_to(spot) <= PIN_GRAB:
			return index
	return -1

# =================================================================================================
# HOOKS
# =================================================================================================

# Paints the aerial sheet, or the stretch of it round the spot it follows, every mark as a dot
# with its name, and every pin.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACK_TINT)
	var whole: Vector2 = SHEET.get_size()
	var seen: Vector2 = whole * _shown() / span
	var from: Vector2 = ((_origin() - sheet_middle).rotated(deg_to_rad(turn)) / span
			+ Vector2(0.5, 0.5)) * whole - seen * 0.5
	draw_texture_rect_region(SHEET, Rect2(Vector2.ZERO, size), Rect2(from, seen))
	draw_rect(Rect2(Vector2.ZERO, size), EDGE_TINT, false, 2.0)
	var letters: Font = ThemeDB.fallback_font
	for pin: Vector2 in pins:
		var spot: Vector2 = to_pixels(pin)
		draw_line(spot - Vector2(PIN_WIDE, PIN_WIDE), spot + Vector2(PIN_WIDE, PIN_WIDE),
				PIN_TINT, 2.0)
		draw_line(spot - Vector2(PIN_WIDE, -PIN_WIDE), spot + Vector2(PIN_WIDE, -PIN_WIDE),
				PIN_TINT, 2.0)
	for one: MapMark in marks:
		var spot: Vector2 = to_pixels(one.at)
		draw_circle(spot, one.wide, one.tint)
		draw_arc(spot, one.wide + 1.0, 0.0, TAU, 16, BACK_TINT, 1.0)
		if naming and not one.called.is_empty():
			draw_string(letters, spot + Vector2(one.wide + 4.0, NAME_LIFT), one.called,
					HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE, one.tint)
	pass

# Clicking the sands sets a pin; clicking a pin lifts it.
func _gui_input(event: InputEvent) -> void:
	if not pinning:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var held: int = near_pin(click.position)
	if held >= 0:
		cleared.emit(held)
	else:
		marked.emit(place_of(click.position))
	accept_event()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The world spot at the map's middle: the one it follows, or the sheet's own middle (the middle of
# the continent it shows, not the tower).
func _origin() -> Vector2:
	return middle if follow else sheet_middle

# How many metres across the map shows.
func _shown() -> float:
	return view_span if follow else span
