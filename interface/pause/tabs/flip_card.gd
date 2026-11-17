class_name FlipCard
extends Button

# One of a Character's cards on the Party page, after the old class cards (documents/references): a
# race's. Its front is a night plate with that thing's name over a stripe of its colour, its own
# picture, and what kind of card it is along the foot; its back is the sand, as the class cards'
# body is white, with everything it gives written out in ink. It shows its front, and turns over to
# its back while the focus or the pointer is on it, which is how the focus shows, and back again
# when they leave; only while it can take the focus, so the pointer never turns a card the keys
# cannot reach, and a turn cut short by another always finishes. Its back writes everything at the
# largest size that fits. A card with no picture yet stands on a placeholder in its colour, marked
# as one.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WIDE: float = 288.0
const HIGH: float = 408.0
const BACK_SIZES: Array[int] = [16, 15, 14, 13, 12]
const FLIP_TIME: float = 0.12
const STRIPE_HIGH: float = 4.0
const INITIAL_ALPHA: float = 0.35

# -------------------------------------------------------------------------------------------------

var title: String = ""
var kind: String = ""
var back_text: String = ""

var _front: PanelContainer = null
var _back: PanelContainer = null
var _art: TextureRect = null
var _stripe: ColorRect = null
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
# its colour, and the BBCode written on its back, every word handed over translated already.
func fill(what: String, called: String, art: Texture2D, tint: Color, back: String) -> void:
	kind = what
	title = called
	back_text = back
	_called.text = called
	_stripe.color = tint
	_kind_line.text = what.to_upper()
	_art.texture = art
	_art.visible = art != null
	_stand_in.visible = art == null
	_stand_in.color = tint.darkened(0.45)
	_initial.text = called.substr(0, 1).to_upper() if art == null else ""
	_fit_words.call_deferred()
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
	if not is_visible_in_tree():
		scale.x = 1.0
		_show_face()
		return
	_turn = create_tween()
	_turn.tween_property(self, "scale:x", 0.0, FLIP_TIME * scale.x).set_trans(Tween.TRANS_SINE)
	_turn.tween_callback(_show_face)
	_turn.tween_property(self, "scale:x", 1.0, FLIP_TIME).set_trans(Tween.TRANS_SINE)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds both faces and turns over with the focus and the pointer.
func _init() -> void:
	theme_type_variation = &"Bare"
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(WIDE, HIGH)
	_front = _face()
	_back = _face()
	Widgets.set_sand(_back, true)
	add_child(_front)
	add_child(_back)
	var front_rows: VBoxContainer = _rows(_front)
	_called = _label(&"Strong")
	front_rows.add_child(_called)
	_stripe = ColorRect.new()
	_stripe.custom_minimum_size = Vector2(0.0, STRIPE_HIGH)
	_stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front_rows.add_child(_stripe)
	var picture: Control = Control.new()
	picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.clip_contents = true
	front_rows.add_child(picture)
	_stand_in = ColorRect.new()
	_stand_in.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stand_in.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(_stand_in)
	_initial = _label(&"Display")
	_initial.modulate.a = INITIAL_ALPHA
	_initial.set_anchors_preset(Control.PRESET_FULL_RECT)
	_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stand_in.add_child(_initial)
	var note: Label = _label(&"Caption")
	note.text = tr("placeholder art")
	note.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	note.offset_top = -40.0
	note.offset_bottom = -16.0
	_stand_in.add_child(note)
	_art = TextureRect.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.add_child(_art)
	_kind_line = _label(&"Caption")
	front_rows.add_child(_kind_line)
	var back_rows: VBoxContainer = _rows(_back)
	_words = RichTextLabel.new()
	_words.theme_type_variation = &"RichDetail"
	_words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_words.bbcode_enabled = true
	_words.fit_content = false
	_words.scroll_active = false
	_words.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_rows.add_child(_words)
	_words.resized.connect(_fit_words)
	visibility_changed.connect(func() -> void:
			if not is_visible_in_tree():
				turn_to(false))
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

# Shows the back while the focus or the pointer is on the card, the front otherwise; never while
# the card cannot take the focus.
func _follow() -> void:
	turn_to.call_deferred(focus_mode != Control.FOCUS_NONE and (has_focus() or is_hovered()))
	pass

# Writes the back at the largest size whose words fit the card.
func _fit_words() -> void:
	if _words.size.y <= 0.0:
		return
	for points: int in BACK_SIZES:
		_words.text = "[font_size=%d][b]%s[/b]\n\n%s[/font_size]" % [points, title, back_text]
		if _words.get_content_height() <= _words.size.y:
			return
	pass

# Shows whichever face the card is turned to.
func _show_face() -> void:
	_front.visible = not _turned
	_back.visible = _turned
	pass

# One face of the card: a plate filling it.
func _face() -> PanelContainer:
	var face: PanelContainer = PanelContainer.new()
	face.theme_type_variation = &"Plate"
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return face

# The column a face lays its parts out in.
func _rows(face: PanelContainer) -> VBoxContainer:
	var rows: VBoxContainer = VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override(&"separation", 8)
	face.add_child(rows)
	return rows

# A centred line of text in one of the theme's styles.
func _label(style: StringName) -> Label:
	var line: Label = Widgets.text_in("", style)
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return line
