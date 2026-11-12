class_name SpellBar
extends Control

# The four spells the leader has ready, at the bottom left of the screen (Roberto, November
# 2026, who moved them there from the foot of its middle, where a boss's bar stands): a slot
# each, laid out as the D-pad
# that casts them is, Up over Left and Right over Down. A spell has no picture and no name: a
# slot shows its recipe, a band a step in its Principium's colour, the first step at the top.
# While its cooldown runs the bands are faint, the part of the slot still to wait is covered
# from the top, and the seconds left stand on it; an empty slot is its well alone. It draws
# itself, flat, and reads its inks from the theme (`SkinMaker._drawings()`); the Principia's
# colours are the tree's own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"SpellBar"
const FIGURE_STYLE: StringName = &"Tally"
const SIDE: float = 44.0
const GAP: float = 4.0
const PLACES: Array[Vector2] = [Vector2(1.0, 2.0), Vector2(1.0, 0.0), Vector2(2.0, 1.0),
		Vector2(0.0, 1.0)]

# -------------------------------------------------------------------------------------------------

var book: SpellBook = null

var _tints: Dictionary[StringName, Color] = {}
var _shown: Array[float] = [0.0, 0.0, 0.0, 0.0]

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the spells of a mage's book, and follows its cooldowns.
func watch(spells: SpellBook) -> void:
	if book != null and book.changed.is_connected(queue_redraw):
		book.changed.disconnect(queue_redraw)
	book = spells
	if book != null:
		book.changed.connect(queue_redraw)
	visible = book != null
	queue_redraw()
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

# The colours a slot's bands are drawn in, the first step's first; none for an empty slot.
func bands_of(slot: int) -> Array[Color]:
	var found: Array[Color] = []
	var spell: Spell = book.spell_at(slot) if is_instance_valid(book) else null
	if spell != null:
		for step: StringName in spell.steps:
			found.append(_tints.get(step, Color.WHITE))
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns the Principia's colours, and takes no part in the pointer's doings.
func _ready() -> void:
	for home: Principium in SkillTree.tree().principia:
		_tints[home.key] = home.tint
	custom_minimum_size = Vector2.ONE * (SIDE * 3.0 + GAP * 2.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Draws again whenever a cooldown has moved.
func _process(_delta: float) -> void:
	if not is_instance_valid(book):
		return
	for slot: int in range(SpellBook.SLOTS):
		var left: float = book.cooldown_left(slot)
		if not is_equal_approx(left, _shown[slot]):
			_shown[slot] = left
			queue_redraw()
	pass

# Draws the four slots: each its well, its spell's bands, and what its cooldown covers.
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
		var bands: Array[Color] = bands_of(slot)
		draw_rect(place, well)
		if bands.is_empty():
			continue
		var share: float = book.cooldown_share(slot)
		var high: float = place.size.y / float(bands.size())
		for index: int in range(bands.size()):
			var tone: Color = bands[index]
			tone.a = faint if share > 0.0 else 1.0
			draw_rect(Rect2(place.position.x, roundf(place.position.y + high * float(index)),
					place.size.x, ceilf(high)).intersection(place), tone)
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
