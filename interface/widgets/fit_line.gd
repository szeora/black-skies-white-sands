class_name FitLine
extends Control

# A line of words set to a width: drawn in one of the theme's styles (its face and its ink) at
# whatever size makes it as wide as it is asked to be (`fit()`), never smaller than `least` nor
# larger than `most`. A second line set this way under a name makes the two a block of one
# width, however many words the second runs to. It keeps the height of its largest size whatever
# size it draws at, the words hanging from its top, so what stands above and under it never
# moves from one bearer to the next.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var style: StringName = &"Flavour"
@export var least: int = 28
@export var most: int = 56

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

# Draws the words from the line's top left, at their size.
func _draw() -> void:
	if words.is_empty() or _points <= 0:
		return
	var face: Font = get_theme_font(&"font", style)
	draw_string(face, Vector2(0.0, face.get_ascent(_points)), words, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, _points, get_theme_color(&"font_color", style))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How wide the words are at a size.
func _wide_at(size_in_points: int) -> float:
	return get_theme_font(&"font", style).get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			size_in_points).x
