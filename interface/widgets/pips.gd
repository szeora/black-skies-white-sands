class_name Pips
extends Control

# A small count shown as shapes rather than a number, the way the class cards price an ability:
# Power as discs, Essence as stars and Guard as shields, so the pools differ by shape and not by
# colour alone.
# The ones still there are filled and the ones spent hollow. Its ink is the text colour of the
# ground it stands on (the sky's moonlight, the sand's ink), so it turns over with a card, unless
# it is given a tint of its own, which it darkens on a light ground (a card turned over onto the
# sand) so it still stands out there. The last few still there can be marked as about to be
# spent (show_spending()): they ease toward a flash colour and back, quickly — a dark red on the
# sand, the sky's moonlight on the sky — for as long as they are marked.
#
# Stood in rows of so many (`per_row`), it may fill from the foot (`upward`: a column of one a
# row is a gauge that rises), and over the world itself, where no ground of its own stands under
# it, each shape is `outlined` in the night's ink so it reads on sand and sky alike.
#
# Given a room to keep to (`fit_wide`), it never asks for more: a count too long for it is drawn
# at the next smaller size (`SIDES`), and one too long at the smallest becomes a single shape and
# a figure, "9 / 12", with what is about to be spent after it. Whatever holds it then keeps its
# size however large the pool grows.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Look { DISC, STAR, SHIELD }

# -------------------------------------------------------------------------------------------------

const SIDES: Array[float] = [12.0, 10.0, 8.0]
const GAPS: Array[float] = [4.0, 3.0, 2.0]
const RING: float = 2.0
const HOLLOW_ALPHA: float = 0.6
const FLASH_PERIOD: float = 0.75
const FLASH_REACH: float = 0.75
const LIGHT_DARKEN: float = 0.35
const LIGHT_FLASH: Color = Color(0.55, 0.1, 0.12)
const FIGURE_STYLE: StringName = &"Tally"
const FIGURE_GAP: float = 6.0
const SHIELD_SHOULDER: float = 0.15
const PARTIAL_LEAST: float = 0.2
const PARTIAL_MOST: float = 0.75
const OUTLINE: float = 3.0

# -------------------------------------------------------------------------------------------------

@export var look: Look = Look.DISC
@export var tint: Color = Color.TRANSPARENT
@export var per_row: int = 0
@export var upward: bool = false
@export var outlined: bool = false
@export var fit_wide: float = 0.0

var total: int = 0
var filled: int = 0
var spending: int = 0
var partial: float = 0.0

var _clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Shows a count of shapes, the first so many of them filled.
func show_count(whole: int, left: int) -> void:
	total = maxi(whole, 0)
	filled = clampi(left, 0, total)
	visible = total > 0
	update_minimum_size()
	queue_redraw()
	pass

# Shows the first shape not yet there as partly refilled, by a share from none to all of it: a
# smaller one of its kind growing inside it.
func show_partial(share: float) -> void:
	if is_equal_approx(share, partial):
		return
	partial = clampf(share, 0.0, 1.0)
	queue_redraw()
	pass

# Marks the last so many of the shapes still there as about to be spent, flashing them; none
# stops it.
func show_spending(count: int) -> void:
	var wanted: int = maxi(count, 0)
	if wanted == spending:
		return
	spending = wanted
	_clock = 0.0
	set_process(spending > 0)
	queue_redraw()
	pass

# Whether the count is too long for its room at any size, and so is written as a figure.
func figured() -> bool:
	return _step() < 0

# How wide a count of shapes is in one row at the largest size, which is what it asks for when
# it has the room.
static func wide_of(count: int) -> float:
	return count * SIDES[0] + maxi(count - 1, 0) * GAPS[0]

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through to whatever the count stands on, and stays still until something is
# about to be spent.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	pass

# Keeps the shapes about to be spent flashing.
func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, FLASH_PERIOD)
	queue_redraw()
	pass

# As wide as its shapes in a row, or in rows of `per_row`, at the size that fits its room; the
# whole of its room once it is written as a figure, so what stands beside it never shifts.
func _get_minimum_size() -> Vector2:
	var step: int = _step()
	if step < 0:
		var face: Font = get_theme_font(&"font", FIGURE_STYLE)
		var points: int = get_theme_font_size(&"font_size", FIGURE_STYLE)
		return Vector2(fit_wide, maxf(SIDES[0], face.get_height(points)))
	var across: int = _across()
	var rows: int = _rows()
	return Vector2(across * SIDES[step] + maxi(across - 1, 0) * GAPS[step],
			rows * SIDES[step] + maxi(rows - 1, 0) * GAPS[step])

# Redraws in the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws every shape, filled or hollow, centred in whatever room it was given, its tint darkened on
# a light ground, those about to be spent eased toward the flash colour on the flash's clock; or
# the figure, when the count is too long for shapes.
func _draw() -> void:
	var ground_ink: Color = get_theme_color(&"font_color", &"Label")
	var light_ground: bool = ground_ink.get_luminance() < 0.5
	var base: Color = ground_ink
	if tint.a > 0.0:
		base = tint.darkened(LIGHT_DARKEN) if light_ground else tint
	var glow: float = (0.5 - 0.5 * cos(TAU * _clock / FLASH_PERIOD)) * FLASH_REACH
	var flash: Color = LIGHT_FLASH if light_ground else ground_ink
	var flashed: Color = base.lerp(Color(flash, base.a), glow)
	var step: int = _step()
	if step < 0:
		_draw_figure(ground_ink, base, flashed)
		return
	var side: float = SIDES[step]
	var start: Vector2 = ((size - get_combined_minimum_size()) * 0.5).floor()
	for index: int in range(total):
		var column: int = index if per_row <= 0 else index % per_row
		var row: int = 0 if per_row <= 0 else floori(float(index) / per_row)
		if upward:
			row = _rows() - 1 - row
		var centre: Vector2 = start + Vector2(column, row) * (side + GAPS[step]) \
				+ Vector2.ONE * side * 0.5
		var full: bool = index < filled
		if outlined:
			_shape(centre, side + OUTLINE * 2.0, Color(Palette.SKY, base.a), true)
		_shape(centre, side, flashed if full and index >= filled - spending else base, full)
		if index == filled and partial > PARTIAL_LEAST:
			_shape(centre, side * partial * PARTIAL_MOST, base, true)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How many shapes stand in a row.
func _across() -> int:
	return total if per_row <= 0 else mini(total, per_row)

# How many rows the shapes take.
func _rows() -> int:
	if total == 0:
		return 0
	return 1 if per_row <= 0 else ceili(float(total) / per_row)

# Which of `SIDES` the shapes are drawn at: the largest whose row fits the room the count keeps
# to, the first when it keeps to none, and none of them (-1) when even the smallest is too long.
func _step() -> int:
	if fit_wide <= 0.0:
		return 0
	var across: int = _across()
	for index: int in range(SIDES.size()):
		if across * SIDES[index] + maxi(across - 1, 0) * GAPS[index] <= fit_wide:
			return index
	return -1

# One shape of a side at a point: a disc, a four-pointed star or a shield, filled or hollow.
func _shape(centre: Vector2, side: float, ink: Color, full: bool) -> void:
	var ring: float = RING * side / SIDES[0]
	if look == Look.STAR:
		_star(centre, side, ink, full)
	elif look == Look.SHIELD:
		_shield(centre, side, ink, full)
	elif full:
		draw_circle(centre, side * 0.5, ink, true, -1.0, true)
	else:
		draw_circle(centre, side * 0.5 - ring * 0.5, Color(ink, ink.a * HOLLOW_ALPHA), false,
				ring, true)
	pass

# One four-pointed star, filled or drawn as an outline.
func _star(centre: Vector2, side: float, ink: Color, full: bool) -> void:
	var points: PackedVector2Array = Widgets.star_points(centre, side)
	var outline: PackedVector2Array = points.duplicate()
	outline.append(points[0])
	if full:
		draw_colored_polygon(points, ink)
		draw_polyline(outline, ink, 1.0, true)
	else:
		draw_polyline(outline, Color(ink, ink.a * HOLLOW_ALPHA),
				RING * 0.75 * side / SIDES[0], true)
	pass

# One shield, flat across the top and drawn to a point below, filled or drawn as an outline.
func _shield(centre: Vector2, side: float, ink: Color, full: bool) -> void:
	var half: float = side * 0.5
	var points: PackedVector2Array = [centre + Vector2(-half, -half),
			centre + Vector2(half, -half), centre + Vector2(half, half * SHIELD_SHOULDER),
			centre + Vector2(0.0, half), centre + Vector2(-half, half * SHIELD_SHOULDER)]
	if full:
		draw_colored_polygon(points, ink)
		return
	var inset: float = RING * 0.5 * side / SIDES[0]
	var outline: PackedVector2Array = []
	for point: Vector2 in points:
		outline.append(centre + (point - centre) * (1.0 - inset / half))
	outline.append(outline[0])
	draw_polyline(outline, Color(ink, ink.a * HOLLOW_ALPHA), RING * side / SIDES[0], true)
	pass

# The count as one shape and a figure, for a pool too large to draw: what is left of the whole in
# the ground's ink, and after it what is about to be spent, flashing as the shapes would.
func _draw_figure(ground_ink: Color, base: Color, flashed: Color) -> void:
	var face: Font = get_theme_font(&"font", FIGURE_STYLE)
	var points: int = get_theme_font_size(&"font_size", FIGURE_STYLE)
	var side: float = SIDES[0]
	var middle: float = size.y * 0.5
	_shape(Vector2(side * 0.5, middle), side, flashed if spending > 0 else base, filled > 0)
	var baseline: float = middle + (face.get_ascent(points) - face.get_descent(points)) * 0.5
	var words: String = "%d / %d" % [filled, total]
	var from: float = side + FIGURE_GAP
	draw_string(face, Vector2(from, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, points,
			ground_ink)
	if spending <= 0:
		return
	from += face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, points).x + FIGURE_GAP
	draw_string(face, Vector2(from, baseline), "-%d" % mini(spending, filled),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, points, flashed)
	pass
