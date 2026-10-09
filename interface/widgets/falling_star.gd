class_name FallingStar
extends Control

# The one star that falls on the title, and becomes the Dreamer's own (Title says when).
# Sent to a point (`fall_to()`), it comes down across the sky to it from above and to the right,
# a streak in its bearer's colour, its head a small star growing as it nears and turning ever
# more slowly until it lands its own way up, its tail thinning behind it and as long as it is
# fast (it slows as it comes, and has none left when it lands).
# Where it lands it is the size of a constellation's first star, and says so (`landed`), so the
# title can have the Dreamer's constellation unravel from it and the two are one star. While the
# interface is held still (Widgets.still) it does not fall, and says it has landed at once.
# Nothing else ever falls (Roberto, October 2026: one falling star, and it becomes the shining
# one).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal landed()

# -------------------------------------------------------------------------------------------------

const FALL_TIME: float = 1.25
const CAME_FROM: Vector2 = Vector2(640.0, -320.0)
const SLOWING: float = 2.5
const TAIL: float = 384.0
const PIECES: int = 24
const THICK: float = 4.0
const HEAD: float = 28.0
const HEAD_LEAST: float = 0.5
const HEAD_TURNS: float = 1.5

# -------------------------------------------------------------------------------------------------

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _tint: Color = Color.WHITE
var _age: float = -1.0

# =================================================================================================
# METHODS
# =================================================================================================

# Lets the star fall to a point of the screen, in a colour, and land there.
func fall_to(point: Vector2, tint: Color) -> void:
	_to = point - global_position
	_from = _to + CAME_FROM
	_tint = tint
	if Widgets.still or not is_inside_tree():
		_age = -1.0
		queue_redraw()
		landed.emit()
		return
	_age = 0.0
	queue_redraw()
	pass

# Whether the star is on its way down.
func falling() -> bool:
	return _age >= 0.0

# Brings a star still on its way down to where it was going at once.
func land() -> void:
	if _age < 0.0:
		return
	_age = -1.0
	queue_redraw()
	landed.emit()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Carries the star down, and lands it when its time is up.
func _process(delta: float) -> void:
	if _age < 0.0:
		return
	_age += delta
	if _age >= FALL_TIME:
		land()
		return
	queue_redraw()
	pass

# Draws the falling star: its tail in pieces, each brighter and thicker toward the head, and the
# head a four-pointed star, turned by as much as it has yet to come.
func _draw() -> void:
	if _age < 0.0:
		return
	var run: float = clampf(_age / FALL_TIME, 0.0, 1.0)
	var come: float = 1.0 - pow(1.0 - run, SLOWING)
	var head: Vector2 = _from.lerp(_to, come)
	var way: Vector2 = (_to - _from).normalized()
	var tail: Vector2 = head - way * TAIL * pow(1.0 - run, SLOWING - 1.0)
	for piece: int in range(PIECES):
		var near: float = float(piece + 1) / float(PIECES)
		draw_line(tail.lerp(head, float(piece) / float(PIECES)), tail.lerp(head, near),
				Color(_tint, _tint.a * near), THICK * near, true)
	draw_set_transform(head, TAU * HEAD_TURNS * (1.0 - come))
	draw_colored_polygon(Widgets.star_points(Vector2.ZERO, HEAD * lerpf(HEAD_LEAST, 1.0, come)),
			_tint)
	draw_set_transform(Vector2.ZERO)
	pass
