class_name ChargeBar
extends Control

# A pool of charges drawn as one bar cut into segments, a segment a charge (Roberto, November
# 2026: Energy as bar charges that together are exactly as wide as the Life bar over them). It
# is as wide as it is made and never asks for more: however many charges there are, they share
# that width, the cuts between them `GAP` wide, the first beginning at its left edge and the
# last ending at its right. A whole charge is filled; the one refilling fills from the left in
# a fainter tone, so what can be spent now is told from what is on its way; the rest are the
# well, which is a little larger than what fills it, so that the bar reads over the world
# with nothing laid behind it. Its inks are the theme's (`SkinMaker._drawings()`), never its own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"ChargeBar"
const GAP: float = 3.0
const RIM: float = 2.0
const LEAST_GAP: float = 1.0
const CROWDED: float = 6.0

# -------------------------------------------------------------------------------------------------

var total: int = 0
var level: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Shows so many charges, of which so many are there: the whole part filled, the fraction as
# the next one refilling.
func show_level(whole: int, left: float) -> void:
	var count: int = maxi(whole, 0)
	var held: float = clampf(left, 0.0, float(count))
	if count == total and is_equal_approx(held, level):
		return
	total = count
	level = held
	visible = total > 0
	queue_redraw()
	pass

# How many whole charges are shown filled.
func filled() -> int:
	return floori(level + 0.0001)

# Where one charge's segment lies in the bar, on whole pixels: the segments share the bar's
# width evenly, and the last one ends at its right edge whatever the rounding.
func segment(index: int) -> Rect2:
	if total <= 0 or index < 0 or index >= total:
		return Rect2()
	var gap: float = _gap()
	var wide: float = (size.x - gap * float(total - 1)) / float(total)
	var from: float = roundf(float(index) * (wide + gap))
	var until: float = roundf(float(index) * (wide + gap) + wide)
	if index == total - 1:
		until = size.x
	return Rect2(from, 0.0, maxf(until - from, 1.0), size.y)

# =================================================================================================
# HOOKS
# =================================================================================================

# Redraws when it is given another size, since the segments share whatever width it has.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws every segment: its well, and inside it the fill of a whole charge or the share of
# the one refilling.
func _draw() -> void:
	var well: Color = get_theme_color(&"well", KIND)
	var fill: Color = get_theme_color(&"fill", KIND)
	var rising: Color = get_theme_color(&"rising", KIND)
	var whole: int = filled()
	for index: int in total:
		var place: Rect2 = segment(index)
		draw_rect(place, well)
		var room: Rect2 = place.grow(-RIM) if place.size.x > RIM * 3.0 and place.size.y \
				> RIM * 2.0 else place
		if index < whole:
			draw_rect(room, fill)
		elif index == whole:
			var share: float = level - float(whole)
			if share > 0.0:
				draw_rect(Rect2(room.position, Vector2(room.size.x * share, room.size.y)),
						rising)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The cut between two segments: narrower once the segments are crowded, so many charges still
# read as a bar and not as a row of cuts.
func _gap() -> float:
	if total <= 1:
		return 0.0
	return GAP if size.x / float(total) >= CROWDED * 2.0 else LEAST_GAP
