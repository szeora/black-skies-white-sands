class_name InventoryTab
extends MenuTab

# The party's shared possessions (GAME.md, Inventory): Sora, and the bag in pockets — Rings,
# Consumables, General, Mystic and Key items, turned with the pocket keys. A ring is put on
# whoever is shown beside the bag, in the next of their five ring slots, which stand in a row
# under them (a worn ring's slot takes it off, an empty one opens the Rings); a potion is drunk
# by them; a Tonic of Rebirth opens their
# respec (class, then archetype). Whoever is shown is picked on a reel the way Breath of the
# Wild turns its tabs: them in the middle, the one either side of them smaller with the key that
# brings them in beside it, the party first and then everyone at the tower by race, sliding
# along as it turns. Those left at the tower are in greys, as on the Party page.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Filter { ALL, RING, CONSUMABLE, GENERAL, MYSTIC, KEY }

const FILTER_NAMES: Array[String] = ["All", "Rings", "Consumables", "General", "Mystic", "Key"]
const CATEGORIES: Array[String] = ["", "Ring", "Consumable", "General", "Mystic", "Key"]
const PICK_SIZE: Vector2 = Vector2(150.0, 44.0)
const NOW_FACE: float = 88.0
const NEAR_FACE: float = 56.0
const KEY_TEXT: int = 18
const NAME_TEXT: int = 16
const SLIDE_STEP: float = 68.0
const SLIDE_TIME: float = 0.25
const ROW_HIGH: float = 56.0
const SLOT_SIZE: Vector2 = Vector2(68.0, 68.0)
const SLOT_TEXT: int = 11
const HEAD_TINT: Color = Palette.GOLD
const IDLE_TINT: Color = Palette.MUTED
const WORN_TINT: Color = Color(0.68, 0.84, 1.0)

# -------------------------------------------------------------------------------------------------

@onready var tabs: HBoxContainer = %Tabs
@onready var hint: Label = %Hint
@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note
@onready var who: Control = %Who
@onready var reel: HBoxContainer = %Reel
@onready var bust: DialogueBust = %Bust
@onready var slots: HBoxContainer = %Slots
@onready var worn: VBoxContainer = %Worn

var filter: Filter = Filter.ALL

var _save_data: SaveData = null
var _shown: Character = null
var _reborn: Item = null
var _kind: Vocation = null
var _slide: Tween = null

# =================================================================================================
# METHODS
# =================================================================================================

# Turns the pocket one step along, wrapping.
func turn_pocket(step: int) -> void:
	filter = posmod(filter + step, FILTER_NAMES.size()) as Filter
	refresh(_save_data)
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	pass

# Turns the reel one Character along, wrapping, and slides it in from that side.
func turn_bearer(step: int) -> void:
	var order: Array[Character] = bearers()
	if order.size() < 2:
		return
	_shown = order[posmod(order.find(_shown) + step, order.size())]
	_reborn = null
	_kind = null
	refresh(_save_data)
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	_slide_reel(step)
	pass

# Everyone the reel turns through, in order: the party as it marches, then everyone at the tower
# in rows of one race each (GameState.by_race()), then anyone neither placed.
func bearers() -> Array[Character]:
	var found: Array[Character] = _save_data.party()
	var others: Array[Character] = []
	for one: Character in _save_data.roster:
		if not found.has(one):
			others.append(one)
	for kin: Array in GameState.by_race(others):
		for one: Character in kin:
			found.append(one)
	for one: Character in others:
		if not found.has(one):
			found.append(one)
	return found

# Who the reel shows in its middle.
func shown() -> Character:
	return _shown

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the page: the pockets, the reel, the item rows, and what the shown one wears.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	if _shown == null or not save_data.roster.has(_shown):
		_shown = save_data.leader()
	_build_tabs()
	_build_reel()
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
	Widgets.grab_first_focus(worn)
	pass

# Keeps the reel centred as the page is laid out.
func _ready() -> void:
	who.resized.connect(_centre_reel)
	pass

# The focus keys turn the reel, the pocket keys the pockets, while the page is up.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"focus_right"):
		turn_bearer(1)
	elif event.is_action_pressed(&"focus_left"):
		turn_bearer(-1)
	elif event.is_action_pressed(&"tab_right"):
		turn_pocket(1)
	elif event.is_action_pressed(&"tab_left"):
		turn_pocket(-1)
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

# Builds the reel: the key that turns it back and the one it would bring in, whoever is shown
# large with their name under them, and the one it would bring in the other way and its key.
func _build_reel() -> void:
	Widgets.clear(reel)
	var order: Array[Character] = bearers()
	var at: int = order.find(_shown)
	var turns: bool = order.size() > 1
	hint.text = tr("%s and %s turn the pockets") % [Settings.label_for(&"tab_left"),
			Settings.label_for(&"tab_right")]
	if turns:
		reel.add_child(_key_cap(&"focus_left"))
		reel.add_child(_near_face(order[posmod(at - 1, order.size())], -1))
	reel.add_child(_now_face(_shown))
	if turns:
		reel.add_child(_near_face(order[posmod(at + 1, order.size())], 1))
		reel.add_child(_key_cap(&"focus_right"))
	_centre_reel.call_deferred()
	pass

# Whoever is shown, large, with their name under them.
func _now_face(one: Character) -> VBoxContainer:
	var stack: VBoxContainer = VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_face(one, NOW_FACE))
	var called: Label = Label.new()
	called.text = one.display_name
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	called.add_theme_font_size_override(&"font_size", NAME_TEXT)
	called.add_theme_color_override(&"font_color", HEAD_TINT)
	stack.add_child(called)
	return stack

# The one a turn of the reel would bring in, small, pressed to bring them in.
func _near_face(one: Character, step: int) -> Button:
	var pip: Button = Button.new()
	pip.flat = true
	pip.focus_mode = Control.FOCUS_NONE
	pip.tooltip_text = one.display_name
	pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pip.custom_minimum_size = Vector2.ONE * NEAR_FACE
	var face: TextureRect = _face(one, NEAR_FACE)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	pip.add_child(face)
	pip.pressed.connect(turn_bearer.bind(step))
	return pip

# A square portrait, in greys for someone left at the tower.
func _face(one: Character, wide: float) -> TextureRect:
	var face: TextureRect = TextureRect.new()
	face.texture = one.portrait_image()
	face.custom_minimum_size = Vector2.ONE * wide
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.material = null if one.in_party else Widgets.greyscale()
	return face

# The key an action is bound to, in a small box.
func _key_cap(action: StringName) -> PanelContainer:
	var cap: PanelContainer = PanelContainer.new()
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = Palette.PANEL
	skin.border_color = IDLE_TINT
	skin.set_border_width_all(1)
	skin.set_corner_radius_all(4)
	skin.content_margin_left = 8.0
	skin.content_margin_right = 8.0
	skin.content_margin_top = 2.0
	skin.content_margin_bottom = 2.0
	cap.add_theme_stylebox_override(&"panel", skin)
	var called: Label = Label.new()
	called.text = Settings.label_for(action)
	called.add_theme_font_size_override(&"font_size", KEY_TEXT)
	cap.add_child(called)
	return cap

# Puts the reel in the middle of its strip, where a slide eases it back to.
func _centre_reel() -> void:
	if _slide != null and _slide.is_running():
		return
	reel.size = reel.get_combined_minimum_size()
	reel.position = _reel_home()
	pass

# Where the reel sits at rest: in the middle of its strip.
func _reel_home() -> Vector2:
	return ((who.size - reel.get_combined_minimum_size()) * 0.5).floor()

# Starts the reel a step off to the side it turned from and eases it home, so it reads as
# scrolling along rather than jumping.
func _slide_reel(step: int) -> void:
	if _slide != null:
		_slide.kill()
	reel.size = reel.get_combined_minimum_size()
	var home: Vector2 = _reel_home()
	reel.position = home + Vector2(SLIDE_STEP * float(step), 0.0)
	reel.modulate.a = 0.4
	_slide = create_tween().set_parallel(true)
	_slide.tween_property(reel, "position", home, SLIDE_TIME).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_OUT)
	_slide.tween_property(reel, "modulate:a", 1.0, SLIDE_TIME)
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
			for ring: Item in one.rings:
				rows.add_child(_row(ring, one))
	_build_worn()
	pass

# What the shown Character wears, beside the live preview: their five ring slots in a row under
# it, and their outfit.
func _build_worn() -> void:
	Widgets.clear(slots)
	for index: int in range(Character.RING_SLOTS):
		slots.add_child(_slot(_shown.rings[index] if index < _shown.rings.size() else null))
	Widgets.clear(worn)
	var outfit: Label = Label.new()
	outfit.text = tr("Outfit: %s") % (_shown.outfit if not _shown.outfit.is_empty() else "none")
	worn.add_child(outfit)
	var room: Label = Label.new()
	room.text = tr("Rings: %d of %d") % [_shown.rings.size(), Character.RING_SLOTS]
	room.add_theme_color_override(&"font_color", IDLE_TINT)
	worn.add_child(room)
	pass

# One ring slot: the ring worn there, pressed to take it off; or empty, pressed to open the
# Rings pocket.
func _slot(ring: Item) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = SLOT_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.clip_text = true
	pip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pip.add_theme_font_size_override(&"font_size", SLOT_TEXT)
	var edge: StyleBoxFlat = StyleBoxFlat.new()
	edge.bg_color = Palette.PANEL
	edge.border_color = WORN_TINT if ring != null else IDLE_TINT
	edge.set_border_width_all(1)
	edge.set_corner_radius_all(6)
	edge.set_content_margin_all(4.0)
	pip.add_theme_stylebox_override(&"normal", edge)
	if ring == null:
		pip.text = "—"
		pip.tooltip_text = tr("An empty ring slot")
		pip.add_theme_color_override(&"font_color", IDLE_TINT)
		pip.pressed.connect(func() -> void:
				filter = Filter.RING
				refresh(_save_data))
		return pip
	pip.text = ring.title()
	pip.tooltip_text = "%s\n%s\n%s" % [ring.title(), ring.article.blurb, tr("Press to take off")]
	pip.add_theme_color_override(&"font_color", WORN_TINT)
	pip.pressed.connect(func() -> void:
			if _save_data.take_ring(_shown, ring):
				AudioManager.play_press(&"unequip")
			refresh(_save_data))
	return pip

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
		var pip: Button = _row_button(one.display_name, func() -> void:
				_kind = one
				refresh(_save_data))
		pip.toggle_mode = true
		pip.set_pressed_no_signal(one == _kind)
		kinds.add_child(pip)
	var paths: GridContainer = GridContainer.new()
	paths.columns = 3
	rows.add_child(paths)
	for path: Archetype in GameState.archetypes(_kind):
		paths.add_child(_row_button(path.display_name, func() -> void:
				AudioManager.play_press(&"use")
				_shown.reborn(_kind, path)
				_save_data.inventory.remove(_reborn)
				_reborn = null
				_kind = null
				refresh(_save_data)))
	rows.add_child(_row_button(tr("Back"), func() -> void:
			AudioManager.play_press(&"back")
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
			var wear: Button = _row_button(tr("Put on %s") % _shown.display_name, func() -> void:
					AudioManager.play_press(&"equip" if _save_data.wear_ring(_shown, item)
							else &"refuse")
					refresh(_save_data))
			wear.disabled = _shown.ring_room() <= 0
			wear.tooltip_text = tr("Every ring slot is taken") if wear.disabled else ""
			row.add_child(wear)
		return row
	var brew: Consumable = item.article as Consumable
	if brew == null or not brew.calm_use():
		return row
	if brew.rebirth:
		row.add_child(_row_button(tr("Drink"), func() -> void:
				_reborn = item
				refresh(_save_data)))
		return row
	row.add_child(_row_button(tr("Use"), func() -> void:
			AudioManager.play_press(&"use")
			_shown.recover(brew.restores, brew.amount * item.tier)
			_save_data.inventory.remove(item)
			refresh(_save_data)))
	return row

# One small button in an item row.
func _row_button(text: String, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = PICK_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = text
	pip.pressed.connect(hit)
	return pip
