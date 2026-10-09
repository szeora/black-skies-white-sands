class_name WordGlow
extends Control

# A soft light behind a button's words, for words that stand on the world itself with nothing
# under them: the title's choices, ink on sand that the dunes' shade runs across (Roberto,
# October 2026: words alone on the sand were not marked out enough; a glow or a blurred shadow).
# It is the words' own shape grown outward and fading, with no edge anywhere, so the shade
# behind them thins out as it nears each letter and the word stands in a clearing of its
# ground's own light; no box and no band. It is drawn behind its button and only while the
# button is at rest, the one in focus standing on its plate. Its ink is the theme's
# (`WordGlow.glow`, SkinMaker: the ground's own light), so it turns over with its ground.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const REACH: int = 48
const STEPS: int = 12

# -------------------------------------------------------------------------------------------------

var _words: Button = null

# =================================================================================================
# METHODS
# =================================================================================================

# Stands a glow behind a button's words, and returns it.
static func behind(words: Button) -> WordGlow:
	var made: WordGlow = WordGlow.new()
	made.name = "Glow"
	words.add_child(made)
	return made

# Whether the glow is showing: its button is at rest and has words.
func glowing() -> bool:
	return _words != null and not _words.has_focus() and not _words.is_hovered() \
			and not _words.text.is_empty()

# Where the words' baseline starts in the glow's own rect: a button's words stand in the very
# middle of it (the centred choice's margins are matched either side for that).
func words_at() -> Vector2:
	var face: Font = _words.get_theme_font(&"font")
	var high: int = _words.get_theme_font_size(&"font_size")
	var wide: float = face.get_string_size(_shown(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, high).x
	return Vector2((size.x - wide) * 0.5,
			(size.y - face.get_height(high)) * 0.5 + face.get_ascent(high))

# =================================================================================================
# HOOKS
# =================================================================================================

# Fills its button, behind it, lets the pointer through, and draws again whenever the button
# takes or loses the focus or the pointer.
func _ready() -> void:
	_words = get_parent() as Button
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	show_behind_parent = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	if _words == null:
		return
	for change: Signal in [_words.focus_entered, _words.focus_exited, _words.mouse_entered,
			_words.mouse_exited]:
		change.connect(queue_redraw)
	pass

# Redraws in the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the glow: the words' outline, wider and wider, each layer just so faint that together
# they come to the theme's ink right at the letters and fall away from there to nothing at
# `REACH`, ever more gently, so the glow has no edge of its own (layers all equally faint
# showed the outermost as the rim of a blob).
func _draw() -> void:
	if not glowing():
		return
	var face: Font = _words.get_theme_font(&"font")
	var high: int = _words.get_theme_font_size(&"font_size")
	var glow: Color = get_theme_color(&"glow", &"WordGlow")
	var at: Vector2 = words_at()
	var beyond: float = 0.0
	for step: int in range(STEPS, 0, -1):
		var cover: float = glow.a * pow(1.0 - float(step - 1) / float(STEPS), 2.0)
		draw_string_outline(face, at, _shown(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, high,
				roundi(float(REACH * step) / float(STEPS)),
				Color(glow, 1.0 - (1.0 - cover) / (1.0 - beyond)))
		beyond = cover
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The words as the button shows them, in the player's language.
func _shown() -> String:
	return _words.atr(_words.text)
