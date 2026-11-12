class_name Face
extends Control

# One Character's face, square, on a plate of its own: the face the studio draws from their
# model (PortraitStudio), which arrives a few frames after it is asked for and is drawn anew
# when their look changes. Someone the party has not met yet is a black shape on a paler
# plate, who they are kept back (Roberto, November 2026). Its inks are the theme's
# (`SkinMaker._drawings()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"Face"

# -------------------------------------------------------------------------------------------------

var who: Character = null
var met: bool = true

var _picture: Texture2D = null

# =================================================================================================
# METHODS
# =================================================================================================

# The face of a Character, so many pixels a side; `known` false for someone not met yet.
static func of(one: Character, side: float, known: bool = true) -> Face:
	var made: Face = Face.new()
	made.custom_minimum_size = Vector2.ONE * side
	made.show_face(one, known)
	return made

# Shows a Character's face, or their shape alone when they are not known yet.
func show_face(one: Character, known: bool = true) -> void:
	if _picture != null and _picture.changed.is_connected(queue_redraw):
		_picture.changed.disconnect(queue_redraw)
	who = one
	met = known
	_picture = PortraitStudio.face_of(one)
	if _picture != null:
		_picture.changed.connect(queue_redraw)
	queue_redraw()
	pass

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

# Draws the plate, and on it the face, or its black shape for someone not met.
func _draw() -> void:
	var side: float = minf(size.x, size.y)
	var plate: Rect2 = Rect2((size - Vector2.ONE * side) * 0.5, Vector2.ONE * side)
	draw_rect(plate, get_theme_color(&"well" if met else &"unmet_well", KIND))
	if _picture != null:
		draw_texture_rect(_picture, plate, false,
				Color.WHITE if met else get_theme_color(&"unmet", KIND))
	pass
