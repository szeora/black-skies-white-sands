class_name ActionCard
extends Button

# One action laid out as a wide card on a page of the battle menu, the way Expedition 33 lays out
# its skills: the key that takes it up, its name, whom it is aimed at and its price along the
# top, and what it does in plain words under that with every keyword coloured
# (Glossary). Looked at (`look()`), it is lit and edged; barred, dimmed with the reason across
# its foot; empty, it is a faint frame holding its place. It never takes the keyboard focus: the
# menu's own keys pick it. Its flavour and the keyword boxes are shown beside the page by the
# HUD.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WIDE: float = 528.0
const HIGH: float = 96.0
const FACE: Color = Color(0.1, 0.08, 0.15, 0.94)
const LIT: Color = Color(0.17, 0.14, 0.24, 0.97)
const EDGE: Color = Color(0.36, 0.32, 0.46)
const HELD_EDGE: Color = Palette.GOLD
const TEXT: Color = Color(0.9, 0.9, 0.94)
const FAINT: Color = Color(0.64, 0.62, 0.72)
const BARRED: Color = Color(0.84, 0.5, 0.52)
const NAME_SIZE: int = 18
const LINE_SIZE: int = 14
const SMALL_SIZE: int = 12

# -------------------------------------------------------------------------------------------------

var title: String = ""
var summary: String = ""
var flavour: String = ""
var reason: String = ""

var _cap: Label = null
var _called: Label = null
var _price: Label = null
var _aim: Label = null
var _does: RichTextLabel = null
var _barred: Label = null

# =================================================================================================
# METHODS
# =================================================================================================

# Lays an action out on the card: its name, its price in the colour of the pool it is paid from,
# whom it is aimed at, what it does and its flavour.
func fill(called: String, price: String, price_tint: Color, aim: String, does: String,
		lore: String) -> void:
	title = called
	summary = does
	flavour = lore if lore != does else ""
	_called.text = called
	_price.text = price
	_price.add_theme_color_override(&"font_color", price_tint)
	_aim.text = aim.to_upper()
	_does.text = Glossary.marked(does)
	pass

# Writes the key that takes this card up in its cap.
func key(prompt: String) -> void:
	_cap.text = prompt
	pass

# Lights the card as the one being looked at, or lets it rest.
func look(on: bool) -> void:
	add_theme_stylebox_override(&"normal", _skin(LIT, HELD_EDGE.lerp(TEXT, 0.4), 2) if on
			else _skin(FACE, EDGE, 1))
	pass

# Empties the card: a faint frame with only its key, holding the place of an action not yet there.
func leave_empty(word: String) -> void:
	title = ""
	summary = ""
	flavour = ""
	_called.text = word
	_called.add_theme_color_override(&"font_color", FAINT)
	_price.text = ""
	_aim.text = ""
	_does.text = ""
	disabled = true
	modulate.a = 0.45
	pass

# Bars the card with a reason across its foot, or clears it with none.
func bar(why: String) -> void:
	reason = why
	disabled = not why.is_empty()
	tooltip_text = why
	_barred.text = why
	_barred.visible = not why.is_empty()
	modulate.a = 0.62 if disabled else 1.0
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the card's face and its looks for every state.
func _init() -> void:
	custom_minimum_size = Vector2(WIDE, HIGH)
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	for state: StringName in [&"normal", &"disabled"]:
		add_theme_stylebox_override(state, _skin(FACE, EDGE, 1))
	add_theme_stylebox_override(&"hover", _skin(LIT, EDGE, 1))
	add_theme_stylebox_override(&"pressed", _skin(LIT, HELD_EDGE, 3))
	var frame: MarginContainer = MarginContainer.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		frame.add_theme_constant_override(side, 10)
	add_child(frame)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 4)
	frame.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 12)
	column.add_child(top)
	_cap = _label(NAME_SIZE, HELD_EDGE)
	top.add_child(_cap)
	_called = _label(NAME_SIZE, TEXT)
	top.add_child(_called)
	_aim = _label(SMALL_SIZE, FAINT)
	_aim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aim.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_aim)
	_price = _label(NAME_SIZE, TEXT)
	top.add_child(_price)
	_does = RichTextLabel.new()
	_does.bbcode_enabled = true
	_does.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_does.fit_content = true
	_does.scroll_active = false
	_does.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_does.add_theme_font_size_override(&"normal_font_size", LINE_SIZE)
	_does.add_theme_color_override(&"default_color", TEXT)
	column.add_child(_does)
	_barred = _label(SMALL_SIZE, BARRED)
	_barred.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_barred.visible = false
	column.add_child(_barred)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One line of the card's text, at a size and colour, letting the mouse through to the card.
func _label(font_size: int, tint: Color) -> Label:
	var line: Label = Label.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_font_size_override(&"font_size", font_size)
	line.add_theme_color_override(&"font_color", tint)
	return line

# The card's panel in one state: a fill, an edge and its width, rounded.
func _skin(fill_tint: Color, edge: Color, width: int) -> StyleBoxFlat:
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = fill_tint
	skin.border_color = edge
	skin.set_border_width_all(width)
	skin.set_corner_radius_all(8)
	skin.draw_center = fill_tint.a > 0.0
	return skin
