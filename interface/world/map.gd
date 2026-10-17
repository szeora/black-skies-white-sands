class_name WorldMap
extends Control

# One baked aerial sheet of the continent (gaea/baked/map.png) with marks painted over it from
# world coordinates: the pause menu's map, the only one there is (the corner map over the world
# was let go, Roberto, October 2026: the continent is too large for it to say much, and the map
# is a key away). The sheet was taken looking along `sheet_turn` and is shown turned to `turn`.
# With `pinning` it zooms in and out round the pointer and is dragged about like an image
# program's hand tool; in marker mode (`marking`), a click that does not drag sets or lifts a
# pin. The sheet is drawn as a polygon (the control's rectangle) whose corners carry the sheet's
# coordinates, so turning, zooming and panning are one mapping.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal marked(at: Vector2)
signal cleared(index: int)

# -------------------------------------------------------------------------------------------------

const SHEET: Texture2D = preload("res://world/terrain/gaea/baked/map.png")
const EDGE_TINT: Color = Palette.DUSK
const BACK_TINT: Color = Palette.NIGHT
const PIN_TINT: Color = Palette.BEACON
const PIN_WIDE: float = 6.0
const PIN_GRAB: float = 14.0
const ARROW_LENGTH: float = 2.2
const ARROW_NOTCH: float = 0.35
const STAR_REACH: float = 3.4
const OUTLINE: float = 2.0
const SEA_STEP: int = 16
const ZOOM_MOST: float = 12.0
const ZOOM_STEP: float = 1.25
const DRAG_FROM: float = 4.0
const PAN_GESTURE: float = 12.0

# -------------------------------------------------------------------------------------------------

@export var sheet_turn: float = 0.0
@export var sheet_size: Vector2 = Vector2(4608.0, 10240.0)
@export var sheet_middle: Vector2 = Vector2(0.0, 3072.0)
@export var pinning: bool = false

static var _sea_tint: Color = Color.TRANSPARENT

var marking: bool = false

var marks: Array[MapMark] = []
var pins: Array[Vector2] = []
var turn: float = 45.0
var zoom: float = 1.0
var centre: Vector2 = Vector2.ZERO

var _pressed_at: Vector2 = Vector2.INF
var _panned: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a fresh set of marks and pins, and redraws.
func show_marks(roll: Array[MapMark], stuck: Array[Vector2]) -> void:
	marks = roll
	pins = stuck
	queue_redraw()
	pass

# Where a world position falls on the map.
func to_pixels(at: Vector2) -> Vector2:
	return size * 0.5 + (at - _origin()).rotated(deg_to_rad(turn)) * _scale()

# The world position a point on the map stands for.
func place_of(spot: Vector2) -> Vector2:
	return ((spot - size * 0.5) / _scale()).rotated(-deg_to_rad(turn)) + _origin()

# The index of the pin under a point, or -1.
func near_pin(spot: Vector2) -> int:
	for index: int in range(pins.size()):
		if to_pixels(pins[index]).distance_to(spot) <= PIN_GRAB:
			return index
	return -1

# Zooms by a factor round a point of the map, keeping the spot under it where it is; the whole
# sheet is the widest it goes.
func zoom_at(spot: Vector2, factor: float) -> void:
	var held: Vector2 = place_of(spot)
	zoom = clampf(zoom * factor, 1.0, ZOOM_MOST)
	centre += held - place_of(spot)
	_keep_on_sheet()
	queue_redraw()
	pass

# Slides the map by a number of pixels, as the hand tool drags it.
func pan_by(pixels: Vector2) -> void:
	centre -= (pixels / _scale()).rotated(-deg_to_rad(turn))
	_keep_on_sheet()
	queue_redraw()
	pass

# Sets a pin at a point of the map, or lifts the pin under it.
func mark_at(spot: Vector2) -> void:
	var held: int = near_pin(spot)
	if held >= 0:
		cleared.emit(held)
	else:
		marked.emit(place_of(spot))
	pass

# Shows the whole sheet again, turned the way it was taken.
func reset_view() -> void:
	zoom = 1.0
	centre = sheet_middle
	turn = sheet_turn
	queue_redraw()
	pass

# The outline a mark is drawn in at a point of the map, or nothing for a plain dot: an arrow
# whose tip points the way the mark faces across the world, turned as the sheet is, with a notch
# in its tail; or a four-pointed star.
func mark_outline(one: MapMark, spot: Vector2) -> PackedVector2Array:
	match one.shape:
		MapMark.Mark.ARROW:
			var ahead: Vector2 = one.way().rotated(deg_to_rad(turn)) * one.wide
			var aside: Vector2 = Vector2(-ahead.y, ahead.x)
			return PackedVector2Array([spot + ahead * ARROW_LENGTH, spot - ahead + aside * 1.2,
					spot - ahead * ARROW_NOTCH, spot - ahead - aside * 1.2])
		MapMark.Mark.STAR:
			return Widgets.star_points(spot, one.wide * STAR_REACH)
	return PackedVector2Array()

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts on the whole sheet, turned the way it was taken, with the sheet's mipmaps used when it is
# drawn smaller than it is.
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reset_view()
	pass

# Paints the sheet inside the map's outline, every mark in its shape, and every pin.
func _draw() -> void:
	var outline: PackedVector2Array = _outline()
	draw_colored_polygon(outline, _sea())
	for piece: PackedVector2Array in Geometry2D.intersect_polygons(outline, _sheet_outline()):
		var sheet: PackedVector2Array = PackedVector2Array()
		var tints: PackedColorArray = PackedColorArray()
		for point: Vector2 in piece:
			sheet.append(_sheet_share(place_of(point)))
			tints.append(Color.WHITE)
		draw_polygon(piece, tints, sheet, SHEET)
	draw_rect(Rect2(Vector2.ZERO, size), EDGE_TINT, false, 2.0)
	for pin: Vector2 in pins:
		var spot: Vector2 = to_pixels(pin)
		if not _inside(spot, PIN_WIDE):
			continue
		draw_line(spot - Vector2(PIN_WIDE, PIN_WIDE), spot + Vector2(PIN_WIDE, PIN_WIDE),
				PIN_TINT, 2.0)
		draw_line(spot - Vector2(PIN_WIDE, -PIN_WIDE), spot + Vector2(PIN_WIDE, -PIN_WIDE),
				PIN_TINT, 2.0)
	for one: MapMark in marks:
		var spot: Vector2 = to_pixels(one.at)
		if not _inside(spot, one.wide * STAR_REACH):
			continue
		var shape: PackedVector2Array = mark_outline(one, spot)
		if shape.is_empty():
			draw_circle(spot, one.wide, one.tint)
			draw_arc(spot, one.wide + 1.0, 0.0, TAU, 16, BACK_TINT, 1.0)
			continue
		draw_colored_polygon(shape, one.tint)
		shape.append(shape[0])
		draw_polyline(shape, BACK_TINT, OUTLINE, true)
	pass

# The pause map's hand: the wheel and a pinch zoom round the pointer, a drag (or a two-finger
# swipe) slides the sheet, and a click that did not drag sets a pin or lifts the one under it.
func _gui_input(event: InputEvent) -> void:
	if not pinning:
		return
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click != null:
		_on_click(click)
		accept_event()
		return
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null and motion.button_mask & (MOUSE_BUTTON_MASK_LEFT
			| MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT) != 0:
		if _panned or motion.position.distance_to(_pressed_at) > DRAG_FROM:
			_panned = true
			mouse_default_cursor_shape = Control.CURSOR_DRAG
			pan_by(motion.relative)
		accept_event()
		return
	var pinch: InputEventMagnifyGesture = event as InputEventMagnifyGesture
	if pinch != null:
		zoom_at(pinch.position, pinch.factor)
		accept_event()
		return
	var swipe: InputEventPanGesture = event as InputEventPanGesture
	if swipe != null:
		pan_by(-swipe.delta * PAN_GESTURE)
		accept_event()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One press or release of a mouse button on the pause map: the wheel zooms, a press starts a
# possible drag, and a left release that never dragged, in marker mode, is a click on the sands
# or on a pin.
func _on_click(click: InputEventMouseButton) -> void:
	if click.pressed:
		match click.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				zoom_at(click.position, ZOOM_STEP)
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom_at(click.position, 1.0 / ZOOM_STEP)
			_:
				_pressed_at = click.position
				_panned = false
		return
	var clicked: bool = click.button_index == MOUSE_BUTTON_LEFT and not _panned \
			and _pressed_at != Vector2.INF
	_pressed_at = Vector2.INF
	_panned = false
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	if not clicked or not marking:
		return
	mark_at(click.position)
	pass

# The map's outline in its own pixels: the whole rectangle.
func _outline() -> PackedVector2Array:
	return PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])

# Whether a point of the map, and a margin round it, lies inside the outline.
func _inside(spot: Vector2, margin: float) -> bool:
	return Rect2(Vector2.ZERO, size).grow(-margin).has_point(spot)

# Where a world position falls on the sheet, 0 to 1 each way.
func _sheet_share(at: Vector2) -> Vector2:
	return (at - sheet_middle).rotated(deg_to_rad(sheet_turn)) / sheet_size + Vector2(0.5, 0.5)

# The sheet's own deep sea, read once as the mean of its edges, which the map is filled with past
# them so the two meet without a seam.
func _sea() -> Color:
	if _sea_tint.a > 0.0:
		return _sea_tint
	var image: Image = SHEET.get_image()
	if image == null or image.is_empty():
		return BACK_TINT
	if image.is_compressed():
		image.decompress()
	var last: Vector2i = image.get_size() - Vector2i.ONE
	var sum: Color = Color(0.0, 0.0, 0.0, 0.0)
	var count: int = 0
	for step: int in range(0, last.x, SEA_STEP):
		sum += image.get_pixel(step, 0) + image.get_pixel(step, last.y)
		count += 2
	for step: int in range(0, last.y, SEA_STEP):
		sum += image.get_pixel(0, step) + image.get_pixel(last.x, step)
		count += 2
	_sea_tint = sum / float(maxi(count, 1))
	_sea_tint.a = 1.0
	return _sea_tint

# Where the sheet itself lies on the map, its four corners in the map's pixels: the picture is
# drawn only inside them, so zoomed out past its edges it never smears its edge pixels across
# the dark round it.
func _sheet_outline() -> PackedVector2Array:
	var corners: PackedVector2Array = PackedVector2Array()
	for share: Vector2 in [Vector2.ZERO, Vector2(1.0, 0.0), Vector2.ONE, Vector2(0.0, 1.0)]:
		var at: Vector2 = ((share - Vector2(0.5, 0.5)) * sheet_size) \
				.rotated(-deg_to_rad(sheet_turn)) \
				+ sheet_middle
		corners.append(to_pixels(at))
	return corners

# Holds the pause map's middle on the sheet, so a drag never loses it.
func _keep_on_sheet() -> void:
	var share: Vector2 = _sheet_share(centre).clamp(Vector2.ZERO, Vector2.ONE)
	centre = ((share - Vector2(0.5, 0.5)) * sheet_size) \
			.rotated(-deg_to_rad(sheet_turn)) + sheet_middle
	pass

# The world spot at the map's middle.
func _origin() -> Vector2:
	return centre

# Pixels a metre, alike both ways.
func _scale() -> float:
	var angle: float = deg_to_rad(turn - sheet_turn)
	var across: float = absf(cos(angle)) * sheet_size.x + absf(sin(angle)) * sheet_size.y
	var down: float = absf(sin(angle)) * sheet_size.x + absf(cos(angle)) * sheet_size.y
	return minf(size.x / maxf(across, 0.01), size.y / maxf(down, 0.01)) * zoom
