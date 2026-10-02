class_name Badge
extends Control

# One mark of something a unit carries, or a keyword's colour: a disc in its own colour with a
# letter in it, or the thing's own picture once one is drawn (`icon` on an Element or a
# Condition), so the art drops in without the interface changing. Its meaning shows on hover.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LETTER_SHARE: float = 0.72
const LIGHT_TINT: float = 0.5

# -------------------------------------------------------------------------------------------------

@export var tint: Color = Color.WHITE
@export var letter: String = ""
@export var icon: Texture2D = null
@export var diameter: float = 16.0

# =================================================================================================
# METHODS
# =================================================================================================

# A badge of one colour and size, with a letter or a picture and its meaning on hover.
static func of(shade: Color, side: float, initial: String = "", picture: Texture2D = null,
		meaning: String = "") -> Badge:
	var made: Badge = Badge.new()
	made.tint = shade
	made.diameter = side
	made.letter = initial
	made.icon = picture
	made.tooltip_text = meaning
	made.mouse_filter = Control.MOUSE_FILTER_PASS if not meaning.is_empty() \
			else Control.MOUSE_FILTER_IGNORE
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# As large as its disc.
func _get_minimum_size() -> Vector2:
	return Vector2.ONE * diameter

# Draws the picture, or the disc and its letter in whichever ink reads on that colour.
func _draw() -> void:
	var square: Rect2 = Rect2((size - Vector2.ONE * diameter) * 0.5, Vector2.ONE * diameter)
	if icon != null:
		draw_texture_rect(icon, square, false)
		return
	draw_circle(square.get_center(), diameter * 0.5, tint, true, -1.0, true)
	if letter.is_empty():
		return
	var face: Font = get_theme_font(&"font", &"Tag")
	var points: int = int(diameter * LETTER_SHARE)
	var ink: Color = Palette.INK if tint.get_luminance() > LIGHT_TINT else Palette.MOON
	var baseline: float = square.get_center().y + (face.get_ascent(points)
			- face.get_descent(points)) * 0.5
	draw_string(face, Vector2(square.position.x, baseline), letter, HORIZONTAL_ALIGNMENT_CENTER,
			diameter, points, ink)
	pass
