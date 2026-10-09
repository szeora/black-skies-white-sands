class_name RoomShot
extends RefCounted

# The shot over an acting ally's shoulder while their command screen is up, framed the way
# Expedition 33 frames its menus: close behind the ally and to their right, the ally standing large
# at the bottom left of the frame, the screen just right of them, and every enemy in view. It is
# found by trying shots from the closest out — nearer seats first, at each seat one with no other
# ally in it before one that shows them (out to `ALONE_BACK`), then steeper looks down, then turns
# to either side, then the screen higher and higher beside the ally (`RISES`: up to three quarters
# of a metre, which is what lets a near, level seat keep the screen over the party's cards), then a
# smaller screen — and taking the first in which the ally's head is in the frame's lower left (left
# of `SITTER_RIGHT`, under `SITTER_ROOF`: Roberto, October 2026, after a search that put being
# alone in the shot first turned the camera and slid the ally toward the middle), the screen stands
# whole between the turn order and the party's cards (`ROOF`, `FLOOR`) and clear of the ally, every
# enemy stands whole in frame under the turn order, plate and intent included, and none of them
# falls under the screen or within `GAP` of it. Everything is in the battle stage's own space; the
# camera carries it into the world.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BACKS: Array[float] = [4.0, 4.5, 5.0, 6.0, 8.0, 10.0, 13.0, 16.0, 20.0, 26.0]
const LOOKS_DOWN: Array[float] = [8.0, 10.0, 12.0, 14.0, 16.0, 18.0, 20.0]
const TURNS: Array[float] = [0.0, 6.0, -6.0, 12.0, 18.0, -12.0, 24.0, 30.0]
const RISES: Array[float] = [0.0, 0.25, 0.5, 0.75]
const SCALES: Array[float] = [1.0, 0.9, 0.8]
const ALONE_BACK: float = 8.0
const ROOF: float = 0.17
const FOE_ROOF: float = 0.125
const FLOOR: float = 0.86
const EDGE: float = 0.02
const GAP: float = 12.0
const SITTER_HALF: float = 0.35
const SITTER_RIGHT: float = 0.25
const SITTER_ROOF: float = 0.4
const WAIST_SHARE: float = 0.5
const CHEST_SHARE: float = 0.6
const NEAREST: float = 0.25
const AIM_REACH: float = 10.0
const OUT_OF_FRAME: Vector2 = Vector2(-9.0, -9.0)

# -------------------------------------------------------------------------------------------------

var here: Vector3 = Vector3.ZERO
var stature: float = 1.8
var way: Vector3 = Vector3.FORWARD
var foe_feet: PackedVector3Array = []
var foe_heights: PackedFloat32Array = []
var foe_halves: PackedFloat32Array = []
var foe_labels: PackedVector2Array = []
var mates: PackedVector3Array = []
var board_used: Vector2 = Vector2(260.0, 240.0)
var frame: Vector2 = Vector2(1920.0, 1080.0)
var fov: float = 55.0

var side: float = 1.0
var side_grow: float = 0.15
var high: float = 1.9
var high_grow: float = 0.25
var board_aside: float = 0.45
var board_rise: float = 1.55
var board_ahead: float = 0.6
var board_turn: float = 16.0

var seat: Vector3 = Vector3.ZERO
var aim: Vector3 = Vector3.FORWARD
var board: Transform3D = Transform3D.IDENTITY
var metres: float = 0.003
var fits: bool = false

var _ahead: Vector3 = Vector3.FORWARD
var _across: Vector3 = Vector3.RIGHT
var _upward: Vector3 = Vector3.UP
var _tall: float = 0.5
var _wide: float = 0.9

# =================================================================================================
# METHODS
# =================================================================================================

# Finds the closest shot that fits and keeps it in `seat`, `aim`, `board` and `metres`; when none
# fits, keeps the farthest and steepest unturned one and says so.
func solve() -> bool:
	_tall = tan(deg_to_rad(fov) * 0.5)
	_wide = _tall * frame.x / maxf(frame.y, 1.0)
	fits = _search()
	if not fits:
		_try(BACKS.back(), LOOKS_DOWN.back(), 0.0, false, true)
	return fits

# Tries every shot in order, closest first, at each seat alone before in company, and keeps the
# first that fits.
func _search() -> bool:
	for back: float in BACKS:
		for alone: bool in [true, false]:
			if alone and back > ALONE_BACK:
				continue
			for down: float in LOOKS_DOWN:
				for turn: float in TURNS:
					if _try(back, down, turn, alone):
						return true
	return false

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Tries one shot: a seat drawn back so far, looking down so steeply and turned so far (degrees,
# positive right), with the screen at each height and scale in turn. Keeps the first that fits
# and says so, or keeps the plainest anyway when forced.
func _try(back: float, down: float, turn: float, alone: bool, forced: bool = false) -> bool:
	var look: Vector3 = way.rotated(Vector3.UP, -deg_to_rad(turn))
	var tilt: float = deg_to_rad(down)
	var eye: Vector3 = here - way * back + way.cross(Vector3.UP) * (side + side_grow * back) \
			+ Vector3.UP * (high + high_grow * back)
	_ahead = (look * cos(tilt) + Vector3.DOWN * sin(tilt)).normalized()
	_across = _ahead.cross(Vector3.UP).normalized()
	_upward = _across.cross(_ahead)
	var sitter: Rect2 = _upper_box(eye)
	var top: Vector2 = _share(eye, here + Vector3.UP * stature)
	var fine: bool = forced or (_inside(top, EDGE, SITTER_ROOF, SITTER_RIGHT, 1.0 - EDGE))
	if fine and alone and not forced:
		for chest: Vector3 in mates:
			if _inside(_share(eye, chest), 0.0, 0.0, 1.0, 1.0):
				fine = false
				break
	var foes: Array[Rect2] = []
	if fine and not forced:
		for index: int in range(foe_feet.size()):
			var covered: Rect2 = _foe_box(eye, index)
			if not _inside(covered.position, EDGE, FOE_ROOF, 1.0 - EDGE, 1.0 - EDGE) \
					or not _inside(covered.end, EDGE, FOE_ROOF, 1.0 - EDGE, 1.0 - EDGE):
				fine = false
				break
			foes.append(covered.grow_individual(GAP / frame.x, GAP / frame.y, GAP / frame.x,
					GAP / frame.y))
	if not fine:
		return false
	for lift: float in RISES:
		var screen: Transform3D = _board_frame(eye, look, lift)
		var reach: float = (screen.origin - eye).dot(_ahead)
		for scale: float in SCALES:
			var span: float = reach * 2.0 * _tall / maxf(frame.y, 1.0) * scale
			if forced or _board_fits(_board_box(eye, screen, span), sitter, foes):
				seat = eye
				aim = eye + _ahead * AIM_REACH
				board = screen
				metres = span
				return true
	return false

# Whether the screen, seen at a share of the frame, stands whole between the turn order and the
# party's cards, clear of the ally and of every enemy.
func _board_fits(box: Rect2, sitter: Rect2, foes: Array[Rect2]) -> bool:
	if not _inside(box.position, EDGE, ROOF, 1.0 - EDGE, FLOOR) \
			or not _inside(box.end, EDGE, ROOF, 1.0 - EDGE, FLOOR) or box.intersects(sitter):
		return false
	for foe: Rect2 in foes:
		if box.intersects(foe):
			return false
	return true

# Where the screen stands for a seat: its top left corner just right of the ally and a little
# ahead of them at their shoulder, raised so far over it, facing the seat and turned so its far
# side runs away.
func _board_frame(eye: Vector3, look: Vector3, lift: float) -> Transform3D:
	var corner: Vector3 = here + look.cross(Vector3.UP) * board_aside + look * board_ahead \
			+ Vector3.UP * (board_rise + lift)
	var facing: Basis = Basis(_across, _upward, -_ahead) \
			* Basis(Vector3.UP, deg_to_rad(board_turn))
	var screen: Transform3D = Transform3D(facing.orthonormalized(), corner)
	return screen if (corner - eye).dot(_ahead) > NEAREST else Transform3D(facing, eye)

# The share of the frame the used part of the screen covers from a seat.
func _board_box(eye: Vector3, screen: Transform3D, span: float) -> Rect2:
	var wide: Vector3 = screen.basis.x * board_used.x * span
	var tall: Vector3 = -screen.basis.y * board_used.y * span
	var box: Rect2 = Rect2(_share(eye, screen.origin), Vector2.ZERO)
	for corner: Vector3 in [screen.origin + wide, screen.origin + tall,
			screen.origin + wide + tall]:
		box = box.expand(_share(eye, corner))
	return box

# The share of the frame one enemy covers from a seat: its body, and over its head its plate and
# intent at their own size on screen.
func _foe_box(eye: Vector3, index: int) -> Rect2:
	var feet: Vector3 = foe_feet[index]
	var box: Rect2 = _body_box(eye, feet, foe_heights[index], foe_halves[index])
	var head: Vector2 = _share(eye, feet + Vector3.UP * foe_heights[index])
	var label: Vector2 = foe_labels[index] / frame
	if label.x > 0.0:
		box = box.merge(Rect2(head.x - label.x * 0.5, head.y - label.y, label.x, label.y))
	return box

# The share of the frame the ally's upper body covers from their own seat: from the waist to the
# head and `SITTER_HALF` either side. Their feet stand so near the lens, and so far below it, that
# a box round them spreads wide across the frame where nothing of them is seen.
func _upper_box(eye: Vector3) -> Rect2:
	var aside: Vector3 = _across * SITTER_HALF
	var waist: Vector3 = here + Vector3.UP * stature * WAIST_SHARE
	var head: Vector3 = here + Vector3.UP * stature
	var box: Rect2 = Rect2(_share(eye, waist), Vector2.ZERO)
	for point: Vector3 in [waist - aside, waist + aside, head - aside, head + aside]:
		box = box.expand(_share(eye, point))
	return box

# The share of the frame a standing body covers from a seat: from its feet to its head and a
# half width either side.
func _body_box(eye: Vector3, feet: Vector3, tall: float, half: float) -> Rect2:
	var aside: Vector3 = _across * half
	var head: Vector3 = feet + Vector3.UP * tall
	var box: Rect2 = Rect2(_share(eye, feet), Vector2.ZERO)
	for point: Vector3 in [feet - aside, feet + aside, head - aside, head + aside]:
		box = box.expand(_share(eye, point))
	return box

# Where a point is seen from a seat, as a share of the frame's width and height from its top
# left; well out of frame for a point behind or beside the seat.
func _share(eye: Vector3, point: Vector3) -> Vector2:
	var reach: Vector3 = point - eye
	var depth: float = reach.dot(_ahead)
	if depth < NEAREST:
		return OUT_OF_FRAME
	return Vector2(0.5 + reach.dot(_across) / depth / (2.0 * _wide),
			0.5 - reach.dot(_upward) / depth / (2.0 * _tall))

# Whether a share of the frame lies within bounds.
func _inside(point: Vector2, left: float, top: float, right: float, bottom: float) -> bool:
	return point.x >= left and point.x <= right and point.y >= top and point.y <= bottom
