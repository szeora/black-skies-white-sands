class_name MarkGlyph
extends Control

# A mark (a Principium's, a shape's, an element's) drawn small in the ink of the words beside it:
# the theme's `Note` ink on whatever ground it stands on, so a row that turns over onto the sand
# with the focus turns its marks over with it. A mark draws itself and reads its ink from the
# theme, never from a colour of its own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"Note"

# -------------------------------------------------------------------------------------------------

var mark: Texture2D = null

# =================================================================================================
# METHODS
# =================================================================================================

# A mark so many pixels a side.
static func of(shown: Texture2D, side: float) -> MarkGlyph:
	var made: MarkGlyph = MarkGlyph.new()
	made.mark = shown
	made.custom_minimum_size = Vector2.ONE * side
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Draws again in the new ink whenever its ground changes, or at another size.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_RESIZED:
		queue_redraw()
	pass

# Draws the mark, square and in the middle, in its ground's ink.
func _draw() -> void:
	if mark == null:
		return
	var side: float = minf(size.x, size.y)
	draw_texture_rect(mark, Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side), false,
			get_theme_color(&"font_color", KIND))
	pass
