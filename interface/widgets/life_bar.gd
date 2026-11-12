class_name LifeBar
extends Control

# A bar of Life (Roberto, November 2026: what a blow took shows white, then drains to the
# red): a dark well a little larger than what fills it, so that the bar reads over sand and
# sky with nothing laid behind it; the Life left, in red; and between the two, in white, what
# the last blows took, which holds a moment and then runs down to the red. Life given back
# fills at once. It is as wide as it is made and never asks for more. Its inks are the
# theme's (`SkinMaker._drawings()`), never its own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"LifeBar"
const RIM: float = 2.0
const HOLD: float = 0.5
const DRAIN: float = 0.5

# -------------------------------------------------------------------------------------------------

var whole: int = 1
var left: int = 1

var _white: float = 1.0
var _held: float = 0.0
var _shown: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Shows so much Life left of so much: what was lost since it last showed stands in white,
# holds and then drains. The first showing, or one asked `at_once`, has nothing in white.
func show_life(now: int, of: int, at_once: bool = false) -> void:
	var before: float = share()
	whole = maxi(of, 1)
	left = clampi(now, 0, whole)
	if at_once or not _shown or share() >= _white:
		_white = share()
	elif share() < before:
		_held = HOLD
	_shown = true
	set_process(_white > share())
	queue_redraw()
	pass

# The share of the bar the Life left fills.
func share() -> float:
	return float(left) / float(maxi(whole, 1))

# The share of the bar that stands in white: what was just lost and has not drained yet.
func white() -> float:
	return maxf(_white - share(), 0.0)

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through, and waits for a loss to have something to drain.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)
	pass

# Holds the white a moment, then runs it down to the red.
func _process(delta: float) -> void:
	if _held > 0.0:
		_held -= delta
		return
	_white = maxf(_white - DRAIN * delta, share())
	if _white <= share():
		set_process(false)
	queue_redraw()
	pass

# Redraws when it is given another size or another theme.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the well, the white of what was just lost, and the red of what is left.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), get_theme_color(&"well", KIND))
	var room: Vector2 = (size - Vector2(RIM, RIM) * 2.0).max(Vector2.ZERO)
	if _white > share():
		draw_rect(Rect2(Vector2(RIM, RIM), Vector2(room.x * _white, room.y)),
				get_theme_color(&"lost", KIND))
	if left > 0:
		draw_rect(Rect2(Vector2(RIM, RIM), Vector2(maxf(room.x * share(), 1.0), room.y)),
				get_theme_color(&"fill", KIND))
	pass
