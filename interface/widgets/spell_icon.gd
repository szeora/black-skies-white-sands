class_name SpellIcon
extends Control

# One spell's picture, square, on a dark well: the picture the studio draws from the spell's
# own effects (SpellStudio), which arrives a few frames after it is asked for. It shows a
# plan, so the same spell under another ring is another picture; none shows the well alone.
# Its ink is the theme's (`SkinMaker._drawings()`, the spell bar's well).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"SpellBar"

# -------------------------------------------------------------------------------------------------

var plan: SpellPlan = null

var _picture: Texture2D = null

# =================================================================================================
# METHODS
# =================================================================================================

# The picture of a plan, so many pixels a side.
static func of(shown: SpellPlan, side: float) -> SpellIcon:
	var made: SpellIcon = SpellIcon.new()
	made.custom_minimum_size = Vector2.ONE * side
	made.show_plan(shown)
	return made

# Shows a plan's picture, or the well alone for none or one that is not sound.
func show_plan(shown: SpellPlan) -> void:
	if _picture != null and _picture.changed.is_connected(queue_redraw):
		_picture.changed.disconnect(queue_redraw)
	plan = shown
	_picture = SpellStudio.picture_of(shown)
	if _picture != null:
		_picture.changed.connect(queue_redraw)
	queue_redraw()
	pass

# The picture shown, or none.
func picture() -> Texture2D:
	return _picture

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Redraws when it is given another size or another theme.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the well, and on it the spell's picture.
func _draw() -> void:
	var side: float = minf(size.x, size.y)
	var plate: Rect2 = Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
	draw_rect(plate, get_theme_color(&"well", KIND))
	if _picture != null:
		draw_texture_rect(_picture, plate, false)
	pass
