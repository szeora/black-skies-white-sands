class_name FitLine
extends Control

# A line of words set to a width: drawn in one of the theme's styles (its face and its ink) at
# whatever size makes it as wide as it is asked to be (`fit()`), never smaller than `least` nor
# larger than `most`. A second line set this way under a name makes the two a block of one
# width, however many words the second runs to. Given the most room it may take instead, it is
# set as large as fits in it (an item's name on the Inventory's horizon). It keeps the height of
# its largest size whatever size it draws at, the words hanging from its top (or standing on its
# foot, `stands`, where a name rests on a line under it), so what stands above and under it
# never moves from one thing shown to the next.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var style: StringName = &"Flavour"
@export var least: int = 28
@export var most: int = 56
@export var stands: bool = false

var words: String = ""

var _points: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Sets the words, at the size that makes them as wide as asked, within the line's two sizes.
func fit(said: String, wide: float) -> void:
	words = said
	var whole: float = _wide_at(most)
	_points = most if whole <= 0.0 else clampi(floori(float(most) * wide / whole), least, most)
	update_minimum_size()
	queue_redraw()
	pass

# The size the words are drawn at.
func points() -> int:
	return _points

# How wide the words are as drawn.
func drawn_wide() -> float:
	return _wide_at(_points) if _points > 0 else 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through to whatever the line stands on.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# As wide as its words are drawn, and as high as its largest size, whatever size that is.
func _get_minimum_size() -> Vector2:
	return Vector2(ceilf(drawn_wide()), ceilf(get_theme_font(&"font", style).get_height(most)))

# Redraws in the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the words from the line's left, at their size: hanging from its top, or standing where
# words of its largest size would stand.
func _draw() -> void:
	if words.is_empty() or _points <= 0:
		return
	var face: Font = get_theme_font(&"font", style)
	var baseline: float = face.get_ascent(most) if stands else face.get_ascent(_points)
	draw_string(face, Vector2(0.0, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, -1.0, _points,
			get_theme_color(&"font_color", style))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How wide the words are at a size.
func _wide_at(size_in_points: int) -> float:
	return get_theme_font(&"font", style).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			size_in_points).x
