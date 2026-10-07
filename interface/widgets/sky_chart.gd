class_name SkyChart
extends Control

# The night's chart, drawn behind a page so that the interface's black is never empty: the twin
# moons as the sky shows them, two crescents with their lit limbs facing, large enough for a
# figure to stand between; the one orbit that passes through all four of their tips, broken in
# two places, with a scale of ticks, turning too slowly to be seen turning; the meridian down
# through its middle, which is the Tower's axis; and one constellation, which belongs to whoever
# or whatever the chart is shown for (`show_sign()`): stars set by its key, the same every time,
# joined star to star by lines that draw themselves when the sign changes.
#
# It is one drawing for the whole game: a page gives it only where its middle stands (`anchor`)
# and how large the moons are (`moon_round`), and its edges crop the rest. Where words stand in
# its middle (the pause overlay's list), a page shows the orbit alone, without the moons and the
# meridian that would cross them. Everything is line and flat tone in the theme's inks
# (`SkyChart.line`, `faint`, `star`, SkinMaker), faint enough to sit behind a page and never
# behind what is read. The constellations are placeholders, cast from a key until Roberto draws
# his own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MOON_APART: float = 2.8
const MOON_BITE: float = 0.6
const ARC_STEPS: int = 48
const GAP: float = 40.0
const TICK_EVERY: float = 15.0
const TICK_REACH: float = 8.0
const NODE_ROUND: float = 4.0
const LINE: float = 1.5
const STARS_FEWEST: int = 5
const STARS_MOST: int = 8
const STAR_SIDES: Array[float] = [28.0, 18.0, 14.0, 12.0]
const SECTOR_LEAST: float = 100.0
const SECTOR_MOST: float = 200.0
const REACHES: Array[float] = [1.0, 0.75, 0.9]
const DRAW_TIME: float = 0.5
const TURN_TIME: float = 600.0
const KICK: float = 15.0

# -------------------------------------------------------------------------------------------------

@export var anchor: Vector2 = Vector2(0.5, 0.5)
@export var moon_round: float = 200.0
@export var turning: bool = true
@export var moons: bool = true
@export var meridian: bool = true

var _wheel: Control = null
var _key: StringName = &""
var _lead: Color = Color.TRANSPARENT
var _stars: PackedVector2Array = []
var _sides: PackedFloat32Array = []
var _drawn: float = 1.0
var _arriving: Tween = null

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the chart for someone or something: casts the constellation of its key, its first star
# in a colour of its own when it has one (a class's), and draws it star to star; no key leaves
# the sky without one.
func show_sign(key: StringName, lead: Color = Color.TRANSPARENT) -> void:
	if key == _key and lead == _lead:
		return
	_key = key
	_lead = lead
	_cast()
	if _arriving != null:
		_arriving.kill()
	if Widgets.still or not is_inside_tree() or _wheel == null:
		_draw_share(1.0)
		return
	_draw_share(0.0)
	_wheel.rotation -= deg_to_rad(KICK)
	_arriving = create_tween()
	_arriving.set_parallel(true)
	_arriving.tween_method(_draw_share, 0.0, 1.0, DRAW_TIME)
	_arriving.tween_property(_wheel, "rotation", _wheel.rotation + deg_to_rad(KICK), DRAW_TIME) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	pass

# The key the chart's constellation was cast from.
func sign_key() -> StringName:
	return _key

# Where each star of the constellation stands from the chart's middle, before the wheel turns it.
func stars() -> PackedVector2Array:
	return _stars

# How far from the chart's middle its orbit runs: through the four tips of the twin moons.
func orbit_round() -> float:
	var across: float = MOON_APART * 0.5 + MOON_BITE * 0.5
	return moon_round * sqrt(across * across + 1.0 - MOON_BITE * MOON_BITE * 0.25)

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through, and builds the wheel the orbit is drawn on, which turns by itself.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel = Control.new()
	_wheel.name = "Wheel"
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wheel.draw.connect(_draw_wheel)
	add_child(_wheel)
	resized.connect(_settle)
	_settle()
	pass

# Turns the wheel a little, and the constellation with it.
func _process(delta: float) -> void:
	if not turning or Widgets.still or not is_visible_in_tree():
		return
	_wheel.rotation = fposmod(_wheel.rotation + TAU / TURN_TIME * delta, TAU)
	if not _stars.is_empty():
		queue_redraw()
	pass

# Redraws in the new inks when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED and _wheel != null:
		queue_redraw()
		_wheel.queue_redraw()
	pass

# Draws what stands still, and the constellation where the wheel has carried it: the meridian,
# the twin moons, then as many of the sign's lines as have been drawn and the stars they have
# reached.
func _draw() -> void:
	var line: Color = get_theme_color(&"line", &"SkyChart")
	var faint: Color = get_theme_color(&"faint", &"SkyChart")
	var middle: Vector2 = _middle()
	if meridian:
		draw_line(Vector2(middle.x, 0.0), Vector2(middle.x, size.y), faint, LINE, true)
	for way: float in [-1.0, 1.0]:
		if not moons:
			break
		var limb: PackedVector2Array = _crescent(middle, way)
		draw_colored_polygon(limb, faint)
		limb.append(limb[0])
		draw_polyline(limb, line, LINE, true)
	_draw_sign(middle, line)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Where the chart's middle stands in its own rect.
func _middle() -> Vector2:
	return size * anchor

# Keeps the wheel turning about the chart's middle when the chart changes size.
func _settle() -> void:
	_wheel.pivot_offset = _middle()
	_wheel.queue_redraw()
	queue_redraw()
	pass

# The outline of one of the twin moons, left (-1) or right (1) of the middle: the limb of its
# disc that faces the other moon, then back along the disc that bites it.
func _crescent(middle: Vector2, way: float) -> PackedVector2Array:
	var centre: Vector2 = middle + Vector2(way * moon_round * MOON_APART * 0.5, 0.0)
	var bite: Vector2 = centre + Vector2(way * moon_round * MOON_BITE, 0.0)
	var outer: float = acos(MOON_BITE * 0.5)
	var points: PackedVector2Array = []
	for step: int in range(ARC_STEPS + 1):
		var angle: float = lerpf(-PI + outer, PI - outer, float(step) / float(ARC_STEPS))
		points.append(centre + Vector2(-way * cos(angle), sin(angle)) * moon_round)
	for step: int in range(1, ARC_STEPS):
		var angle: float = lerpf(outer, -outer, float(step) / float(ARC_STEPS))
		points.append(bite + Vector2(-way * cos(angle), sin(angle)) * moon_round)
	return points

# Draws the orbit on the wheel: a ring through the moons' tips, broken in two places, a small
# ring standing in each break, with a tick at every `TICK_EVERY` degrees of what is left.
func _draw_wheel() -> void:
	var line: Color = get_theme_color(&"line", &"SkyChart")
	var middle: Vector2 = _middle()
	var orbit: float = orbit_round()
	var gap: float = deg_to_rad(GAP) * 0.5
	for side: float in [0.0, PI]:
		_wheel.draw_arc(middle, orbit, side - PI * 0.5 + gap, side + PI * 0.5 - gap, ARC_STEPS,
				line, LINE, true)
		_wheel.draw_arc(middle + Vector2.from_angle(side + PI * 0.5) * orbit, NODE_ROUND, 0.0, TAU,
				16, line, LINE, true)
	for step: int in range(roundi(360.0 / TICK_EVERY)):
		var angle: float = deg_to_rad(TICK_EVERY * float(step))
		if absf(angle_difference(angle, PI * 0.5)) < gap \
				or absf(angle_difference(angle, -PI * 0.5)) < gap:
			continue
		var way: Vector2 = Vector2.from_angle(angle)
		_wheel.draw_line(middle + way * orbit, middle + way * (orbit - TICK_REACH), line, LINE,
				true)
	pass

# Casts the constellation of the chart's key: so many stars across one sector of the sky, the
# first the largest, standing in turn on the orbit and inside it, always the same for one key.
func _cast() -> void:
	_stars.clear()
	_sides.clear()
	if _key.is_empty():
		return
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash(String(_key))
	var count: int = dice.randi_range(STARS_FEWEST, STARS_MOST)
	var from: float = dice.randf() * TAU
	var sector: float = deg_to_rad(dice.randf_range(SECTOR_LEAST, SECTOR_MOST))
	var first: int = dice.randi_range(0, REACHES.size() - 1)
	var orbit: float = orbit_round()
	for index: int in range(count):
		var angle: float = from + sector * (float(index) + dice.randf_range(-0.25, 0.25)) \
				/ float(count - 1)
		var reach: float = REACHES[(first + index) % REACHES.size()] * dice.randf_range(0.95, 1.0)
		_stars.append(Vector2.from_angle(angle) * orbit * reach)
		_sides.append(STAR_SIDES[mini(index, STAR_SIDES.size() - 1)])
	pass

# Draws the constellation where the wheel has turned it: the lines from star to star as far as
# they have been drawn, and each star once the line has reached it, the first in its own colour.
func _draw_sign(middle: Vector2, line: Color) -> void:
	if _stars.is_empty():
		return
	var star: Color = get_theme_color(&"star", &"SkyChart")
	var placed: PackedVector2Array = []
	var whole: float = 0.0
	for index: int in range(_stars.size()):
		placed.append(middle + _stars[index].rotated(_wheel.rotation))
		if index > 0:
			whole += placed[index].distance_to(placed[index - 1])
	var reach: float = whole * _drawn
	var along: float = 0.0
	for index: int in range(placed.size()):
		if index > 0:
			var step: float = placed[index].distance_to(placed[index - 1])
			if along < reach:
				draw_line(placed[index - 1], placed[index - 1].lerp(placed[index],
						clampf((reach - along) / maxf(step, 1.0), 0.0, 1.0)), line, LINE, true)
			along += step
		if along <= reach:
			draw_colored_polygon(Widgets.star_points(placed[index], _sides[index]),
					_lead if index == 0 and _lead.a > 0.0 else star)
	pass

# Shows a share of the constellation's lines, from its first star.
func _draw_share(share: float) -> void:
	_drawn = share
	queue_redraw()
	pass
