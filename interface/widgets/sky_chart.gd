class_name SkyChart
extends Control

# The night's chart, drawn behind a page so that the interface's black is never empty: the twin
# moons as the sky shows them, two crescents with their lit limbs facing and nothing between a
# moon's horns, large enough for a figure to stand between; one plain circle round them, through
# all four of their tips, broken at its top and at its foot with a small ring standing in each
# break; the meridian down through its middle, which is the Tower's axis; and one constellation,
# which belongs to whoever or whatever the chart is shown for (`show_sign()`): stars set by its
# key, the same every time, joined star to star by lines that draw themselves when the sign
# changes. The first of them is its bearer's own star, in their colour, and shines when it is
# said to (two hairline rays through it, which open out of the star over the first `SHINE_SHARE`
# of the sign's drawing). A sign can be asked for turned about so that star stands on its left
# (the Dreamer's), and held back until a page lets it unravel from that star (the title, where a
# falling star lands as it first: `withhold()`, `unravel()`). Every star turns as it comes: it
# grows out of its place while it spins down to how it stands (`SPIN` over `SPIN_TIME`), the
# first too unless it came by itself (Roberto, October 2026: a little rotating animation on
# each star the line arrives at, before it takes its regular orientation).
#
# Every star stands where it is seen: inside the circle and clear of its line (`STAR_CLEAR`),
# apart from the others (`STAR_APART`), and within the part of the sky the page leaves open: its
# `sign_field`, less what stands in front of the chart there (`sign_cover`; both in shares of the
# circle's reach from the chart's middle). A page with a figure in front of its chart sets the
# field over the figure's shoulders and the cover on its head, so the sign crowns it, its one
# line behind the head. Nothing on it moves once it is drawn and its stars have settled.
#
# It is one drawing for the whole game: a page gives it only where its middle stands (`anchor`)
# and how far its circle runs (`orbit_round`), and its edges crop the rest. The moons take their
# size from the circle (`moon_round()`), so a constellation, cast in the circle's measure, keeps
# its shape whatever the moons' proportions come to be. Where words stand in its middle (the
# pause overlay's list), a page shows the circle alone, without the moons and the meridian that
# would cross them; where a page's corner crops it (the System page), the circle whole, its
# breaks and their rings left out (`breaks` off), since a ring would stand alone at the page's
# edge; where the real sky stands behind it (the title), only the constellation, the sky having
# its own moons (`orbit` off too). One key gives the same shape on every chart of the
# same size and field. Everything is line and flat tone in the theme's inks (`SkyChart.line`,
# `faint`, `star`, SkinMaker), faint enough to sit behind a page and never behind what is read.
# The constellations are placeholders, cast from a key until Roberto draws his own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MOON_APART: float = 2.8
const ARC_STEPS: int = 48
const BREAK: float = 40.0
const RING_ROUND: float = 4.0
const LINE: float = 1.5
const STARS_FEWEST: int = 5
const STARS_MOST: int = 8
const STAR_SIDES: Array[float] = [28.0, 18.0, 14.0, 12.0]
const STAR_CLEAR: float = 28.0
const STAR_APART: float = 48.0
const SHINE_REACH: float = 1.0
const SHINE_SHARE: float = 0.2
const SPIN: float = TAU * 0.375
const SPIN_TIME: float = 0.5
const CAST_TRIES: int = 64
const DRAW_TIME: float = 0.5

# -------------------------------------------------------------------------------------------------

@export var anchor: Vector2 = Vector2(0.5, 0.5)
@export var orbit_round: float = 384.0
@export var moons: bool = true
@export var meridian: bool = true
@export var orbit: bool = true
@export var breaks: bool = true
@export var sign_field: Rect2 = Rect2(-1.0, -1.0, 2.0, 2.0)
@export var sign_cover: Rect2 = Rect2()

var _key: StringName = &""
var _lead: Color = Color.TRANSPARENT
var _shines: bool = false
var _lead_left: bool = false
var _held_back: bool = false
var _stars: PackedVector2Array = []
var _sides: PackedFloat32Array = []
var _reached: PackedFloat32Array = []
var _since: PackedFloat32Array = []
var _drawn: float = 1.0
var _arriving: Tween = null

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the chart for someone or something: casts the constellation of its key, its first star
# in a colour of its own when it has one (a Character's), shining when it is said to, and draws
# it star to star; no key leaves the sky without one. Asked for with its first star on the left
# (`lead_left`), a sign that would lead from the right is cast turned about. The same sign asked
# for again in another colour only takes the colour, without drawing itself anew.
func show_sign(key: StringName, lead: Color = Color.TRANSPARENT, shines: bool = false,
		lead_left: bool = false) -> void:
	if key == _key and lead == _lead and shines == _shines and lead_left == _lead_left:
		return
	var same_sign: bool = key == _key and lead_left == _lead_left
	_key = key
	_lead = lead
	_shines = shines
	_lead_left = lead_left
	if same_sign:
		queue_redraw()
		return
	_held_back = false
	_cast()
	if _arriving != null:
		_arriving.kill()
	if Widgets.still or not is_inside_tree():
		_settle()
		_draw_share(1.0)
		return
	_draw_share(0.0)
	_arriving = create_tween()
	_arriving.tween_method(_draw_share, 0.0, 1.0, DRAW_TIME)
	pass

# Holds the whole sign back, its first star too, until `unravel()` lets it out: for a page that
# brings that star in itself.
func withhold() -> void:
	if _arriving != null:
		_arriving.kill()
	_held_back = true
	queue_redraw()
	pass

# Whether the sign is held back.
func withheld() -> bool:
	return _held_back

# Lets a sign held back come out: its first star at once and as it stands (it came by itself,
# and is not turned in), then its lines drawing themselves from it star to star over a time,
# each star turning as the line reaches it; the whole of it at once while the interface is held
# still.
func unravel(time: float = DRAW_TIME) -> void:
	_held_back = false
	if _arriving != null:
		_arriving.kill()
	if Widgets.still or not is_inside_tree() or time <= 0.0:
		_settle()
		_draw_share(1.0)
		return
	for index: int in range(_since.size()):
		_since[index] = SPIN_TIME if index == 0 else -1.0
	_draw_share(0.0)
	_arriving = create_tween()
	_arriving.tween_method(_draw_share, 0.0, 1.0, time)
	pass

# How much of the sign's lines is drawn, from none (its first star alone) to the whole.
func drawn() -> float:
	return _drawn

# Where the sign's first star stands in the chart's own rect, or its middle with no sign.
func lead_at() -> Vector2:
	return star_at(0)

# Where a star of the sign stands in the chart's own rect, or its middle when it has no such
# star.
func star_at(index: int) -> Vector2:
	return _middle() + (_stars[index] if index >= 0 and index < _stars.size() else Vector2.ZERO)

# How wide each star of the sign is drawn, the first the widest.
func sides() -> PackedFloat32Array:
	return _sides

# Whether every star of the sign that is to be seen has come and stands as it stands.
func settled() -> bool:
	if _held_back or _drawn < 1.0:
		return false
	for since: float in _since:
		if since < SPIN_TIME:
			return false
	return true

# The key the chart's constellation was cast from.
func sign_key() -> StringName:
	return _key

# Where each star of the constellation stands from the chart's middle, the first its bearer's.
func stars() -> PackedVector2Array:
	return _stars

# The colour the constellation's first star is drawn in, clear when it has none of its own.
func lead_tint() -> Color:
	return _lead

# The room the constellation takes as it is drawn, from the chart's middle: every star at its
# size, and the rays of one that shines. A page that sets a sign by eye (the title, across the
# screen) sets it by this; with no sign it is empty.
func sign_extent() -> Rect2:
	if _stars.is_empty():
		return Rect2()
	var extent: Rect2 = Rect2(_stars[0], Vector2.ZERO)
	for index: int in range(_stars.size()):
		var shining: bool = index == 0 and _lead.a > 0.0 and _shines
		var half: Vector2 = Vector2.ONE * _sides[index] * (SHINE_REACH if shining else 0.5)
		extent = extent.merge(Rect2(_stars[index] - half, half * 2.0))
	return extent

# The radius of each of the twin moons' discs: the size at which the chart's circle runs through
# the four tips of the two.
func moon_round() -> float:
	var tip: Vector2 = Widgets.crescent_tip()
	return orbit_round / Vector2(MOON_APART * 0.5 + tip.x, tip.y).length()

# The part of the sky a constellation is cast in, from the chart's middle, in pixels.
func field() -> Rect2:
	return Rect2(sign_field.position * orbit_round, sign_field.size * orbit_round)

# The part of that field whatever stands in front of the chart covers, from its middle, in pixels.
func cover() -> Rect2:
	return Rect2(sign_cover.position * orbit_round, sign_cover.size * orbit_round)

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through, and draws again whenever the chart changes size.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)
	pass

# Counts the time since the sign's line reached each of its stars, while any of them is still
# turning in, and rests once all of them stand.
func _process(delta: float) -> void:
	var turning: bool = _drawn < 1.0
	for index: int in range(_since.size()):
		if _held_back or _drawn < _reached[index]:
			continue
		_since[index] = maxf(_since[index], 0.0) + delta
		turning = turning or _since[index] < SPIN_TIME
	queue_redraw()
	if not turning:
		set_process(false)
	pass

# Redraws in the new inks when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the chart: the meridian, the twin moons, the circle round them, then as many of the
# sign's lines as have been drawn and the stars they have reached.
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
	if orbit:
		_draw_orbit(middle, line)
	_draw_sign(middle, line)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Where the chart's middle stands in its own rect.
func _middle() -> Vector2:
	return size * anchor

# The outline of one of the twin moons, left (-1) or right (1) of the middle.
func _crescent(middle: Vector2, way: float) -> PackedVector2Array:
	var around: float = moon_round()
	return Widgets.crescent_points(middle + Vector2(way * around * MOON_APART * 0.5, 0.0),
			around, way, ARC_STEPS)

# Draws the chart's circle as two arcs, one either side, broken at its top and at its foot
# (`BREAK` degrees each), with a small ring standing in each break where the meridian crosses;
# or whole, where the page asks for no breaks.
func _draw_orbit(middle: Vector2, line: Color) -> void:
	if not breaks:
		draw_arc(middle, orbit_round, 0.0, TAU, ARC_STEPS * 2, line, LINE, true)
		return
	var open: float = deg_to_rad(BREAK) * 0.5
	for side: float in [0.0, PI]:
		draw_arc(middle, orbit_round, side - PI * 0.5 + open, side + PI * 0.5 - open, ARC_STEPS,
				line, LINE, true)
		draw_arc(middle + Vector2.from_angle(side + PI * 0.5) * orbit_round, RING_ROUND, 0.0,
				TAU, 16, line, LINE, true)
	pass

# Casts the constellation of the chart's key, always the same for one key (`_strung()`), turned
# about when its first star is asked for on the left and would stand on the right: cast again in
# the mirror of the field and of what covers it, then turned back, so that no star of it lands
# behind what the chart's cover hides; and strung from the other end if that still leads from the
# right.
func _cast() -> void:
	_stars.clear()
	_sides.clear()
	if _key.is_empty():
		return
	var found: Array[Vector2] = _strung(field(), cover())
	if _lead_left and not found.is_empty() and found[0].x > 0.0:
		found = _strung(_turned(field()), _turned(cover()))
		for index: int in range(found.size()):
			found[index].x = -found[index].x
		if found[0].x > 0.0:
			found.reverse()
	for index: int in range(found.size()):
		_stars.append(found[index])
		_sides.append(STAR_SIDES[mini(index, STAR_SIDES.size() - 1)])
	_measure()
	pass

# Works out how far along the sign each star stands, as a share of the whole length of its
# lines (the first at none of it, the last at all of it), and has none of them come yet.
func _measure() -> void:
	_reached.clear()
	_since.clear()
	var along: float = 0.0
	for index: int in range(_stars.size()):
		along += _stars[index].distance_to(_stars[index - 1]) if index > 0 else 0.0
		_reached.append(along)
		_since.append(-1.0)
	for index: int in range(_reached.size()):
		_reached[index] = _reached[index] / along if along > 0.0 else 0.0
	pass

# Has every star of the sign stand as it stands, with no turning in.
func _settle() -> void:
	for index: int in range(_since.size()):
		_since[index] = SPIN_TIME
	pass

# A part of the chart turned about its upright middle.
func _turned(part: Rect2) -> Rect2:
	return Rect2(-part.end.x, part.position.y, part.size.x, part.size.y)

# The stars of the chart's key in a part of the sky, less what is covered there, in the order
# they are strung: so many stars, each set at random in the field until it stands inside the
# circle, clear of its line, out from behind what covers the field and apart from the others;
# then widened until it reaches as far to one side of the chart's middle as to the other
# (`_balance()`), and strung along the field's longer side, from either end, the first the
# largest.
func _strung(open: Rect2, veiled: Rect2) -> Array[Vector2]:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash(String(_key))
	var count: int = dice.randi_range(STARS_FEWEST, STARS_MOST)
	var reach: float = orbit_round - STAR_CLEAR
	var found: Array[Vector2] = []
	for index: int in range(count):
		for attempt: int in range(CAST_TRIES):
			var spot: Vector2 = open.position + Vector2(dice.randf(), dice.randf()) * open.size
			if spot.length() <= reach and not veiled.has_point(spot) \
					and not _crowded(found, spot):
				found.append(spot)
				break
	var upright: bool = open.size.y >= open.size.x
	var backwards: bool = dice.randf() < 0.5
	_balance(found, upright, open, veiled)
	found.sort_custom(func(one: Vector2, other: Vector2) -> bool:
			var before: bool = one.y < other.y if upright else one.x < other.x
			return before != backwards)
	return found

# Widens a sign that reaches further to one side of the chart's middle than to the other, along
# the field's longer side: the stars on its short side move out together until it reaches as far
# that way as the other, or as far as the circle and the field let them, so a sign stands evenly
# about whoever it crowns. A sign all on one side stays as it was cast, and so does one whose
# stars would be moved behind what covers the field.
func _balance(found: Array[Vector2], upright: bool, open: Rect2, veiled: Rect2) -> void:
	var axis: int = Vector2.AXIS_Y if upright else Vector2.AXIS_X
	var near: float = 0.0
	var far: float = 0.0
	for spot: Vector2 in found:
		near = maxf(near, -spot[axis])
		far = maxf(far, spot[axis])
	if near <= 0.0 or far <= 0.0:
		return
	var way: float = 1.0 if far < near else -1.0
	var edge: float = open.end[axis] if way > 0.0 else -open.position[axis]
	var reach: float = orbit_round - STAR_CLEAR
	var push: float = absf(near - far)
	for spot: Vector2 in found:
		if spot[axis] * way > 0.0:
			var room: float = sqrt(maxf(reach * reach - spot[1 - axis] * spot[1 - axis], 0.0))
			push = minf(push, minf(room, edge) - absf(spot[axis]))
	var step: Vector2 = Vector2.ZERO
	step[axis] = way * maxf(push, 0.0)
	for spot: Vector2 in found:
		if spot[axis] * way > 0.0 and veiled.has_point(spot + step):
			return
	for index: int in range(found.size()):
		if found[index][axis] * way > 0.0:
			found[index] += step
	pass

# Whether a spot stands too near a star already set.
func _crowded(found: Array[Vector2], spot: Vector2) -> bool:
	for other: Vector2 in found:
		if other.distance_to(spot) < STAR_APART:
			return true
	return false

# Draws the constellation: the lines from star to star as far as they have been drawn, and each
# star once the line has reached it, the first in its bearer's colour.
func _draw_sign(middle: Vector2, line: Color) -> void:
	if _stars.is_empty() or _held_back:
		return
	var star: Color = get_theme_color(&"star", &"SkyChart")
	var whole: float = 0.0
	for index: int in range(1, _stars.size()):
		whole += _stars[index].distance_to(_stars[index - 1])
	var reach: float = whole * _drawn
	var along: float = 0.0
	for index: int in range(_stars.size()):
		var spot: Vector2 = middle + _stars[index]
		if index > 0:
			var step: float = _stars[index].distance_to(_stars[index - 1])
			if along < reach:
				var last: Vector2 = middle + _stars[index - 1]
				draw_line(last, last.lerp(spot, clampf((reach - along) / maxf(step, 1.0), 0.0,
						1.0)), line, LINE, true)
			along += step
		if _drawn >= _reached[index]:
			_draw_star(index, spot, star)
	pass

# Draws one star of the sign where it stands, turned and grown as far as it has come: out of
# nothing and `SPIN` round as the line reaches it, fast at first, to its whole size and its own
# way up `SPIN_TIME` later. The first is drawn in its bearer's colour when it has one, with the
# two rays of a star that shines, which open out of it over the first of the sign's drawing.
func _draw_star(index: int, spot: Vector2, ink: Color) -> void:
	var left: float = 1.0 - clampf(_since[index] / SPIN_TIME, 0.0, 1.0)
	var grown: float = 1.0 - left * left * left
	if grown < 0.05:
		return
	var own: bool = index == 0 and _lead.a > 0.0
	draw_set_transform(spot, SPIN * (1.0 - grown), Vector2.ONE * grown)
	draw_colored_polygon(Widgets.star_points(Vector2.ZERO, _sides[index]), _lead if own else ink)
	if own and _shines and _drawn > 0.0:
		var opened: float = minf(_drawn / SHINE_SHARE, 1.0)
		for way: Vector2 in [Vector2.RIGHT, Vector2.DOWN]:
			var ray: Vector2 = way * _sides[index] * SHINE_REACH * opened
			draw_line(-ray, ray, _lead, LINE, true)
	draw_set_transform(Vector2.ZERO)
	pass

# Shows a share of the constellation's lines, from its first star, and has the stars it reaches
# turn in.
func _draw_share(share: float) -> void:
	_drawn = share
	set_process(true)
	queue_redraw()
	pass
