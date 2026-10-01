class_name ServicePanel
extends PanelContainer

# What an NPC does for the party once the talk is over: a healer takes a Character's scars away
# (GAME.md, Scars), a smith raises a ring a tier for Sora (GAME.md, Rings), and a merchant sells
# what it stocks (GAME.md, Inventory). Every price and stock is a placeholder.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()

# -------------------------------------------------------------------------------------------------

const ROW_SIZE: Vector2 = Vector2(0.0, 48.0)
const BUTTON_SIZE: Vector2 = Vector2(220.0, 44.0)

# -------------------------------------------------------------------------------------------------

@onready var title: Label = %Title
@onready var purse: Label = %Purse
@onready var rows: VBoxContainer = %Rows
@onready var shut: Button = %Shut

var _save_data: SaveData = null
var _npc: Npc = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the service of one NPC over the run.
func open(save_data: SaveData, npc: Npc) -> void:
	_save_data = save_data
	_npc = npc
	_refresh()
	show()
	Widgets.grab_first_focus(rows)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the close button and starts hidden. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(self)
	shut.pressed.connect(func() -> void: closed.emit())
	AudioManager.give_sound(shut, &"back")
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the rows for the NPC's role.
func _refresh() -> void:
	title.text = _npc.title()
	purse.text = tr("%d Sora") % _save_data.inventory.currency
	Widgets.clear(rows)
	match _npc.role:
		Npc.Role.HEALER:
			_heal_rows()
		Npc.Role.SMITH:
			_smith_rows()
		Npc.Role.MERCHANT:
			_shop_rows()
	if rows.get_child_count() == 0:
		rows.add_child(_line(tr("Nothing to be done here now.")))
	pass

# One row per scarred Character, each with its scars and a button to heal them.
func _heal_rows() -> void:
	for one: Character in _save_data.roster:
		if one.scars.is_empty():
			continue
		var marks: PackedStringArray = []
		for scar: Scar in one.scars:
			marks.append(scar.line())
		rows.add_child(_row(tr("%s    %s") % [one.display_name, ", ".join(marks)], tr("Heal"),
				func() -> void:
					AudioManager.play_press(&"rest" if _save_data.heal(one) else &"refuse")
					_refresh()))
	pass

# One row per ring the party owns, with what raising it a tier costs.
func _smith_rows() -> void:
	for item: Item in _save_data.rings():
		var cost: int = _save_data.raise_ring_cost(item)
		var bearer: Character = _save_data.bearer_of(item)
		var label: String = tr("%s%s") % [item.title(), tr("    worn by %s") % bearer.display_name
				if bearer != null else ""]
		if cost < 0:
			rows.add_child(_line(tr("%s    at its highest tier") % label))
			continue
		var pip: HBoxContainer = _row(label, tr("Raise a tier: %d Sora") % cost, func() -> void:
				AudioManager.play_press(&"equip" if _save_data.raise_ring(item) else &"refuse")
				_refresh())
		(pip.get_child(1) as Button).disabled = _save_data.inventory.currency < cost
		rows.add_child(pip)
	pass

# One row per article the merchant stocks, with its price.
func _shop_rows() -> void:
	for article: Article in _npc.stock:
		var pip: HBoxContainer = _row("%s    %s" % [article.display_name, article.blurb],
				tr("Buy: %d Sora") % article.value, func() -> void:
					AudioManager.play_press(&"gather" if _save_data.buy(article) else &"refuse")
					_refresh())
		(pip.get_child(1) as Button).disabled = _save_data.inventory.currency < article.value
		rows.add_child(pip)
	pass

# A row of text with one button at its end.
func _row(text: String, action: String, hit: Callable) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = ROW_SIZE
	row.add_theme_constant_override(&"separation", 12)
	var words: Label = _line(text)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var pip: Button = Button.new()
	pip.custom_minimum_size = BUTTON_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = action
	pip.pressed.connect(hit)
	row.add_child(pip)
	return row

# One line of text in the panel.
func _line(text: String) -> Label:
	var words: Label = Label.new()
	words.text = text
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override(&"font_size", 18)
	return words
