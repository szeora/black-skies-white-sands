class_name ServicePanel
extends PageFrame

# What an NPC does for the party once the talk is over: a healer takes a Character's scars away
# (GAME.md, Scars), a smith raises a ring a tier for Sora (GAME.md, Rings), and a merchant sells
# what it stocks (GAME.md, Inventory). Every price and stock is a placeholder. A page as every
# panel of the Tower is (PageFrame), named after the keeper and their trade, the party's Sora as
# a figure over the rows.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ROW_SIZE: Vector2 = Vector2(0.0, 48.0)
const BUTTON_SIZE: Vector2 = Vector2(240.0, 44.0)
const HEADS: Dictionary[Npc.Role, String] = {Npc.Role.HEALER: "Scars to Mend",
		Npc.Role.SMITH: "Rings to Raise", Npc.Role.MERCHANT: "Wares"}

# -------------------------------------------------------------------------------------------------

@onready var facts: HBoxContainer = %Facts
@onready var head: SectionHead = %Head
@onready var rows: VBoxContainer = %Rows

var _save_data: SaveData = null
var _npc: Npc = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the service of one NPC over the run.
func open(save_data: SaveData, npc: Npc) -> void:
	_save_data = save_data
	_npc = npc
	name_page(npc.title())
	_refresh()
	show()
	arrive()
	if not Widgets.grab_first_focus(rows):
		back.grab_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	super()
	FocusKeeper.watch(self)
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the party's Sora and the rows for the NPC's role.
func _refresh() -> void:
	set_facts(facts, [[tr("Sora Held"), str(_save_data.inventory.currency), Palette.SORA]])
	head.title = HEADS.get(_npc.role, "")
	Widgets.clear(rows)
	match _npc.role:
		Npc.Role.HEALER:
			_heal_rows()
		Npc.Role.SMITH:
			_smith_rows()
		Npc.Role.MERCHANT:
			_shop_rows()
	if rows.get_child_count() == 0:
		rows.add_child(_line(tr("Nothing to be done here now."), &"Note"))
	pass

# One row per scarred Character, each with its scars and a button to heal them.
func _heal_rows() -> void:
	for one: Character in _save_data.roster:
		if one.scars.is_empty():
			continue
		var marks: PackedStringArray = []
		for scar: Scar in one.scars:
			marks.append(scar.line())
		rows.add_child(_row(one.display_name, ", ".join(marks), tr("Heal"), true,
				func() -> void:
					AudioManager.play_press(&"rest" if _save_data.heal(one) else &"refuse")
					_refresh()))
	pass

# One row per ring the party owns, with what raising it a tier costs.
func _smith_rows() -> void:
	for item: Item in _save_data.rings():
		var cost: int = _save_data.raise_ring_cost(item)
		var bearer: Character = _save_data.bearer_of(item)
		var worn: String = tr("worn by %s") % bearer.display_name if bearer != null else ""
		if cost < 0:
			rows.add_child(_row(item.title(), worn, tr("At Its Highest Tier"), false,
					Callable()))
			continue
		rows.add_child(_row(item.title(), worn, tr("Raise a Tier: %d Sora") % cost,
				_save_data.inventory.currency >= cost, func() -> void:
					AudioManager.play_press(&"equip" if _save_data.raise_ring(item)
							else &"refuse")
					_refresh()))
	pass

# One row per article the merchant stocks, with its price.
func _shop_rows() -> void:
	for article: Article in _npc.stock:
		rows.add_child(_row(tr(article.display_name), tr(article.blurb),
				tr("Buy: %d Sora") % article.value,
				_save_data.inventory.currency >= article.value, func() -> void:
					AudioManager.play_press(&"gather" if _save_data.buy(article) else &"refuse")
					_refresh()))
	pass

# A row of the page: a name over what is said of it, and one button at its end, barred when
# what it does cannot be done now.
func _row(named: String, said: String, action: String, open_now: bool,
		hit: Callable) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = ROW_SIZE
	row.add_theme_constant_override(&"separation", 16)
	var told: VBoxContainer = VBoxContainer.new()
	told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	told.alignment = BoxContainer.ALIGNMENT_CENTER
	told.add_theme_constant_override(&"separation", 0)
	told.add_child(_line(named, &"Strong"))
	if not said.is_empty():
		told.add_child(_line(said, &"Note"))
	row.add_child(told)
	var pip: Button = Button.new()
	pip.custom_minimum_size = BUTTON_SIZE
	pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = action
	pip.disabled = not open_now
	if hit.is_valid():
		pip.pressed.connect(hit)
	row.add_child(pip)
	return row

# One line of the page, in a style, its words already in the player's language.
func _line(text: String, style: StringName) -> Label:
	var words: Label = Widgets.text_in(text, style)
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return words
