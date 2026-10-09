class_name WordGlow
extends Control

# A soft light behind a button's words, for words that stand on the world itself with nothing
# under them: the title's choices, ink on sand that the dunes' shade runs across (Roberto,
# October 2026: words alone on the sand were not marked out enough; a glow or a blurred shadow).
# It is a haze and not a shape (`word_glow.gdshader`): a line of light lying along the words
# and trailing off level past their ends, as the dunes behind it run, with no edge anywhere, so
# the shade thins out toward the words and nothing reads as a patch laid on the sand. The first one
# was the words' own outline grown outward, which he found too sharp and too little a part of
# the background ("more blurry and more aligned to the background"). No box and no band; it is
# drawn behind its button and only while the button is at rest, the one in focus standing on
# its plate. Its ink is the theme's (`WordGlow.glow`, SkinMaker: the ground's own light), so it
# turns over with its ground.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PAINT: Shader = preload("res://interface/widgets/word_glow.gdshader")

const SPREAD: float = 26.0
const ALONG: float = 3.0
const REACH: float = 3.0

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

# The box the words stand in, in the glow's own rect: a button's words stand in the very middle
# of it (the centred choice's margins are matched either side for that).
func words_box() -> Rect2:
	var face: Font = _words.get_theme_font(&"font")
	var high: int = _words.get_theme_font_size(&"font_size")
	var box: Vector2 = face.get_string_size(_words.atr(_words.text), HORIZONTAL_ALIGNMENT_LEFT,
			-1.0, high)
	return Rect2((size - box) * 0.5, box)

# =================================================================================================
# HOOKS
# =================================================================================================

# Fills its button, lets the pointer through, and draws again whenever the button takes or
# loses the focus or the pointer. It is drawn a layer under its button and under every button
# beside it: the light reaches past its own row, and would lie over a neighbour's plate.
func _ready() -> void:
	_words = get_parent() as Button
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = -1
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = PAINT
	material = paint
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

# Draws the glow: tells the shader where the words stand and in what ink, and gives it room to
# draw in out to where the light is gone (`REACH` spreads past the line of light).
func _draw() -> void:
	if not glowing():
		return
	var box: Rect2 = words_box()
	var paint: ShaderMaterial = material as ShaderMaterial
	paint.set_shader_parameter(&"ink", get_theme_color(&"glow", &"WordGlow"))
	paint.set_shader_parameter(&"middle", box.get_center())
	paint.set_shader_parameter(&"words", box.size * 0.5)
	paint.set_shader_parameter(&"spread", SPREAD)
	paint.set_shader_parameter(&"along", ALONG)
	draw_rect(box.grow_individual(SPREAD * ALONG * REACH, SPREAD * REACH,
			SPREAD * ALONG * REACH, SPREAD * REACH), Color.WHITE)
	pass
