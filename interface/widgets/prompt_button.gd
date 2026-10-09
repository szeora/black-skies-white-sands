class_name PromptButton
extends Button

# A button that names the key which presses it, on a pill, before its words: End Turn and
# Empower on the battle menu, Back, Load and Delete on the menus, Continue after a fight. Both are
# drawn from the theme of the ground it stands on, so it turns over with it. Its own `text` stays
# empty; what it says is `words`. Given the action it answers to (name_key()), it names that key
# again by itself whenever the player picks up the other device, as a KeyCap does.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GAP: float = 10.0
const FADED: float = 0.5

# -------------------------------------------------------------------------------------------------

var prompt: String = ""
var words: String = ""
var action: StringName = &""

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

# Says the words beside the key of the action the button answers to, for the device in hand,
# and keeps that key named as the device changes.
func name_key(answers_to: StringName, said: String) -> void:
	action = answers_to
	say(Settings.hint_for(action), said)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Listens for the device changing, to name its key again.
func _ready() -> void:
	Settings.device_changed.connect(_on_device_changed)
	pass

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
	var ink: Color = get_theme_color(_ink_name())
	var baseline: float = (size.y + face.get_ascent(points) - face.get_descent(points)) * 0.5
	draw_string(face, Vector2(left + pill.x + GAP, baseline), words, HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, points, ink)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Which of the theme's inks the words take: the barred one, the one for the plate the button
# turns over onto while it is in focus or pointed at, or its own (drawn in its own ink on that
# plate, the words were as pale as the plate and could not be read).
func _ink_name() -> StringName:
	if disabled:
		return &"font_disabled_color"
	if has_focus():
		return &"font_focus_color"
	return &"font_hover_color" if is_hovered() else &"font_color"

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

# The player picked up the other device: the key it answers to is named again.
func _on_device_changed(_pad: bool) -> void:
	if not action.is_empty():
		say(Settings.hint_for(action), words)
	pass
