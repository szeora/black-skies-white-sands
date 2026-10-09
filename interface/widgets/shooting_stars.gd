class_name ShootingStars
extends Control

# Now and then a star falls across a part of the sky (`field`): a short streak in the moonlight's
# ink that runs a little way and is gone, its head the brightest, its tail thinning behind it.
# The stories begin with a star that fell on the desert. One falls every few seconds, at a place
# and a slant of their own, never while the interface is held still (Widgets.still). Its ink is
# the hairline's mark (`Hairline.mark`, SkinMaker).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GAP_LEAST: float = 4.0
const GAP_MOST: float = 9.0
const RUN_TIME: float = 0.75
const TRAVEL: float = 260.0
const LENGTH: float = 120.0
const PIECES: int = 10
const THICK: float = 2.0
const SLANT_LEAST: float = deg_to_rad(18.0)
const SLANT_MOST: float = deg_to_rad(38.0)

# -------------------------------------------------------------------------------------------------

@export var field: Rect2 = Rect2()

var _dice: RandomNumberGenerator = RandomNumberGenerator.new()
var _wait: float = 0.0
var _age: float = -1.0
var _from: Vector2 = Vector2.ZERO
var _way: Vector2 = Vector2.RIGHT

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a star is falling now.
func falling() -> bool:
	return _age >= 0.0

# Lets a star fall at once, for a look at one.
func let_fall() -> void:
	_launch()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through, and waits a while before the first.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dice.randomize()
	_wait = _dice.randf_range(GAP_LEAST * 0.5, GAP_MOST * 0.5)
	pass

# Counts down to the next star, then runs it; one caught falling as the interface is held still
# is put out, so none hangs in the sky.
func _process(delta: float) -> void:
	if Widgets.still and _age >= 0.0:
		_age = -1.0
		queue_redraw()
	if Widgets.still or field.size.x <= 0.0 or not is_visible_in_tree():
		return
	if _age < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_launch()
		return
	_age += delta
	if _age >= RUN_TIME:
		_age = -1.0
		_wait = _dice.randf_range(GAP_LEAST, GAP_MOST)
	queue_redraw()
	pass

# Draws the falling star: its streak in pieces, each brighter toward the head, the whole fading
# as it ends.
func _draw() -> void:
	if _age < 0.0:
		return
	var ink: Color = get_theme_color(&"mark", &"Hairline")
	var run: float = clampf(_age / RUN_TIME, 0.0, 1.0)
	var head: Vector2 = _from + _way * TRAVEL * (1.0 - pow(1.0 - run, 2.0))
	var tail: Vector2 = head - _way * LENGTH * minf(run * 3.0, 1.0)
	var fade: float = 1.0 - pow(run, 3.0)
	for piece: int in range(PIECES):
		var near: float = float(piece + 1) / float(PIECES)
		var start: Vector2 = tail.lerp(head, float(piece) / float(PIECES))
		var end: Vector2 = tail.lerp(head, near)
		draw_line(start, end, Color(ink, ink.a * near * fade), THICK * (0.5 + near * 0.5),
				true)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Starts a star falling from a place in the upper part of the field, down and across at a slant,
# toward whichever side has more room.
func _launch() -> void:
	_from = field.position + Vector2(_dice.randf_range(0.1, 0.9) * field.size.x,
			_dice.randf_range(0.0, 0.45) * field.size.y)
	var across: float = -1.0 if _from.x > field.get_center().x else 1.0
	var slant: float = _dice.randf_range(SLANT_LEAST, SLANT_MOST)
	_way = Vector2(cos(slant) * across, sin(slant))
	_age = 0.0
	queue_redraw()
	pass
