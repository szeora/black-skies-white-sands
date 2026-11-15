class_name SpellBar
extends Control

# The four spells the leader has ready, at the bottom left of the screen (Roberto, November
# 2026, who moved them there from the foot of its middle, where a boss's bar stands): a slot
# each, laid out as the D-pad that casts them is, Up over Left and Right over Down. A slot
# shows its spell's picture, drawn from the spell's own effects as the leader would cast it
# now (SpellStudio), so a ring put on changes it; the pictures are asked for anew a few times
# a second, which costs nothing when nothing changed. While its cooldown runs the picture is
# faint, the part of the slot still to wait is covered from the top, and the seconds left
# stand on it; an empty slot is its well alone. It draws itself, flat, and reads its inks
# from the theme (`SkinMaker._drawings()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"SpellBar"
const FIGURE_STYLE: StringName = &"Tally"
const SIDE: float = 44.0
const GAP: float = 4.0
const PLACES: Array[Vector2] = [Vector2(1.0, 2.0), Vector2(1.0, 0.0), Vector2(2.0, 1.0),
		Vector2(0.0, 1.0)]
const LOOK_EVERY: float = 0.5

# -------------------------------------------------------------------------------------------------

var book: SpellBook = null

var _pictures: Array[Texture2D] = [null, null, null, null]
var _shown: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _looked: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the spells of a mage's book, and follows its cooldowns.
func watch(spells: SpellBook) -> void:
	if book != null and book.changed.is_connected(_look_again):
		book.changed.disconnect(_look_again)
	book = spells
	if book != null:
		book.changed.connect(_look_again)
	visible = book != null
	_look_again()
	pass

# Whether any spell of the book is still resting.
func resting() -> bool:
	if book == null:
		return false
	for slot: int in range(SpellBook.SLOTS):
		if book.cooldown_left(slot) > 0.0:
			return true
	return false

# Where one slot stands in the bar.
func slot_rect(slot: int) -> Rect2:
	return Rect2(PLACES[slot] * (SIDE + GAP), Vector2(SIDE, SIDE))

# The picture a slot shows: its spell's, as its mage would cast it now; none for an empty slot.
func picture_of(slot: int) -> Texture2D:
	return _pictures[slot] if slot >= 0 and slot < _pictures.size() else null

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes no part in the pointer's doings.
func _ready() -> void:
	custom_minimum_size = Vector2.ONE * (SIDE * 3.0 + GAP * 2.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Draws again whenever a cooldown has moved, and looks at the spells' pictures again every
# little while.
func _process(delta: float) -> void:
	if not is_instance_valid(book):
		return
	_looked += delta
	if _looked >= LOOK_EVERY:
		_look_again()
	for slot: int in range(SpellBook.SLOTS):
		var left: float = book.cooldown_left(slot)
		if not is_equal_approx(left, _shown[slot]):
			_shown[slot] = left
			queue_redraw()
	pass

# Draws the four slots: each its well, its spell's picture, and what its cooldown covers.
func _draw() -> void:
	if not is_instance_valid(book):
		return
	var well: Color = get_theme_color(&"well", KIND)
	var cover: Color = get_theme_color(&"cover", KIND)
	var ink: Color = get_theme_color(&"figure", KIND)
	var faint: float = get_theme_constant(&"resting", KIND) / 100.0
	var face: Font = get_theme_font(&"font", FIGURE_STYLE)
	var points: int = get_theme_font_size(&"font_size", FIGURE_STYLE)
	for slot: int in range(SpellBook.SLOTS):
		var place: Rect2 = slot_rect(slot)
		draw_rect(place, well)
		if _pictures[slot] == null:
			continue
		var share: float = book.cooldown_share(slot)
		draw_texture_rect(_pictures[slot], place, false,
				Color(1.0, 1.0, 1.0, faint if share > 0.0 else 1.0))
		if share <= 0.0:
			continue
		draw_rect(Rect2(place.position, Vector2(place.size.x, place.size.y * share)), cover)
		var figure: String = str(ceili(book.cooldown_left(slot)))
		var wide: float = face.get_string_size(figure, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
				points).x
		draw_string(face, place.position + Vector2((place.size.x - wide) * 0.5,
				(place.size.y + face.get_ascent(points) - face.get_descent(points)) * 0.5),
				figure, HORIZONTAL_ALIGNMENT_LEFT, -1.0, points, ink)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Asks for every slot's picture again, as its mage would cast its spell now, and draws again
# when one is another picture or the one it has is filled in.
func _look_again() -> void:
	_looked = 0.0
	for slot: int in range(SpellBook.SLOTS):
		var plan: SpellPlan = book.plan_at(slot) if is_instance_valid(book) else null
		var now: Texture2D = SpellStudio.picture_of(plan)
		if now == _pictures[slot]:
			continue
		if _pictures[slot] != null and _pictures[slot].changed.is_connected(queue_redraw):
			_pictures[slot].changed.disconnect(queue_redraw)
		_pictures[slot] = now
		if now != null:
			now.changed.connect(queue_redraw)
	queue_redraw()
	pass
