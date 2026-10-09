class_name SideLabel
extends Control

# A word turned on its side, reading upward: the caption of a row or a group, set in a page's
# margin, where the long edge of what it names has room a level label has not. It is written in
# one of the theme's text styles (`style`, a Label variation, SkinMaker) and says how large it
# is once turned, so a container lays it out rightly, which a Label with its `rotation` set
# does not. One or two words only: a turned word is slow to read.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var words: String = ""
@export var style: StringName = &"Kicker"
@export var capitals: bool = true

# =================================================================================================
# METHODS
# =================================================================================================

# A turned label saying some words in a style.
static func saying(said: String, in_style: StringName = &"Kicker") -> SideLabel:
	var made: SideLabel = SideLabel.new()
	made.words = said
	made.style = in_style
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# As wide as its words are high, and as high as they are long.
func _get_minimum_size() -> Vector2:
	var along: Vector2 = _face().get_string_size(_shown(), HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			_points())
	return Vector2(along.y, along.x)

# Redraws in the new ink when the ground under it turns over or the language changes.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_TRANSLATION_CHANGED:
		update_minimum_size()
		queue_redraw()
	pass

# Writes the words upward, about the middle of whatever room it was given.
func _draw() -> void:
	var face: Font = _face()
	var points: int = _points()
	var along: Vector2 = face.get_string_size(_shown(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, points)
	draw_set_transform(Vector2((size.x - along.y) * 0.5, (size.y + along.x) * 0.5), -PI * 0.5)
	draw_string(face, Vector2(0.0, face.get_ascent(points)), _shown(), HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, points, get_theme_color(&"font_color", style))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The words as they are written: in the player's language, in capitals when it is set so.
func _shown() -> String:
	var said: String = tr(words)
	return said.to_upper() if capitals else said

# The face of the style it is written in.
func _face() -> Font:
	return get_theme_font(&"font", style)

# The size of the style it is written in.
func _points() -> int:
	return get_theme_font_size(&"font_size", style)
