class_name InventoryTab
extends MenuTab

# The party's shared possessions (GAME.md, Inventory): Sora, and the bag in pockets — Rings,
# Consumables, General, Mystic and Key items. A ring is put on whoever is shown beside the bag;
# a potion is drunk by them; a Tonic of Rebirth opens their respec (class, then archetype).

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Filter { ALL, RING, CONSUMABLE, GENERAL, MYSTIC, KEY }

const FILTER_NAMES: Array[String] = ["All", "Rings", "Consumables", "General", "Mystic", "Key"]
const CATEGORIES: Array[String] = ["", "Ring", "Consumable", "General", "Mystic", "Key"]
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
var _reborn: Item = null
var _kind: Vocation = null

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

# Repaints the page: the pockets, the party strip, the item rows, and what the shown one wears.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	var party: Array[Character] = save_data.party()
	if _shown == null or not save_data.roster.has(_shown):
		_shown = save_data.leader()
	_build_tabs()
	_build_who(party)
	_build_rows()
	bust.seat(_shown)
	note.text = tr("%d Sora    %d in the bag") % [save_data.inventory.currency,
			save_data.inventory.items.size()]
	pass

# Puts keyboard focus on the first usable control.
func take_focus() -> void:
	if not rows.get_children().is_empty():
		Widgets.grab_first_focus(rows)
		return
	Widgets.grab_first_focus(who)
	pass

# The focus keys walk the pockets while the page is up.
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

# Builds one button per pocket along the top.
func _build_tabs() -> void:
	Widgets.clear(tabs)
	for index: int in range(FILTER_NAMES.size()):
		var mark: Button = Button.new()
		mark.text = tr(FILTER_NAMES[index])
		mark.flat = true
		mark.focus_mode = Control.FOCUS_NONE
		mark.add_theme_font_size_override(&"font_size", 20)
		mark.add_theme_color_override(&"font_color",
				HEAD_TINT if index == filter else IDLE_TINT)
		mark.pressed.connect(func() -> void:
				filter = index as Filter
				refresh(_save_data))
		tabs.add_child(mark)
	pass

# Builds the strip of the whole roster that picks who is shown beside the bag.
func _build_who(party: Array[Character]) -> void:
	Widgets.clear(who)
	for one: Character in _save_data.roster:
		var pip: Button = Button.new()
		pip.custom_minimum_size = Vector2.ONE * FACE_SIZE
		pip.icon = one.portrait_image()
		pip.expand_icon = true
		pip.toggle_mode = true
		pip.focus_mode = Control.FOCUS_ALL
		pip.tooltip_text = one.display_name
		pip.modulate = Color.WHITE if party.has(one) else Color(0.6, 0.6, 0.65)
		pip.set_pressed_no_signal(one == _shown)
		pip.pressed.connect(func() -> void:
				_shown = one
				_reborn = null
				refresh(_save_data))
		who.add_child(pip)
	pass

# Builds the item rows the pocket lets through, or the respec when a tonic is being drunk.
func _build_rows() -> void:
	Widgets.clear(rows)
	if _reborn != null:
		_build_rebirth()
		_build_worn()
		return
	for item: Item in _save_data.inventory.items:
		if _fits(item):
			rows.add_child(_row(item, null))
	if filter == Filter.ALL or filter == Filter.RING:
		for one: Character in _save_data.roster:
			if one.ring != null:
				rows.add_child(_row(one.ring, one))
	_build_worn()
	pass

# What the shown Character wears and carries, beside the live preview.
func _build_worn() -> void:
	Widgets.clear(worn)
	var outfit: Label = Label.new()
	outfit.text = tr("Outfit: %s") % (_shown.outfit if not _shown.outfit.is_empty() else "none")
	worn.add_child(outfit)
	if _shown.ring == null:
		var bare: Label = Label.new()
		bare.text = tr("Ring: none")
		worn.add_child(bare)
		return
	var pip: Button = Button.new()
	pip.custom_minimum_size = Vector2(0.0, 40.0)
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = tr("Ring: %s    take off") % _shown.ring.title()
	pip.pressed.connect(func() -> void:
			_save_data.take_ring(_shown)
			refresh(_save_data))
	worn.add_child(pip)
	pass

# The respec a Tonic of Rebirth opens: pick a class, then one of its archetypes, then drink.
func _build_rebirth() -> void:
	var head: Label = Label.new()
	head.text = tr("%s drinks the Tonic of Rebirth: every level is given up and taken again as "
			+ "the party's experience allows. Choose a class and an archetype.") % _shown.display_name
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(head)
	var kinds: HBoxContainer = HBoxContainer.new()
	kinds.add_theme_constant_override(&"separation", 8)
	rows.add_child(kinds)
	if _kind == null:
		_kind = _shown.vocation
	for one: Vocation in GameState.vocations():
		var pip: Button = _deed(one.display_name, func() -> void:
				_kind = one
				refresh(_save_data))
		pip.toggle_mode = true
		pip.set_pressed_no_signal(one == _kind)
		kinds.add_child(pip)
	var paths: GridContainer = GridContainer.new()
	paths.columns = 3
	rows.add_child(paths)
	for path: Archetype in GameState.archetypes(_kind):
		paths.add_child(_deed(path.display_name, func() -> void:
				_shown.reborn(_kind, path)
				_save_data.inventory.remove(_reborn)
				_reborn = null
				_kind = null
				refresh(_save_data)))
	rows.add_child(_deed(tr("Back"), func() -> void:
			_reborn = null
			_kind = null
			refresh(_save_data)))
	pass

# Whether one item belongs in the current pocket.
func _fits(item: Item) -> bool:
	return filter == Filter.ALL or item.article.category() == CATEGORIES[filter]

# One item row: name, category and what it does, who wears it, and what can be done with it.
func _row(item: Item, bearer: Character) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0.0, ROW_HIGH)
	row.add_theme_constant_override(&"separation", 12)
	var lines: Label = Label.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.text = "%s    %s%s\n%s" % [item.title(), item.article.category(),
			tr("    worn by %s") % bearer.display_name if bearer != null else "",
			item.article.blurb]
	lines.add_theme_font_size_override(&"font_size", 16)
	if bearer != null:
		lines.add_theme_color_override(&"font_color", WORN_TINT)
	row.add_child(lines)
	if item.slot() == Article.Slot.RING:
		if bearer != _shown:
			row.add_child(_deed(tr("Put on %s") % _shown.display_name, func() -> void:
					_save_data.wear_ring(_shown, item)
					refresh(_save_data)))
		return row
	var brew: Consumable = item.article as Consumable
	if brew == null or not brew.calm_use():
		return row
	if brew.rebirth:
		row.add_child(_deed(tr("Drink"), func() -> void:
				_reborn = item
				refresh(_save_data)))
		return row
	row.add_child(_deed(tr("Use"), func() -> void:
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
