class_name PoolLine
extends Control

# One of a unit's pools on a line of its own (Roberto, October 2026): Life as a bar, any other as
# its shapes (Pips: Stamina in shields, as Guard was, Power in discs, Essence in stars, each in its
# pool's colour), and at its right what is left of the whole as a figure, "3 / 5". It is as high as
# a shape and no higher, whatever the figure's face asks for, so four of them stand under a name in
# a card that keeps its size: the figure is drawn, not a label. The shapes keep to the room the
# figure leaves them, shrink to fit it, and give way to the figure alone when even the smallest are
# too many. The figure's ink is the text colour of the ground the line stands on.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HIGH: float = 16.0
const BAR_HIGH: float = 8.0
const FIGURE_WIDE: float = 64.0
const FIGURE_GAP: float = 8.0
const FIGURE_STYLE: StringName = &"Tally"
const LOOKS: Dictionary[Vitals.Pool, Pips.Look] = {
	Vitals.Pool.GUARD: Pips.Look.SHIELD, Vitals.Pool.POWER: Pips.Look.DISC,
	Vitals.Pool.ESSENCE: Pips.Look.STAR,
}
const TINTS: Dictionary[Vitals.Pool, Color] = {
	Vitals.Pool.GUARD: Palette.GUARD, Vitals.Pool.POWER: Palette.POWER,
	Vitals.Pool.ESSENCE: Palette.ESSENCE,
}

# -------------------------------------------------------------------------------------------------

var pool: Vitals.Pool = Vitals.Pool.LIFE
var whole: int = 0
var left: int = 0
var bar: ProgressBar = null
var pips: Pips = null

# =================================================================================================
# METHODS
# =================================================================================================

# A line for one pool, named after it: a bar for Life, the pool's shapes for any other.
static func of(which: Vitals.Pool) -> PoolLine:
	var made: PoolLine = PoolLine.new()
	made.pool = which
	made.name = Vitals.POOLS[which]
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.custom_minimum_size = Vector2(FIGURE_WIDE + FIGURE_GAP, HIGH)
	if which == Vitals.Pool.LIFE:
		made.bar = ProgressBar.new()
		made.bar.name = "Bar"
		made.bar.show_percentage = false
		made.bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		made.add_child(made.bar)
	else:
		made.pips = Pips.new()
		made.pips.name = "Pips"
		made.pips.look = LOOKS[which]
		made.pips.tint = TINTS[which]
		made.add_child(made.pips)
	return made

# Shows how much of the pool is left of the whole, as its bar or its shapes and as its figure
# (which says so when a pool stands over its whole, as Power kept over a turn does).
func show_count(most: int, now: int) -> void:
	whole = maxi(most, 0)
	left = maxi(now, 0)
	if bar != null:
		bar.max_value = maxi(whole, 1)
		bar.value = left
	if pips != null:
		pips.show_count(whole, left)
	_lay()
	queue_redraw()
	pass

# Shows the pool's first shape not yet there as partly refilled, by a share of it.
func show_partial(share: float) -> void:
	if pips != null:
		pips.show_partial(share)
	pass

# Marks the last so many of the pool's shapes as about to be spent; none stops it.
func show_spending(count: int) -> void:
	if pips != null:
		pips.show_spending(count)
	pass

# The figure at the line's right: what is left of the whole.
func figure() -> String:
	return "%d / %d" % [left, whole]

# How wide the room for the bar or the shapes is, beside the figure.
func gauge_wide() -> float:
	return maxf(size.x - FIGURE_WIDE - FIGURE_GAP, 0.0)

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets the bar or the shapes out again when the line changes size, and redraws the figure in the
# new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_lay()
	elif what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the figure at the line's right, on the line's middle.
func _draw() -> void:
	var face: Font = get_theme_font(&"font", FIGURE_STYLE)
	var points: int = get_theme_font_size(&"font_size", FIGURE_STYLE)
	var baseline: float = size.y * 0.5 + (face.get_ascent(points) - face.get_descent(points)) * 0.5
	draw_string(face, Vector2(size.x - FIGURE_WIDE, baseline), figure(),
			HORIZONTAL_ALIGNMENT_RIGHT, FIGURE_WIDE, points,
			get_theme_color(&"font_color", FIGURE_STYLE))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Sets the bar or the shapes in the room beside the figure, on the line's middle; shapes too
# many for it at any size are not drawn at all, the figure saying it alone.
func _lay() -> void:
	var room: float = gauge_wide()
	if bar != null:
		bar.position = Vector2(0.0, (size.y - BAR_HIGH) * 0.5)
		bar.size = Vector2(room, BAR_HIGH)
	if pips != null:
		pips.fit_wide = room
		pips.update_minimum_size()
		pips.queue_redraw()
		pips.visible = whole > 0 and room > 0.0 and not pips.figured()
		pips.size = pips.get_combined_minimum_size()
		pips.position = Vector2(0.0, (size.y - pips.size.y) * 0.5).floor()
	pass
