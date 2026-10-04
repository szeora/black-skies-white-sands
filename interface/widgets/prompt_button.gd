class_name PromptButton
extends Button

# A button that names the key which presses it, on a pill, before its words: End Turn and
# Empower on the battle menu. Both are drawn from the theme of the ground it stands on, so it
# turns over with it. Its own `text` stays empty; what it says is `words`.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GAP: float = 10.0
const FADED: float = 0.5

# -------------------------------------------------------------------------------------------------

var prompt: String = ""
var words: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Names the key and the words, widening the button to hold them (a button sizes itself by its
# own text, which this one leaves empty).
func say(key_name: String, said: String) -> void:
	prompt = key_name
	words = said
	_fit()
	queue_redraw()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Redraws in the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		_fit()
		queue_redraw()
	pass

# Draws the key on its pill and the words beside it, centred, faded while it cannot be pressed.
func _draw() -> void:
	var cap: StyleBox = get_theme_stylebox(&"normal", &"KeyCap")
	var cap_face: Font = get_theme_font(&"font", &"KeyCap")
	var cap_points: int = get_theme_font_size(&"font_size", &"KeyCap")
	var face: Font = get_theme_font(&"font")
	var points: int = get_theme_font_size(&"font_size")
	var fade: float = FADED if disabled else 1.0
	var pill: Vector2 = _cap_size()
	var wide: float = pill.x + GAP + _words_size().x
	var left: float = floorf((size.x - wide) * 0.5)
	var pill_rect: Rect2 = Rect2(Vector2(left, floorf((size.y - pill.y) * 0.5)), pill)
	draw_style_box(cap, pill_rect)
	var cap_ink: Color = get_theme_color(&"font_color", &"KeyCap")
	draw_string(cap_face, Vector2(pill_rect.position.x + cap.get_margin(SIDE_LEFT),
			pill_rect.position.y + cap.get_margin(SIDE_TOP) + cap_face.get_ascent(cap_points)),
			prompt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, cap_points, Color(cap_ink, fade))
	var ink: Color = get_theme_color(&"font_disabled_color" if disabled else &"font_color")
	var baseline: float = (size.y + face.get_ascent(points) - face.get_descent(points)) * 0.5
	draw_string(face, Vector2(left + pill.x + GAP, baseline), words, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, points, ink)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Widens the button to hold its pill and its words with the plate's room round them.
func _fit() -> void:
	var room: Vector2 = get_theme_stylebox(&"normal").get_minimum_size()
	var inside: Vector2 = _cap_size() + Vector2(GAP + _words_size().x, 0.0)
	inside.y = maxf(inside.y, _words_size().y)
	custom_minimum_size = custom_minimum_size.max(inside + room)
	pass

# The pill's size round the key's name.
func _cap_size() -> Vector2:
	var cap: StyleBox = get_theme_stylebox(&"normal", &"KeyCap")
	var cap_face: Font = get_theme_font(&"font", &"KeyCap")
	var cap_points: int = get_theme_font_size(&"font_size", &"KeyCap")
	return cap_face.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, cap_points) \
			+ cap.get_minimum_size()

# The words' size.
func _words_size() -> Vector2:
	return get_theme_font(&"font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			get_theme_font_size(&"font_size"))
