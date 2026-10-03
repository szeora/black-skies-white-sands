class_name InventoryTab
extends MenuTab

# The party's shared possessions (GAME.md, Inventory), docked on the pause overlay's left with
# the world running on: the bag in pockets — Rings, Consumables, General, Mystic and Key items,
# turned with left and right or the pocket keys — one row an item, every ring worn by anyone
# listed too. The panel on the right shows all the while (MenuTab.keeps_panel) the item whose row
# holds the focus: what it is and what can be done with it for whoever is shown there — a ring
# put on into the next of their five ring slots or taken off, a potion drunk, a Tonic of Rebirth
# opening their respec (class, then archetype) — beside them, live, with their ring slots in a
# row under them (a worn ring's slot takes it off, an empty one opens the Rings). Pressing a row,
# or the focus or a click landing in the panel, steps into it, which pauses the game
# (MenuTab.panel_wanted). Whoever is shown is picked on a reel
# the way Breath of the Wild turns its tabs: them in the middle, the one either side smaller with
# the key that brings them in beside it, the party first and then everyone at the tower by race,
# sliding along as it turns. Those left at the tower are in greys, as on the Party page.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Filter { ALL, RING, CONSUMABLE, GENERAL, MYSTIC, KEY }

const FILTER_NAMES: Array[String] = ["All", "Rings", "Consumables", "General", "Mystic", "Key"]
const CATEGORIES: Array[String] = ["", "Ring", "Consumable", "General", "Mystic", "Key"]
const PICK_SIZE: Vector2 = Vector2(240.0, 48.0)
const NOW_FACE: float = 88.0
const NEAR_FACE: float = 56.0
const SLIDE_STEP: float = 68.0
const SLIDE_TIME: float = 0.25
const ROW_HIGH: float = 72.0
const SLOT_SIZE: Vector2 = Vector2(88.0, 88.0)

# -------------------------------------------------------------------------------------------------

@onready var tabs: HBoxContainer = %Tabs
@onready var hint: Label = %Hint
@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note
@onready var panel: PanelContainer = %Panel
@onready var deeds: VBoxContainer = %Deeds
@onready var who: Control = %Who
@onready var reel: HBoxContainer = %Reel
@onready var bust: DialogueBust = %Bust
@onready var slots: HBoxContainer = %Slots
@onready var worn: VBoxContainer = %Worn

var filter: Filter = Filter.ALL

var _save_data: SaveData = null
var _shown: Character = null
var _chosen: Item = null
var _reborn: Item = null
var _kind: Vocation = null
var _slide: Tween = null
var _entered: bool = false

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

# Shows someone on the reel.
func show_bearer(one: Character) -> void:
	_shown = one
	refresh(_save_data)
	pass

# Picks an item to do something with, stepping into the panel on it; a ring worn by someone
# shows them on the reel.
func choose(item: Item, bearer: Character = null) -> void:
	_chosen = item
	_reborn = null
	_kind = null
	if bearer != null:
		_shown = bearer
	if _entered:
		refresh(_save_data)
	else:
		panel_wanted.emit(true)
	pass

# Shows an item in the panel without stepping into it, as the focus landing on its row does; a
# ring worn by someone shows them on the reel.
func preview(item: Item, bearer: Character = null) -> void:
	if _entered or item == _chosen:
		return
	_chosen = item
	_reborn = null
	_kind = null
	if bearer != null:
		_shown = bearer
	_paint_panel()
	pass

# The item the panel is about, or null.
func chosen() -> Item:
	return _chosen

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the page: the pockets and the item rows, and, while it is open, the panel.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	if _shown == null or not save_data.roster.has(_shown):
		_shown = save_data.leader()
	_build_tabs()
	_build_rows()
	if not _entered and _row_of(_chosen) == null:
		_chosen = null
	note.text = tr("%d in the bag") % save_data.inventory.items.size()
	hint.text = tr("%s and %s turn the pockets") % [Settings.hint_for(&"ui_left"),
			Settings.hint_for(&"ui_right")]
	panel.show()
	_paint_panel()
	pass

# Puts keyboard focus on the first item row, or on the chosen one's.
func take_focus() -> void:
	var row: Button = _row_of(_chosen)
	if row != null:
		row.grab_focus()
		return
	Widgets.grab_first_focus(rows)
	pass

# Steps into the panel on the chosen item, the focus on what can be done with it unless it is in
# the panel already (a click there stepped in).
func open_panel() -> void:
	_entered = true
	panel.show()
	_paint_panel()
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and panel.is_ancestor_of(focused):
		return
	if not Widgets.grab_first_focus(deeds):
		Widgets.grab_first_focus(slots)
	pass

# Steps back out to the item rows, the panel still showing the item.
func close_panel() -> void:
	_entered = false
	_reborn = null
	_kind = null
	_paint_panel()
	take_focus()
	pass

# Whether the keys are in the panel.
func panel_shown() -> bool:
	return _entered

# Keeps the reel centred as the page is laid out, and steps into the panel whenever the focus
# lands in it, by a click or otherwise.
func _ready() -> void:
	who.resized.connect(_centre_reel)
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	pass

# While the keys are on the rows, left and right (A and D, the D-pad, the stick) turn the
# pockets, before the focus could slide across into the panel beside them.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _entered:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or not rows.is_ancestor_of(focused):
		return
	if Settings.fresh_press(event, &"ui_right"):
		turn_pocket(1)
	elif Settings.fresh_press(event, &"ui_left"):
		turn_pocket(-1)
	elif not event.is_action(&"ui_right") and not event.is_action(&"ui_left"):
		return
	get_viewport().set_input_as_handled()
	pass

# The focus keys turn the reel, and the pocket keys the pockets, at any time.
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

# Steps into the panel when the focus lands in it while the keys were on the rows.
func _on_focus_changed(now: Control) -> void:
	if not _entered and is_visible_in_tree() and is_instance_valid(now) \
			and panel.is_ancestor_of(now):
		panel_wanted.emit(true)
	pass

# Builds one button per pocket along the top.
func _build_tabs() -> void:
	Widgets.clear(tabs)
	for index: int in range(FILTER_NAMES.size()):
		var mark: Button = Button.new()
		mark.text = tr(FILTER_NAMES[index])
		mark.theme_type_variation = &"PocketOn" if index == filter else &"PocketOff"
		mark.focus_mode = Control.FOCUS_NONE
		mark.pressed.connect(func() -> void:
				filter = index as Filter
				refresh(_save_data))
		tabs.add_child(mark)
	pass

# The item rows the pocket lets through: the bag, then every ring someone wears, chained up and
# down so the keys stay in the list, the panel beside it reached only by pressing.
func _build_rows() -> void:
	Widgets.clear(rows)
	for item: Item in _save_data.inventory.items:
		if _fits(item):
			rows.add_child(_row(item, null))
	if filter == Filter.ALL or filter == Filter.RING:
		for one: Character in _save_data.roster:
			for ring: Item in one.rings:
				rows.add_child(_row(ring, one))
	var listed: Array[Node] = rows.get_children()
	for index: int in range(listed.size()):
		var row: Button = listed[index] as Button
		row.focus_neighbor_top = row.get_path_to(listed[maxi(index - 1, 0)])
		row.focus_neighbor_bottom = row.get_path_to(listed[mini(index + 1, listed.size() - 1)])
	pass

# One item row: a button with the item's name, its category and who wears it, and what it does
# under that, turning over onto the sand while it holds the focus; pressing it picks the item.
func _row(item: Item, bearer: Character) -> Button:
	var row: Button = Button.new()
	row.theme_type_variation = &"Row"
	row.focus_mode = Control.FOCUS_ALL
	row.custom_minimum_size = Vector2(0.0, ROW_HIGH)
	row.set_meta(&"item", item)
	Widgets.sand_on_focus(row)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.set_anchors_preset(Control.PRESET_FULL_RECT)
	lines.offset_left = 12.0
	lines.offset_right = -12.0
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lines)
	var called: Label = Widgets.text_in("%s    %s%s" % [item.title(), item.article.category(),
			tr("    worn by %s") % bearer.display_name if bearer != null else ""], &"Strong")
	called.name = "Called"
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(called)
	var does: Label = Widgets.text_in(item.article.blurb, &"Detail")
	does.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(does)
	row.pressed.connect(choose.bind(item, bearer))
	row.focus_entered.connect(preview.bind(item, bearer))
	return row

# The row standing for an item, or null.
func _row_of(item: Item) -> Button:
	if item == null:
		return null
	for child: Node in rows.get_children():
		if child.get_meta(&"item", null) == item:
			return child as Button
	return null

# Repaints the panel: the reel, whoever is shown and what they wear, and the chosen item with what
# can be done with it; steps back out once the item is gone.
func _paint_panel() -> void:
	if _chosen != null and not _held(_chosen):
		_chosen = null
		if _entered:
			panel_wanted.emit(false)
			return
	_build_reel()
	bust.seat(_shown)
	_build_worn()
	_build_deeds()
	pass

# Whether the bag holds an item still, or someone wears it.
func _held(item: Item) -> bool:
	if _save_data.inventory.items.has(item):
		return true
	for one: Character in _save_data.roster:
		if one.rings.has(item):
			return true
	return false

# Who wears a ring, or null.
func _wearer(item: Item) -> Character:
	for one: Character in _save_data.roster:
		if one.rings.has(item):
			return one
	return null

# The chosen item, what it is, and the buttons that do what can be done with it for whoever is
# shown: put on or take off a ring, drink a potion, or the respec a tonic opens.
func _build_deeds() -> void:
	Widgets.clear(deeds)
	if _chosen == null:
		deeds.add_child(Widgets.text_in(tr("Choose an item on the left"), &"Note"))
		return
	deeds.add_child(Widgets.text_in(_chosen.title(), &"Heading"))
	var kind: Label = Widgets.text_in(_chosen.article.category(), &"Caption")
	kind.uppercase = true
	deeds.add_child(kind)
	var does: Label = Widgets.text_in(_chosen.article.blurb, &"Label")
	does.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deeds.add_child(does)
	if _reborn != null:
		_build_rebirth()
		return
	if _chosen.slot() == Article.Slot.RING:
		var wearer: Character = _wearer(_chosen)
		if wearer == _shown:
			deeds.add_child(_deed(tr("Take off %s") % _shown.display_name, func() -> void:
					if _save_data.take_ring(_shown, _chosen):
						AudioManager.play_press(&"unequip")
					refresh(_save_data)))
			return
		if wearer != null:
			deeds.add_child(Widgets.text_in(tr("Worn by %s") % wearer.display_name, &"Note"))
		var wear: Button = _deed(tr("Put on %s") % _shown.display_name, func() -> void:
				AudioManager.play_press(&"equip" if _save_data.wear_ring(_shown, _chosen)
						else &"refuse")
				refresh(_save_data))
		wear.disabled = _shown.ring_room() <= 0
		wear.tooltip_text = tr("Every ring slot is taken") if wear.disabled else ""
		deeds.add_child(wear)
		return
	var brew: Consumable = _chosen.article as Consumable
	if brew == null or not brew.calm_use():
		deeds.add_child(Widgets.text_in(tr("Nothing to do with it here"), &"Note"))
		return
	if brew.rebirth:
		deeds.add_child(_deed(tr("Drink"), func() -> void:
				_reborn = _chosen
				refresh(_save_data)))
		return
	deeds.add_child(_deed(tr("Use on %s") % _shown.display_name, func() -> void:
			AudioManager.play_press(&"use")
			_shown.recover(brew.restores, brew.amount * _chosen.tier)
			_save_data.inventory.remove(_chosen)
			refresh(_save_data)))
	pass

# The respec a Tonic of Rebirth opens: pick a class, then one of its archetypes, then drink.
func _build_rebirth() -> void:
	var head: Label = Widgets.text_in(tr("%s drinks the Tonic of Rebirth: every level is given "
			+ "up and taken again as the party's experience allows. Choose a class and an "
			+ "archetype.") % _shown.display_name, &"Detail")
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deeds.add_child(head)
	var kinds: GridContainer = GridContainer.new()
	kinds.columns = 2
	deeds.add_child(kinds)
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
	paths.columns = 2
	deeds.add_child(paths)
	for path: Archetype in GameState.archetypes(_kind):
		paths.add_child(_deed(path.display_name, func() -> void:
				AudioManager.play_press(&"use")
				_shown.reborn(_kind, path)
				_save_data.inventory.remove(_reborn)
				_reborn = null
				_kind = null
				refresh(_save_data)))
	deeds.add_child(_deed(tr("Back"), func() -> void:
			AudioManager.play_press(&"back")
			_reborn = null
			_kind = null
			refresh(_save_data)))
	pass

# One button of what can be done, wired to do it.
func _deed(text: String, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = PICK_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = text
	pip.pressed.connect(hit)
	return pip

# Builds the reel: the key that turns it back and the one it would bring in, whoever is shown
# large with their name under them, and the one it would bring in the other way and its key.
func _build_reel() -> void:
	Widgets.clear(reel)
	var order: Array[Character] = bearers()
	var at: int = order.find(_shown)
	var turns: bool = order.size() > 1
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
	var called: Label = Widgets.text_in(one.display_name, &"Strong")
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(called)
	return stack

# The one a turn of the reel would bring in, small, pressed to bring them in.
func _near_face(one: Character, step: int) -> Button:
	var pip: Button = Button.new()
	pip.theme_type_variation = &"Bare"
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

# The key an action is bound to, on its pill.
func _key_cap(action: StringName) -> Label:
	return Widgets.key_cap(Settings.label_for(action))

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

# What the shown Character wears, beside the live preview: their five ring slots in a row under
# it, and their outfit.
func _build_worn() -> void:
	Widgets.clear(slots)
	for index: int in range(Character.RING_SLOTS):
		slots.add_child(_slot(_shown.rings[index] if index < _shown.rings.size() else null))
	Widgets.clear(worn)
	var outfit: Label = Widgets.text_in(tr("Outfit: %s") % (_shown.outfit
			if not _shown.outfit.is_empty() else tr("none")), &"Label")
	outfit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	worn.add_child(outfit)
	var room: Label = Widgets.text_in(tr("Rings: %d of %d") % [_shown.rings.size(),
			Character.RING_SLOTS], &"Note")
	room.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	pip.theme_type_variation = &"SlotWorn" if ring != null else &"SlotEmpty"
	if ring == null:
		pip.text = "—"
		pip.tooltip_text = tr("An empty ring slot")
		pip.pressed.connect(func() -> void:
				filter = Filter.RING
				refresh(_save_data))
		return pip
	pip.text = ring.title()
	pip.tooltip_text = "%s\n%s\n%s" % [ring.title(), ring.article.blurb, tr("Press to take off")]
	pip.pressed.connect(func() -> void:
			if _save_data.take_ring(_shown, ring):
				AudioManager.play_press(&"unequip")
			refresh(_save_data))
	return pip

# Whether one item belongs in the current pocket.
func _fits(item: Item) -> bool:
	return filter == Filter.ALL or item.article.category() == CATEGORIES[filter]
