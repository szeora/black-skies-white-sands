class_name WorldMap
extends Control

# One pre-rendered aerial sheet of the continent (world_map.png) with marks painted over it from
# world coordinates. The sheet was taken looking along `sheet_turn`; the map shows it turned to
# `turn`, so the corner map (`follow`, `circular`) can turn with the camera and keep up on the map
# the way the camera looks. The pause menu's map (`pinning`) shows the whole sheet, zooms in and
# out round the pointer, and is dragged about like an image program's hand tool; in marker mode
# (`marking`), a click that does not drag sets or lifts a pin. The sheet is drawn as a polygon
# (a circle or the control's rectangle) whose corners carry the sheet's coordinates, so turning,
# zooming and panning are one mapping. On the corner map a pin out of view stands on the compass
# ring at its bearing, as Elden Ring's compass shows a marker.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal marked(at: Vector2)
signal cleared(index: int)

# -------------------------------------------------------------------------------------------------

const SHEET: Texture2D = preload("res://assets/textures/placeholder/world_map.png")
const EDGE_TINT: Color = Palette.DUSK
const BACK_TINT: Color = Palette.NIGHT
const PIN_TINT: Color = Palette.BEACON
const PIN_WIDE: float = 6.0
const RING_PIN: float = 6.0
const PIN_GRAB: float = 14.0
const NAME_SIZE: int = 13
const NAME_LIFT: float = 6.0
const NAME_OUTLINE: int = 4
const NAME_INK: Color = Palette.INK
const SEA_STEP: int = 16
const ROUND_POINTS: int = 72
const ZOOM_MOST: float = 12.0
const ZOOM_STEP: float = 1.25
const DRAG_FROM: float = 4.0
const PAN_GESTURE: float = 12.0
const BEZEL_WIDE: float = 22.0
const BEZEL_TINT: Color = Palette.NIGHT
const RIM_TINT: Color = Palette.MOON
const TICK_TINT: Color = Palette.STONE
const TICKS: int = 24
const TICKS_A_POINT: int = 6
const CARDINALS: Array[String] = ["N", "E", "S", "W"]
const CARDINAL_SIZE: int = 15
const NORTH_TINT: Color = Palette.MOON
const CARDINAL_TINT: Color = Palette.DUSK

# -------------------------------------------------------------------------------------------------

@export var sheet_turn: float = 0.0
@export var span: float = 3456.0
@export var sheet_middle: Vector2 = Vector2(-512.0, -144.0)
@export var follow: bool = false
@export var view_span: float = 400.0
@export var circular: bool = false
@export var pinning: bool = false
@export var naming: bool = true

static var _sea_tint: Color = Color.TRANSPARENT

var marking: bool = false

var marks: Array[MapMark] = []
var pins: Array[Vector2] = []
var middle: Vector2 = Vector2.ZERO
var turn: float = 45.0
var zoom: float = 1.0
var centre: Vector2 = Vector2.ZERO

var _pressed_at: Vector2 = Vector2.INF
var _panned: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a fresh set of marks and pins, and the spot the map follows, and redraws.
func show_marks(roll: Array[MapMark], stuck: Array[Vector2], centre_at: Vector2 = Vector2.ZERO) \
		-> void:
	marks = roll
	pins = stuck
	middle = centre_at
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

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts on the whole sheet, turned the way it was taken, with the sheet's mipmaps used when it is
# drawn smaller than it is.
func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	reset_view()
	pass

# Paints the sheet inside the map's outline, every mark as a dot with its name, and every pin.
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
	if not circular:
		draw_rect(Rect2(Vector2.ZERO, size), EDGE_TINT, false, 2.0)
	var letters: Font = get_theme_font(&"font", &"Tag")
	for pin: Vector2 in pins:
		var spot: Vector2 = to_pixels(pin)
		if not _inside(spot, PIN_WIDE) or (circular and _on_ring(spot)):
			continue
		draw_line(spot - Vector2(PIN_WIDE, PIN_WIDE), spot + Vector2(PIN_WIDE, PIN_WIDE),
				PIN_TINT, 2.0)
		draw_line(spot - Vector2(PIN_WIDE, -PIN_WIDE), spot + Vector2(PIN_WIDE, -PIN_WIDE),
				PIN_TINT, 2.0)
	for one: MapMark in marks:
		var spot: Vector2 = to_pixels(one.at)
		if not _inside(spot, one.wide):
			continue
		if one.heading != Vector2.ZERO:
			_draw_arrow(spot, one.heading.rotated(deg_to_rad(turn)), one.wide, one.tint)
		else:
			draw_circle(spot, one.wide, one.tint)
			draw_arc(spot, one.wide + 1.0, 0.0, TAU, 16, BACK_TINT, 1.0)
		if naming and not one.called.is_empty():
			var at: Vector2 = spot + Vector2(one.wide + 4.0, NAME_LIFT)
			draw_string_outline(letters, at, one.called, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
					NAME_SIZE, NAME_OUTLINE, NAME_INK)
			draw_string(letters, at, one.called, HORIZONTAL_ALIGNMENT_LEFT, -1.0, NAME_SIZE,
					one.tint)
	if circular:
		_draw_bezel()
	pass

# The corner map's bezel, a compass ring round the sheet: a dark band edged in moonlight inside,
# ticks round it, the four cardinal points on it, north the brightest, turning as the map does,
# and every pin out of view on it at its bearing.
func _draw_bezel() -> void:
	var middle_at: Vector2 = size * 0.5
	var outer: float = _radius()
	var band: float = outer - BEZEL_WIDE * 0.5
	draw_arc(middle_at, band, 0.0, TAU, ROUND_POINTS, BEZEL_TINT, BEZEL_WIDE, true)
	draw_arc(middle_at, outer - BEZEL_WIDE, 0.0, TAU, ROUND_POINTS, RIM_TINT, 2.0, true)
	draw_arc(middle_at, outer - 0.5, 0.0, TAU, ROUND_POINTS, TICK_TINT, 1.0, true)
	for step: int in range(TICKS):
		if step % TICKS_A_POINT == 0:
			continue
		var way: Vector2 = Vector2.UP.rotated(TAU * float(step) / TICKS + deg_to_rad(turn))
		draw_line(middle_at + way * (band - 3.0), middle_at + way * (band + 3.0), TICK_TINT, 1.0,
				true)
	var face: Font = get_theme_font(&"font", &"Tag")
	for index: int in range(CARDINALS.size()):
		var way: Vector2 = Vector2.UP.rotated(TAU * 0.25 * float(index) + deg_to_rad(turn))
		var word: String = CARDINALS[index]
		var wide: Vector2 = face.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				CARDINAL_SIZE)
		var spot: Vector2 = middle_at + way * band + Vector2(-wide.x * 0.5,
				(face.get_ascent(CARDINAL_SIZE) - face.get_descent(CARDINAL_SIZE)) * 0.5)
		draw_string(face, spot, word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, CARDINAL_SIZE,
				NORTH_TINT if index == 0 else CARDINAL_TINT)
	for pin: Vector2 in pins:
		var off: Vector2 = to_pixels(pin) - middle_at
		if _on_ring(middle_at + off):
			_draw_ring_pin(middle_at + off.normalized() * band)
	pass

# Whether a point of the corner map lies under its compass ring or beyond, where a pin is shown on
# the ring instead.
func _on_ring(spot: Vector2) -> bool:
	return spot.distance_to(size * 0.5) > _radius() - BEZEL_WIDE - PIN_WIDE

# A pin on the compass ring: a diamond in the pins' colour, edged so it reads on the dark band.
func _draw_ring_pin(spot: Vector2) -> void:
	var points: PackedVector2Array = PackedVector2Array([spot + Vector2.UP * RING_PIN,
			spot + Vector2.RIGHT * RING_PIN, spot + Vector2.DOWN * RING_PIN,
			spot + Vector2.LEFT * RING_PIN])
	draw_colored_polygon(points, PIN_TINT)
	var edge: PackedVector2Array = points.duplicate()
	edge.append(points[0])
	draw_polyline(edge, BACK_TINT, 1.0, true)
	pass

# A mark drawn as an arrow pointing along a way on the map, edged so it reads on any ground.
func _draw_arrow(spot: Vector2, way: Vector2, wide: float, tint: Color) -> void:
	var side: Vector2 = way.orthogonal()
	var points: PackedVector2Array = PackedVector2Array([spot + way * (wide + 4.0),
			spot - way * wide + side * wide, spot - way * wide * 0.4,
			spot - way * wide - side * wide])
	draw_colored_polygon(points, tint)
	var edge: PackedVector2Array = points.duplicate()
	edge.append(points[0])
	draw_polyline(edge, BACK_TINT, 1.0, true)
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

# The map's outline in its own pixels: a circle when circular, else the whole rectangle.
func _outline() -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if not circular:
		points.append_array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)])
		return points
	for index: int in range(ROUND_POINTS):
		points.append(size * 0.5 + Vector2.from_angle(TAU * index / ROUND_POINTS) * _radius())
	return points

# Whether a point of the map, and a margin round it, lies inside the outline.
func _inside(spot: Vector2, margin: float) -> bool:
	if circular:
		return spot.distance_to(size * 0.5) <= _radius() - margin
	return Rect2(Vector2.ZERO, size).grow(-margin).has_point(spot)

# The radius of a circular map.
func _radius() -> float:
	return minf(size.x, size.y) * 0.5

# Where a world position falls on the sheet, 0 to 1 each way.
func _sheet_share(at: Vector2) -> Vector2:
	return (at - sheet_middle).rotated(deg_to_rad(sheet_turn)) / span + Vector2(0.5, 0.5)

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
		var at: Vector2 = ((share - Vector2(0.5, 0.5)) * span).rotated(-deg_to_rad(sheet_turn)) \
				+ sheet_middle
		corners.append(to_pixels(at))
	return corners

# Holds the pause map's middle on the sheet, so a drag never loses it.
func _keep_on_sheet() -> void:
	var share: Vector2 = _sheet_share(centre).clamp(Vector2.ZERO, Vector2.ONE)
	centre = ((share - Vector2(0.5, 0.5)) * span).rotated(-deg_to_rad(sheet_turn)) + sheet_middle
	pass

# The world spot at the map's middle: the one it follows, or the pause map's own middle.
func _origin() -> Vector2:
	return middle if follow else centre

# How many metres across the map shows.
func _shown() -> float:
	return view_span if follow else span / zoom

# Pixels a metre, alike both ways.
func _scale() -> float:
	return minf(size.x, size.y) / maxf(_shown(), 0.01)
