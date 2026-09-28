class_name DeedCard
extends Button

# One deed laid out as a card on the battle's command page, the way Expedition 33 lays out its
# skills: its name and price across the top, whom it is aimed at, what it does in plain words
# with every keyword coloured (Glossary), and a line of flavour under that. Held (picked) it is
# edged in gold; focused, lit; barred, dimmed with the reason across its foot. The keyword boxes
# beside the page are the HUD's.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WIDE: float = 224.0
const HIGH: float = 188.0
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

var summary: String = ""
var reason: String = ""

var _called: Label = null
var _price: Label = null
var _aim: Label = null
var _does: RichTextLabel = null
var _flavour: Label = null
var _barred: Label = null

# =================================================================================================
# METHODS
# =================================================================================================

# Lays a deed out on the card: its name, its price in the colour of the pool it is paid from,
# whom it is aimed at, what it does and its flavour.
func fill(title: String, price: String, price_tint: Color, aim: String, does: String,
		flavour: String) -> void:
	summary = does
	_called.text = title
	_price.text = price
	_price.add_theme_color_override(&"font_color", price_tint)
	_aim.text = aim.to_upper()
	_does.text = Glossary.marked(does)
	_flavour.text = flavour
	_flavour.visible = not flavour.is_empty() and flavour != does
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
	focus_mode = Control.FOCUS_ALL
	toggle_mode = true
	clip_contents = true
	for look: StringName in [&"normal", &"disabled"]:
		add_theme_stylebox_override(look, _skin(FACE, EDGE, 1))
	add_theme_stylebox_override(&"hover", _skin(LIT, EDGE, 1))
	add_theme_stylebox_override(&"focus", _skin(Color.TRANSPARENT, HELD_EDGE.lerp(TEXT, 0.4), 2))
	add_theme_stylebox_override(&"pressed", _skin(LIT, HELD_EDGE, 3))
	add_theme_stylebox_override(&"hover_pressed", _skin(LIT, HELD_EDGE, 3))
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
	column.add_child(top)
	_called = _label(NAME_SIZE, TEXT)
	_called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(_called)
	_price = _label(NAME_SIZE, TEXT)
	top.add_child(_price)
	_aim = _label(SMALL_SIZE, FAINT)
	column.add_child(_aim)
	_does = RichTextLabel.new()
	_does.bbcode_enabled = true
	_does.fit_content = true
	_does.scroll_active = false
	_does.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_does.add_theme_font_size_override(&"normal_font_size", LINE_SIZE)
	_does.add_theme_color_override(&"default_color", TEXT)
	column.add_child(_does)
	_flavour = _label(SMALL_SIZE, FAINT)
	_flavour.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_flavour.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_flavour.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	column.add_child(_flavour)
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
