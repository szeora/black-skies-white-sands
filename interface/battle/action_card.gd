class_name ActionCard
extends Button

# One action laid out as a wide card on a page of the battle menu, the way Expedition 33 lays out
# its skills and the class cards lay out an ability: a ledger down its left side with the key
# that takes it up and its price under it (a disc for every Power, a star for every Essence), and
# beside it its name, whom it is aimed at and what it does in plain words, every keyword in bold
# behind a dot of its colour (Glossary). Every card is the same size, whatever it says and in
# either form, so the menu never grows or shrinks as it is turned or empowered: its words are set
# at the largest size that fits (`TEXT_SIZES`). Looked at (`look()`), it turns over onto the
# sand; barred, it is dimmed with the reason across its foot; empty, it is a quiet plate holding
# its place. It never takes the keyboard focus: the menu's own keys pick it. Its flavour and the
# keyword boxes are shown beside the page by the HUD.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WIDE: float = 528.0
const HIGH: float = 104.0
const TEXT_SIZES: Array[int] = [18, 17, 16, 15, 14, 13]
const BODY_ROOM: float = 14.0
const LEDGER_WIDE: float = 56.0
const PIPS_ACROSS: int = 3
const EMPTY_ALPHA: float = 0.6
const BARRED_ALPHA: float = 0.6

# -------------------------------------------------------------------------------------------------

var title: String = ""
var summary: String = ""
var flavour: String = ""
var reason: String = ""
var cost: int = 0
var essence_cost: int = 0

var _row: HBoxContainer = null
var _fitted_wide: float = -1.0
var _cap: Label = null
var _called: Label = null
var _aim: Label = null
var _does: RichTextLabel = null
var _barred: Label = null
var _power: Pips = null
var _essence: Pips = null

# =================================================================================================
# METHODS
# =================================================================================================

# Lays an action out on the card: its name, its price in Power and in Essence, whom it is aimed
# at, what it does and its flavour.
func fill(called: String, power: int, essence: int, aim: String, does: String,
		lore: String) -> void:
	title = called
	summary = does
	flavour = lore if lore != does else ""
	cost = power
	essence_cost = essence
	_called.text = called
	_called.theme_type_variation = &"Strong"
	_power.show_count(power, power)
	_essence.show_count(essence, essence)
	_aim.text = aim.to_upper()
	_fit_words.call_deferred()
	pass

# Writes the key that takes this card up in its ledger.
func key(prompt: String) -> void:
	_cap.text = prompt
	pass

# Turns the card over onto the sand as the one being looked at, or back.
func look(on: bool) -> void:
	Widgets.set_sand(self, on)
	pass

# Empties the card: a quiet plate with only its key, holding the place of an action not yet there.
func leave_empty(word: String) -> void:
	title = ""
	summary = ""
	flavour = ""
	cost = 0
	essence_cost = 0
	_called.text = word
	_called.theme_type_variation = &"StrongQuiet"
	_power.show_count(0, 0)
	_essence.show_count(0, 0)
	_aim.text = ""
	_does.text = ""
	disabled = true
	modulate.a = EMPTY_ALPHA
	pass

# Bars the card with a reason across its foot, or clears it with none.
func bar(why: String) -> void:
	reason = why
	disabled = not why.is_empty()
	tooltip_text = why
	_barred.text = why
	_barred.visible = not why.is_empty()
	modulate.a = BARRED_ALPHA if disabled else 1.0
	_fit_words.call_deferred()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the card: the ledger with its key and price, and the body with the words.
func _init() -> void:
	custom_minimum_size = Vector2(WIDE, HIGH)
	focus_mode = Control.FOCUS_NONE
	clip_contents = true
	theme_type_variation = &"Card"
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 0)
	custom_minimum_size = Vector2(WIDE, HIGH)
	add_child(row)
	_row = row
	row.add_child(_ledger())
	var body: MarginContainer = MarginContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: StringName in [&"margin_left", &"margin_right"]:
		body.add_theme_constant_override(side, 12)
	body.add_theme_constant_override(&"margin_top", 6)
	body.add_theme_constant_override(&"margin_bottom", 8)
	row.add_child(body)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", 2)
	body.add_child(column)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override(&"separation", 12)
	column.add_child(top)
	_called = Widgets.text_in("", &"Strong")
	top.add_child(_called)
	_aim = Widgets.text_in("", &"Caption")
	_aim.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aim.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_aim)
	_does = RichTextLabel.new()
	_does.theme_type_variation = &"CardText"
	_does.bbcode_enabled = true
	_does.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_does.fit_content = true
	_does.scroll_active = false
	_does.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_does.resized.connect(_on_words_resized)
	column.add_child(_does)
	_barred = Widgets.text_in("", &"Barred")
	_barred.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_barred.visible = false
	column.add_child(_barred)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Fits the words again once the card has its width, which decides where they wrap.
func _on_words_resized() -> void:
	if is_equal_approx(_does.size.x, _fitted_wide):
		return
	_fitted_wide = _does.size.x
	_fit_words()
	pass

# Sets what the card does at the largest size whose words fit under its name and its reason.
func _fit_words() -> void:
	if summary.is_empty():
		_does.text = ""
		return
	var room: float = HIGH - BODY_ROOM - _called.get_combined_minimum_size().y \
			- (_barred.get_combined_minimum_size().y if _barred.visible else 0.0)
	for points: int in TEXT_SIZES:
		_does.text = "[font_size=%d]%s[/font_size]" % [points, Glossary.marked(summary)]
		if _does.get_content_height() <= room:
			return
	pass

# The ledger down the card's left side, on the sky whichever ground the card is on: the key that
# takes it up, and its price in Power, then in Essence.
func _ledger() -> PanelContainer:
	var ledger: PanelContainer = PanelContainer.new()
	ledger.name = "Ledger"
	ledger.theme = Widgets.SKY
	ledger.theme_type_variation = &"Ledger"
	ledger.custom_minimum_size = Vector2(LEDGER_WIDE, 0.0)
	ledger.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stack: VBoxContainer = VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_theme_constant_override(&"separation", 8)
	ledger.add_child(stack)
	_cap = Widgets.key_cap("")
	_cap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_cap)
	_power = Pips.new()
	_power.name = "Power"
	_power.tint = Palette.POWER
	_power.per_row = PIPS_ACROSS
	_power.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_power)
	_essence = Pips.new()
	_essence.name = "Essence"
	_essence.tint = Palette.ESSENCE
	_essence.look = Pips.Look.STAR
	_essence.per_row = PIPS_ACROSS
	_essence.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(_essence)
	return ledger
