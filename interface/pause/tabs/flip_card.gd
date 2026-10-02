class_name FlipCard
extends Button

# One of a Character's cards on the Party page, after the old class cards (documents/references):
# a race, a class or an archetype. Its front is that thing's own picture under its name, with
# what kind of card it is along the foot; its back is everything it gives, written out (the
# attributes, the passive, the Actions with their Power). It shows its front, and turns over to
# its back while the focus or the pointer is on it, and back again when they leave. A card with
# no picture yet stands on a placeholder in its colour, marked as one.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WIDE: float = 248.0
const HIGH: float = 344.0
const FLIP_TIME: float = 0.12
const TITLE_TEXT: int = 20
const KIND_TEXT: int = 12
const BACK_TEXT: int = 14
const INITIAL_TEXT: int = 96
const FACE_TINT: Color = Color(0.1, 0.08, 0.15, 0.97)
const TEXT_TINT: Color = Color(0.9, 0.9, 0.94)
const FAINT_TINT: Color = Color(0.64, 0.62, 0.72)
const FOCUS_EDGE: Color = Palette.GOLD

# -------------------------------------------------------------------------------------------------

var title: String = ""
var kind: String = ""
var back_text: String = ""

var _front: PanelContainer = null
var _back: PanelContainer = null
var _art: TextureRect = null
var _stand_in: ColorRect = null
var _initial: Label = null
var _called: Label = null
var _kind_line: Label = null
var _words: RichTextLabel = null
var _turned: bool = false
var _turn: Tween = null

# =================================================================================================
# METHODS
# =================================================================================================

# Lays a card out: what kind of card it is, its name, its picture (or a placeholder in its colour),
# its colour, and the BBCode written on its back.
func fill(what: String, called: String, art: Texture2D, tint: Color, back: String) -> void:
	kind = what
	title = called
	back_text = back
	_called.text = called
	_called.add_theme_color_override(&"font_color", tint.lightened(0.3))
	_kind_line.text = what.to_upper()
	_art.texture = art
	_art.visible = art != null
	_stand_in.visible = art == null
	_stand_in.color = tint.darkened(0.45)
	_initial.text = called.substr(0, 1).to_upper() if art == null else ""
	_words.text = "[b]%s[/b]\n\n%s" % [called, back]
	for face: PanelContainer in [_front, _back]:
		(face.get_theme_stylebox(&"panel") as StyleBoxFlat).border_color = tint
	pass

# Whether the card shows its back.
func turned() -> bool:
	return _turned

# Turns the card over to its back, or to its front, folding it edge on and opening it again.
func turn_to(back: bool) -> void:
	if back == _turned:
		return
	_turned = back
	if _turn != null:
		_turn.kill()
	if not is_inside_tree():
		_show_face()
		return
	_turn = create_tween()
	_turn.tween_property(self, "scale:x", 0.0, FLIP_TIME).set_trans(Tween.TRANS_SINE)
	_turn.tween_callback(_show_face)
	_turn.tween_property(self, "scale:x", 1.0, FLIP_TIME).set_trans(Tween.TRANS_SINE)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds both faces and turns over with the focus and the pointer.
func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(WIDE, HIGH)
	_front = _face()
	_back = _face()
	add_child(_front)
	add_child(_back)
	var front_rows: VBoxContainer = _rows(_front)
	_called = _label(TITLE_TEXT, TEXT_TINT)
	front_rows.add_child(_called)
	var picture: Control = Control.new()
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.clip_contents = true
	front_rows.add_child(picture)
	_stand_in = ColorRect.new()
	_stand_in.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stand_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(_stand_in)
	_initial = _label(INITIAL_TEXT, Color(1.0, 1.0, 1.0, 0.35))
	_initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stand_in.add_child(_initial)
	var note: Label = _label(KIND_TEXT, Color(1.0, 1.0, 1.0, 0.45))
	note.text = tr("placeholder art")
	note.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	note.position.y -= 24.0
	_stand_in.add_child(note)
	_art = TextureRect.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(_art)
	_kind_line = _label(KIND_TEXT, FAINT_TINT)
	front_rows.add_child(_kind_line)
	var back_rows: VBoxContainer = _rows(_back)
	_words = RichTextLabel.new()
	_words.bbcode_enabled = true
	_words.fit_content = false
	_words.scroll_active = false
	_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.add_theme_font_size_override(&"normal_font_size", BACK_TEXT)
	_words.add_theme_font_size_override(&"bold_font_size", BACK_TEXT + 2)
	back_rows.add_child(_words)
	var focused: StyleBoxFlat = StyleBoxFlat.new()
	focused.draw_center = false
	focused.set_border_width_all(3)
	focused.border_color = FOCUS_EDGE
	focused.set_corner_radius_all(6)
	add_theme_stylebox_override(&"focus", focused)
	focus_entered.connect(_follow)
	focus_exited.connect(_follow)
	mouse_entered.connect(_follow)
	mouse_exited.connect(_follow)
	resized.connect(func() -> void: pivot_offset = size * 0.5)
	_show_face()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows the back while the focus or the pointer is on the card, the front otherwise.
func _follow() -> void:
	turn_to.call_deferred(has_focus() or is_hovered())
	pass

# Shows whichever face the card is turned to.
func _show_face() -> void:
	_front.visible = not _turned
	_back.visible = _turned
	pass

# One face of the card: a panel filling it, edged in the card's colour.
func _face() -> PanelContainer:
	var face: PanelContainer = PanelContainer.new()
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = FACE_TINT
	skin.set_border_width_all(2)
	skin.set_corner_radius_all(6)
	skin.set_content_margin_all(12.0)
	face.add_theme_stylebox_override(&"panel", skin)
	return face

# The column a face lays its parts out in.
func _rows(face: PanelContainer) -> VBoxContainer:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 8)
	face.add_child(rows)
	return rows

# A centred line of text at a size and colour.
func _label(text_size: int, tint: Color) -> Label:
	var line: Label = Label.new()
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override(&"font_size", text_size)
	line.add_theme_color_override(&"font_color", tint)
	return line
