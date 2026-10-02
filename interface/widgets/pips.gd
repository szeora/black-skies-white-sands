class_name Pips
extends Control

# A small count shown as shapes rather than a number, the way the class cards price an ability:
# Power as discs and Essence as stars, so the two pools differ by shape and not by colour alone.
# The ones still there are filled and the ones spent hollow. Its ink is the text colour of the
# ground it stands on (the sky's moonlight, the sand's ink), so it turns over with a card, unless
# it is given a tint of its own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Look { DISC, STAR }

# -------------------------------------------------------------------------------------------------

const SIDE: float = 12.0
const GAP: float = 4.0
const RING: float = 2.0
const HOLLOW_ALPHA: float = 0.6
const STAR_WAIST: float = 0.36

# -------------------------------------------------------------------------------------------------

@export var look: Look = Look.DISC
@export var tint: Color = Color.TRANSPARENT
@export var per_row: int = 0

var total: int = 0
var filled: int = 0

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

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through to whatever the count stands on.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# As wide as its shapes in a row, or in rows of `per_row`.
func _get_minimum_size() -> Vector2:
	var across: int = total if per_row <= 0 else mini(total, per_row)
	var rows: int = _rows()
	return Vector2(across * SIDE + maxi(across - 1, 0) * GAP, rows * SIDE + maxi(rows - 1, 0) * GAP)

# Redraws in the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws every shape, filled or hollow, centred in whatever room it was given.
func _draw() -> void:
	var ink: Color = tint if tint.a > 0.0 else get_theme_color(&"font_color", &"Label")
	var start: Vector2 = ((size - get_combined_minimum_size()) * 0.5).floor()
	for index: int in range(total):
		var column: int = index if per_row <= 0 else index % per_row
		var row: int = 0 if per_row <= 0 else floori(float(index) / per_row)
		var centre: Vector2 = start + Vector2(column, row) * (SIDE + GAP) + Vector2.ONE * SIDE * 0.5
		var full: bool = index < filled
		if look == Look.STAR:
			_star(centre, ink, full)
		elif full:
			draw_circle(centre, SIDE * 0.5, ink, true, -1.0, true)
		else:
			draw_circle(centre, SIDE * 0.5 - RING * 0.5, Color(ink, ink.a * HOLLOW_ALPHA), false,
					RING, true)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How many rows the shapes take.
func _rows() -> int:
	if total == 0:
		return 0
	return 1 if per_row <= 0 else ceili(float(total) / per_row)

# One four-pointed star, filled or drawn as an outline.
func _star(centre: Vector2, ink: Color, full: bool) -> void:
	var points: PackedVector2Array = []
	for step: int in range(8):
		var reach: float = SIDE * 0.5 * (1.0 if step % 2 == 0 else STAR_WAIST)
		points.append(centre + Vector2.UP.rotated(TAU * step / 8.0) * reach)
	var ring: PackedVector2Array = points.duplicate()
	ring.append(points[0])
	if full:
		draw_colored_polygon(points, ink)
		draw_polyline(ring, ink, 1.0, true)
	else:
		draw_polyline(ring, Color(ink, ink.a * HOLLOW_ALPHA), RING * 0.75, true)
	pass
