class_name Hairline
extends Control

# A hairline with marked ends: the open frame the interface draws where a box would stand. Under
# a heading, down the side of a list, across a page as the horizon everything on it stands on.
# Each end takes a mark of its own (`End`): a four-pointed star where the line sets out from, a
# tick where it stops, a ring where something joins it, and nothing where it runs off an edge.
# It can draw itself from its start (`draw_in()`), and carry a star that rides along it to
# wherever the focus is (`ride_to()`), so a list's cursor travels instead of jumping. Its start
# is its left end or its top, or the other when it is told to set out `backwards` (the line
# under whoever speaks in a conversation sets out from their side). Its inks
# are the theme's (`Hairline.line`, `Hairline.mark`, SkinMaker), so it turns over with its
# ground. One that stands over the world itself, where the sand is as pale as its ink, lies on
# a soft shadow of its own (`shadowed`, `Hairline.shadow`): the dark grows fainter out from the
# line and has no edge (Roberto, October 2026: a dark edge round the line read as a border).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum End { BARE, STAR, TICK, RING }

# -------------------------------------------------------------------------------------------------

const THICK: float = 2.0
const STAR_SIDE: float = 14.0
const RIDER_SIDE: float = 20.0
const TICK_REACH: float = 6.0
const RING_ROUND: float = 4.0
const SHADOW_REACH: float = 7.0
const SHADOW_STEPS: int = 6
const DRAW_TIME: float = 0.25
const RIDE_TIME: float = 0.125

# -------------------------------------------------------------------------------------------------

@export var upright: bool = false
@export var start: End = End.STAR
@export var finish: End = End.TICK
@export var shadowed: bool = false
@export var backwards: bool = false

var _shown: float = 1.0
var _rider: float = -1.0
var _drawing: Tween = null
var _riding: Tween = null

# =================================================================================================
# METHODS
# =================================================================================================

# Draws the line from nothing out to its whole length over a time; at once while the interface
# is held still.
func draw_in(time: float = DRAW_TIME, after: float = 0.0) -> void:
	if _drawing != null:
		_drawing.kill()
	if Widgets.still or not is_inside_tree():
		_show_share(1.0)
		return
	_show_share(0.0)
	_drawing = create_tween()
	_drawing.tween_interval(after)
	_drawing.tween_method(_show_share, 0.0, 1.0, time).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_OUT)
	pass

# Sends the star that rides the line to a distance from its start: there at once the first time
# and while the interface is held still, travelling otherwise.
func ride_to(along: float, time: float = RIDE_TIME) -> void:
	if _riding != null:
		_riding.kill()
	if _rider < 0.0 or Widgets.still or not is_inside_tree():
		_place_rider(along)
		return
	_riding = create_tween()
	_riding.tween_method(_place_rider, _rider, along, time).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_OUT)
	pass

# Takes the riding star off the line.
func dismount() -> void:
	if _riding != null:
		_riding.kill()
	_place_rider(-1.0)
	pass

# How far along the line its riding star stands, or less than nothing with none.
func rider_at() -> float:
	return _rider

# How much of the line is drawn, from none of it to the whole.
func drawn() -> float:
	return _shown

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through: a hairline is never pressed.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Room across the line for the largest mark it can carry.
func _get_minimum_size() -> Vector2:
	return Vector2(RIDER_SIDE, 0.0) if upright else Vector2(0.0, RIDER_SIDE)

# Redraws in the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws as much of the line as is shown, the mark at its start, the mark at its end once it has
# got there, and the star riding it; under them, when shadowed, the same drawn wider and wider
# in a thin dark, which adds up to the theme's shade at the line and fades out to nothing.
func _draw() -> void:
	if shadowed:
		var shade: Color = get_theme_color(&"shadow", &"Hairline")
		shade.a = 1.0 - pow(1.0 - shade.a, 1.0 / float(SHADOW_STEPS))
		for step: int in range(SHADOW_STEPS, 0, -1):
			_draw_marks(shade, shade, SHADOW_REACH * 2.0 * float(step) / float(SHADOW_STEPS))
	_draw_marks(get_theme_color(&"line", &"Hairline"), get_theme_color(&"mark", &"Hairline"), 0.0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Draws the line as far as it is shown, its end marks and its riding star in two inks, every
# stroke and mark grown by `grown` (a layer of its shadow, drawn first).
func _draw_marks(line: Color, mark: Color, grown: float) -> void:
	var from: Vector2 = _point(0.0)
	var whole: float = size.y if upright else size.x
	if _shown > 0.0:
		draw_line(from, _point(whole * _shown), line, THICK + grown, true)
		_draw_end(start, from, mark, grown)
	if _shown >= 1.0:
		_draw_end(finish, _point(whole), mark, grown)
	if _rider >= 0.0:
		draw_colored_polygon(Widgets.star_points(_point(_rider), RIDER_SIDE + grown), mark)
	pass

# The point a distance along the line from its start.
func _point(along: float) -> Vector2:
	var at: float = (size.y if upright else size.x) - along if backwards else along
	return Vector2(size.x * 0.5, at) if upright else Vector2(at, size.y * 0.5)

# Draws one end's mark at a point, grown by so much: a star, a tick across the line, or a ring.
func _draw_end(kind: End, at: Vector2, ink: Color, grown: float) -> void:
	match kind:
		End.STAR:
			draw_colored_polygon(Widgets.star_points(at, STAR_SIDE + grown), ink)
		End.TICK:
			var reach: float = TICK_REACH + grown * 0.5
			var across: Vector2 = Vector2(reach, 0.0) if upright else Vector2(0.0, reach)
			draw_line(at - across, at + across, ink, THICK + grown, true)
		End.RING:
			draw_arc(at, RING_ROUND, 0.0, TAU, 24, ink, THICK + grown, true)
	pass

# Shows a share of the line, from its start.
func _show_share(share: float) -> void:
	_shown = share
	queue_redraw()
	pass

# Puts the riding star a distance along the line.
func _place_rider(along: float) -> void:
	_rider = along
	queue_redraw()
	pass
