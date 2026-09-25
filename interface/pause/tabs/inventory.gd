class_name InventoryTab
extends MenuTab

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Filter { ALL, ARMAMENT, ARMOR, AMULET, POTION, GOODS }

const FILTER_NAMES: Array[String] = ["All", "Armaments", "Armor", "Amulets", "Potions", "Goods"]
const PICK_SIZE: Vector2 = Vector2(150.0, 44.0)
const FACE_SIZE: float = 56.0
const ROW_HIGH: float = 56.0
const HEAD_TINT: Color = Palette.GOLD
const IDLE_TINT: Color = Palette.MUTED
const WORN_TINT: Color = Color(0.68, 0.84, 1.0)

# -------------------------------------------------------------------------------------------------

@onready var tabs: HBoxContainer = %Tabs
@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note
@onready var who: HBoxContainer = %Who
@onready var bust: DialogueBust = %Bust
@onready var worn: VBoxContainer = %Worn

var filter: Filter = Filter.ALL

var _save_data: SaveData = null
var _shown: Character = null
var _marks: Array[Button] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Turns the filter one step along, wrapping.
func cycle(step: int) -> void:
	filter = posmod(filter + step, FILTER_NAMES.size()) as Filter
	refresh(_save_data)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the page: the filters, the party strip, the item rows and the worn list.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	var party: Array[Character] = save_data.party()
	if _shown == null or not party.has(_shown):
		_shown = save_data.leader()
	_build_tabs()
	_build_who(party)
	_build_rows()
	bust.seat(_shown)
	note.text = "%d Sora    %d loose    %d worn" % [save_data.inventory.currency,
			save_data.inventory.items.size(), _borne(party)]
	pass

# Puts keyboard focus on the first usable control.
func take_focus() -> void:
	if not rows.get_children().is_empty():
		Widgets.grab_first_focus(rows)
		return
	Widgets.grab_first_focus(who)
	pass

# The focus keys walk the filters and the party while the page is up.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"focus_right"):
		cycle(1)
	elif event.is_action_pressed(&"focus_left"):
		cycle(-1)
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one button per filter along the top.
func _build_tabs() -> void:
	Widgets.clear(tabs)
	_marks.clear()
	for index: int in range(FILTER_NAMES.size()):
		var mark: Button = Button.new()
		mark.text = FILTER_NAMES[index]
		mark.flat = true
		mark.focus_mode = Control.FOCUS_NONE
		mark.add_theme_font_size_override(&"font_size", 20)
		mark.add_theme_color_override(&"font_color",
				HEAD_TINT if index == filter else IDLE_TINT)
		mark.pressed.connect(func() -> void:
				filter = index as Filter
				refresh(_save_data))
		tabs.add_child(mark)
		_marks.append(mark)
	pass

# Builds the party strip that picks whose equipment is shown.
func _build_who(party: Array[Character]) -> void:
	Widgets.clear(who)
	for one: Character in party:
		var pip: Button = Button.new()
		pip.custom_minimum_size = Vector2.ONE * FACE_SIZE
		pip.icon = one.portrait_image()
		pip.expand_icon = true
		pip.toggle_mode = true
		pip.focus_mode = Control.FOCUS_ALL
		pip.tooltip_text = one.display_name
		pip.set_pressed_no_signal(one == _shown)
		pip.pressed.connect(func() -> void:
				_shown = one
				refresh(_save_data))
		who.add_child(pip)
	pass

# Builds one row per item the filter lets through.
func _build_rows() -> void:
	Widgets.clear(rows)
	for item: Item in _kept():
		rows.add_child(_row(item, null))
	for one: Character in _save_data.party():
		for item: Item in one.equipped():
			if _fits(item):
				rows.add_child(_row(item, one))
	_build_worn()
	pass

# Builds the worn list for the shown Character, beside the live preview.
func _build_worn() -> void:
	Widgets.clear(worn)
	for item: Item in _shown.equipped():
		var pip: Button = Button.new()
		pip.custom_minimum_size = Vector2(0.0, 40.0)
		pip.focus_mode = Control.FOCUS_ALL
		pip.text = "%s    take off" % item.title()
		pip.pressed.connect(func() -> void:
				_save_data.unequip(_shown, item)
				refresh(_save_data))
		worn.add_child(pip)
	pass

# How many of the party are shown in the strip.
func _borne(party: Array[Character]) -> int:
	var count: int = 0
	for one: Character in party:
		count += one.equipped().size()
	return count

# The bag's items that the current filter lets through.
func _kept() -> Array[Item]:
	var found: Array[Item] = []
	for item: Item in _save_data.inventory.items:
		if _fits(item):
			found.append(item)
	return found

# Whether one item matches the current filter.
func _fits(item: Item) -> bool:
	match filter:
		Filter.ARMAMENT:
			return item.article is Armament
		Filter.ARMOR:
			return item.article is Armor
		Filter.AMULET:
			return item.article is Amulet
		Filter.POTION:
			return item.article is Consumable
		Filter.GOODS:
			return item.slot() == Article.Slot.NONE and item.article is not Consumable
	return true

# One item row: name, count, and the buttons that equip, drink or drop it.
func _row(item: Item, bearer: Character) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0.0, ROW_HIGH)
	row.add_theme_constant_override(&"separation", 12)
	var lines: Label = Label.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.text = "%s%s\n%s" % [item.title(),
			"    worn by %s" % bearer.display_name if bearer != null else "",
			item.article.blurb]
	lines.add_theme_font_size_override(&"font_size", 16)
	if bearer != null:
		lines.add_theme_color_override(&"font_color", WORN_TINT)
	row.add_child(lines)
	if bearer == _shown:
		row.add_child(_deed("Take off", func() -> void:
				_save_data.unequip(_shown, item)
				refresh(_save_data)))
		return row
	if bearer != null:
		row.add_child(_deed("Equip", func() -> void:
				_save_data.unequip(bearer, item)
				_save_data.equip(_shown, item)
				refresh(_save_data)))
		return row
	if item.slot() != Article.Slot.NONE:
		row.add_child(_deed("Equip", func() -> void:
				_save_data.equip(_shown, item)
				refresh(_save_data)))
		return row
	var brew: Consumable = item.article as Consumable
	if brew == null:
		return row
	if brew.brew == Consumable.Brew.TONIC:
		row.add_child(_deed("Drink", func() -> void:
				_shown.reborn()
				_save_data.inventory.remove(item)
				refresh(_save_data)))
		return row
	row.add_child(_deed("Use", func() -> void:
			_shown.recover(brew.restores, brew.amount * item.tier)
			_save_data.inventory.remove(item)
			refresh(_save_data)))
	return row

# One small button in an item row.
func _deed(text: String, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = PICK_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = text
	pip.pressed.connect(hit)
	return pip
