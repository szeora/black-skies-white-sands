class_name InventoryTab
extends MenuTab

# The party's shared possessions (GAME.md, Inventory), docked on the pause overlay's left with
# the world running on: the bag in pockets — Swords (Roberto, November 2026: the sword has a
# section of its own), Rings, Consumables, General, Mystic and Key items, turned with left and
# right or the pocket keys — one row an item, the sword in the leader's hand and every ring
# worn by anyone listed too. The centre panel shows all the while (MenuTab.keeps_panel) the
# item whose row holds the focus: its picture (a labelled stand-in until it has one) on a slab
# of its own with its facts as figures beside it (its tier, what it is worth, how many are
# held), its name, the panel's one large word, set as large as the panel allows and standing
# on a horizon, its kind as tags under the line, then what it does and its lore, which the
# list leaves out. The right panel holds what can be done with it for whoever is shown there:
# a sword wielded or put away, a ring put on or taken off, a potion drunk, a Tonic of Rebirth
# opening their respec (every node of the tree back).
# The centre may be left out (MenuTab.centre_optional), so the leader is seen between the bag
# and what is done with it. Over a ring's button stand the five ring slots of whoever is
# shown, to look at only, until "Put On" is pressed: then they alone take the keys, with the
# button, now Cancel, and the one chosen takes the ring, into the next free slot when it is empty
# or in the place of the ring worn there, which goes back to the bag. Pressing a row steps into
# the panel, which pauses the game (MenuTab.panel_wanted). Whoever is shown is picked on a
# reel the way Breath of the Wild turns its tabs: them in the middle, the one either side smaller
# with the key that brings them in beside it, the party first and then everyone at the tower by
# race, sliding along as it turns. Those left at the tower are in greys, as on the Party page.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Filter { ALL, WEAPON, RING, CONSUMABLE, GENERAL, MYSTIC, KEY }

const FILTER_NAMES: Array[String] = ["All", "Swords", "Rings", "Consumables", "General", "Mystic",
		"Key"]
const CATEGORIES: Array[String] = ["", "Sword", "Ring", "Consumable", "General", "Mystic", "Key"]
const PICK_SIZE: Vector2 = Vector2(240.0, 48.0)
const NOW_FACE: float = 88.0
const NEAR_FACE: float = 56.0
const SLIDE_STEP: float = 68.0
const SLIDE_TIME: float = 0.25
const ROW_HIGH: float = 72.0
const ROW_GAP: String = "    "
const EDGE_GRACE: float = 0.5
const SLOT_SIDE: float = 72.0
const SLOT_PICTURE: float = 56.0
const PLACE_NOTE: String = "Choose a slot: an empty one, or a ring to swap it with."

# -------------------------------------------------------------------------------------------------

@onready var kept: VBoxContainer = %Kept
@onready var tabs: HBoxContainer = %Tabs
@onready var pockets: ScrollContainer = %Pockets
@onready var strip: HBoxContainer = %Strip
@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note
@onready var panel: Control = %Panel
@onready var art: TextureRect = %Art
@onready var stand_in: VBoxContainer = %StandIn
@onready var initial: Label = %Initial
@onready var stage: Control = %Stage
@onready var facts: VBoxContainer = %Facts
@onready var called_line: FitLine = %Called
@onready var horizon: Hairline = %Horizon
@onready var item_tags: HBoxContainer = %Tags
@onready var picture: PanelContainer = %Picture
@onready var rule: Hairline = %Rule
@onready var effects_line: Label = %Effects
@onready var lore_line: Label = %Lore
@onready var about: ScrollContainer = %About
@onready var deeds: VBoxContainer = %Deeds
@onready var who: Control = %Who
@onready var reel: HBoxContainer = %Reel

var filter: Filter = Filter.ALL

var _save_data: SaveData = null
var _shown: Character = null
var _chosen: Item = null
var _reborn: Item = null
var _slide: Tween = null
var _entered: bool = false
var _placing: bool = false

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
	_placing = false
	refresh(_save_data)
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	_slide_reel(step)
	pass

# Everyone the reel turns through, in order: the party as it marches, then everyone at the tower
# in rows of one race each (GameState.by_race()), then anyone neither placed. For something
# worn or wielded, or the tonic that gives the tree's nodes back, it is the leader alone:
# nobody else has equipment or a tree (Roberto, November 2026).
func bearers() -> Array[Character]:
	var brew: Consumable = _chosen.article as Consumable if _chosen != null else null
	if _chosen != null and (_chosen.slot() != Article.Slot.NONE
			or (brew != null and brew.rebirth)):
		return [_save_data.leader()]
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
	_placing = false
	refresh(_save_data)
	pass

# Picks an item to do something with, stepping into the panel on it; a ring worn by someone
# shows them on the reel.
func choose(item: Item, bearer: Character = null) -> void:
	_chosen = item
	_reborn = null
	_placing = false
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

# Steps into the panel on the chosen item, the focus on what can be done with it.
func open_panel() -> void:
	_entered = true
	panel.show()
	_paint_panel()
	Widgets.grab_first_focus(deeds)
	pass

# Steps back out to the item rows, the panel still showing the item.
func close_panel() -> void:
	_entered = false
	_placing = false
	_reborn = null
	_paint_panel()
	take_focus()
	pass

# Whether the keys are in the panel.
func panel_shown() -> bool:
	return _entered

# The width of the pockets and the list under them, the panel's room: the pockets scroll in it.
func column_wide() -> float:
	return kept.size.x

# Puts the pocket keys' pills either side of the pockets, keeps the chosen pocket in sight, the
# reel centred and the item's name fitted as the page is laid out, and draws the panel's lines
# in whenever the page comes up.
func _ready() -> void:
	var back_key: KeyCap = Widgets.action_cap(&"ui_left", &"tab_left")
	tabs.add_child(back_key)
	tabs.move_child(back_key, 0)
	tabs.add_child(Widgets.action_cap(&"ui_right", &"tab_right"))
	strip.sort_children.connect(_show_chosen_pocket)
	pockets.get_h_scroll_bar().value_changed.connect(_show_whole_pockets)
	who.resized.connect(_centre_reel)
	stage.resized.connect(_fit_name)
	visibility_changed.connect(func() -> void:
			if visible:
				horizon.draw_in(Hairline.DRAW_TIME * 2.0)
				rule.draw_in())
	pass

# While the keys are on the rows, left and right (A and D, the D-pad, the stick) turn the
# pockets, before the focus could slide across into the panel beside them; and they turn them
# from an empty pocket too, where nothing holds the focus.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _entered:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and not rows.is_ancestor_of(focused):
		return
	if Settings.fresh_press(event, &"ui_right"):
		turn_pocket(1)
	elif Settings.fresh_press(event, &"ui_left"):
		turn_pocket(-1)
	elif not event.is_action(&"ui_right") and not event.is_action(&"ui_left"):
		return
	get_viewport().set_input_as_handled()
	pass

# The focus keys turn the reel, and the pocket keys the pockets, at any time but while a ring's
# slot is being chosen, when back only gives the choosing up.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _placing:
		if event.is_action_pressed(&"cancel"):
			get_viewport().set_input_as_handled()
			AudioManager.play_press(&"back")
			_set_placing(false)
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

# Builds one button per pocket along the top, centred between the keys that turn them on their
# pills (left and right on a keyboard, the triggers on a controller); wider than the panel, as
# seven are, they scroll between the keys, the one chosen kept whole in sight.
func _build_tabs() -> void:
	Widgets.clear(strip)
	for index: int in range(FILTER_NAMES.size()):
		var mark: Button = Button.new()
		mark.text = tr(FILTER_NAMES[index])
		mark.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		mark.theme_type_variation = &"PocketOn" if index == filter else &"PocketOff"
		mark.focus_mode = Control.FOCUS_NONE
		mark.pressed.connect(func() -> void:
				filter = index as Filter
				refresh(_save_data))
		strip.add_child(mark)
	pass

# Scrolls the pockets so the one chosen stands whole between the keys, each time they are laid
# out (when built, and when the room for them changes).
func _show_chosen_pocket() -> void:
	if filter < strip.get_child_count():
		pockets.ensure_control_visible(strip.get_child(filter) as Control)
	_show_whole_pockets()
	pass

# Draws only the pockets that stand whole between the keys as the strip is scrolled, so an edge
# never cuts one into a stray stroke beside a key.
func _show_whole_pockets(_scrolled: float = 0.0) -> void:
	var seen_from: float = float(pockets.scroll_horizontal)
	var seen_to: float = seen_from + pockets.size.x
	for mark: Node in strip.get_children():
		var spot: Control = mark as Control
		var whole: bool = spot.position.x >= seen_from - EDGE_GRACE \
				and spot.position.x + spot.size.x <= seen_to + EDGE_GRACE
		spot.modulate.a = 1.0 if whole else 0.0
	pass

# The item rows the pocket lets through: the bag, then every ring someone wears, chained up and
# down so the keys stay in the list, the panel beside it reached only by pressing; or a line
# saying the pocket is empty.
func _build_rows() -> void:
	Widgets.clear(rows)
	for item: Item in _save_data.inventory.items:
		if _fits(item):
			rows.add_child(_row(item, null))
	var chief: Character = _save_data.leader()
	if chief != null and chief.weapon != null and _fits(chief.weapon):
		rows.add_child(_row(chief.weapon, chief))
	if filter == Filter.ALL or filter == Filter.RING:
		for one: Character in _save_data.roster:
			for ring: Item in one.rings:
				rows.add_child(_row(ring, one))
	if rows.get_child_count() == 0:
		rows.add_child(Widgets.text_in(tr("Nothing in this pocket"), &"Note"))
		return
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
	var parts: PackedStringArray = [item.title(), tr(item.article.category())]
	if bearer != null:
		parts.append((tr("wielded by %s") if item.slot() == Article.Slot.WEAPON
				else tr("worn by %s")) % bearer.display_name)
	var called: Label = Widgets.text_in(ROW_GAP.join(parts), &"Strong")
	called.name = "Called"
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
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
		if child.has_meta(&"item") and child.get_meta(&"item") == item:
			return child as Button
	return null

# Repaints the panel: the chosen item, the reel of whoever is shown (someone the item can be
# for), and what can be done with the item for them; steps back out once the item is gone.
func _paint_panel() -> void:
	if _chosen != null and not _held(_chosen):
		_chosen = null
		if _entered:
			panel_wanted.emit(false)
			return
	if not bearers().has(_shown):
		_shown = bearers()[0]
	_paint_item()
	_build_reel()
	_build_deeds()
	pass

# The chosen item at the head of the panel: its name on the horizon, as large as the room beside
# its picture allows, its tags under the line, its picture (or a stand-in with its initial until
# it has one) resting on it, and its facts as figures over it all; then, in a fixed space that
# scrolls when they run past it, what it does and its lore, back at the top for each new item.
# With nothing chosen the stage stands empty and the words say how to choose.
func _paint_item() -> void:
	var article: Article = _chosen.article if _chosen != null else null
	art.texture = article.picture if article != null else null
	stand_in.visible = art.texture == null
	picture.visible = article != null
	initial.text = tr(article.display_name).left(1) if article != null else ""
	called_line.words = tr(article.display_name) if article != null else ""
	_fit_name()
	_build_facts()
	_build_item_tags()
	effects_line.text = tr(article.blurb) if article != null \
			else tr("Choose an item on the left")
	lore_line.text = tr(article.lore) if article != null and not article.lore.is_empty() else ""
	lore_line.visible = not lore_line.text.is_empty()
	about.scroll_vertical = 0
	pass

# Sets the chosen item's name as large as the panel's width allows, whenever the item or the
# stage's size changes.
func _fit_name() -> void:
	called_line.fit(called_line.words, stage.size.x)
	pass

# The chosen item's facts as figures, each under its small word: a ring's tier, how many are held
# when more than one is, and what one is worth in Sora, under a stroke of the Sora's gold.
func _build_facts() -> void:
	Widgets.clear(facts)
	if _chosen == null:
		return
	if _chosen.slot() == Article.Slot.RING:
		_fact("Tier", tr("Tier"), str(_chosen.tier))
	if _chosen.count > 1:
		_fact("Held", tr("Held"), str(_chosen.count))
	if _chosen.article.value > 0:
		_fact("Worth", tr("Worth"), str(_chosen.article.value), Palette.SORA)
	pass

# One of the chosen item's facts, its column named so a probe can find it.
func _fact(called: String, named: String, figure: String,
		stroke: Color = Color.TRANSPARENT) -> void:
	var column: VBoxContainer = Widgets.figure_column(named, figure, stroke)
	column.name = called
	facts.add_child(column)
	pass

# The tags under the chosen item's name: its kind, and who wears it.
func _build_item_tags() -> void:
	Widgets.clear(item_tags)
	if _chosen == null:
		return
	var named: PackedStringArray = [tr(_chosen.article.category())]
	var wearer: Character = _wearer(_chosen)
	if wearer != null:
		named.append(tr("Worn by %s") % wearer.display_name)
	for word: String in named:
		var tag: Label = Widgets.text_in(word, &"Tagline")
		tag.uppercase = true
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		item_tags.add_child(tag)
	pass

# Whether the bag holds an item still, or someone wears it.
func _held(item: Item) -> bool:
	if _save_data.inventory.items.has(item):
		return true
	for one: Character in _save_data.roster:
		if one.rings.has(item) or one.weapon == item:
			return true
	return false

# Who wears a ring, or null.
func _wearer(item: Item) -> Character:
	for one: Character in _save_data.roster:
		if one.rings.has(item):
			return one
	return null

# The chosen item, what it is, and the buttons that do what can be done with it for whoever is
# shown: put on or take off a ring, wield a weapon or put it away, drink a potion, or the respec
# a tonic opens.
func _build_deeds() -> void:
	Widgets.clear(deeds)
	if _chosen == null:
		return
	if _reborn != null:
		_build_rebirth()
		return
	if _chosen.slot() == Article.Slot.RING:
		_build_ring_deeds()
		return
	if _chosen.slot() == Article.Slot.WEAPON:
		var wielded: bool = _save_data.leader().weapon == _chosen
		deeds.add_child(_deed(tr("Put Away") if wielded else tr("Wield"), func() -> void:
				var done: bool = _save_data.sheathe() if wielded else _save_data.wield(_chosen)
				AudioManager.play_press((&"unequip" if wielded else &"equip") if done
						else &"back")
				refresh(_save_data)))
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
			_shown.mend(brew.amount * _chosen.tier)
			_save_data.inventory.remove(_chosen)
			refresh(_save_data)))
	pass

# What can be done with a ring for whoever is shown: their five ring slots over the button, to
# look at, and Take Off for one they wear or Put On for one they do not; once Put On is pressed,
# the slots take the keys and the button reads Cancel.
func _build_ring_deeds() -> void:
	var wearer: Character = _wearer(_chosen)
	if _placing:
		deeds.add_child(Widgets.text_in(tr(PLACE_NOTE), &"Note"))
	elif wearer != null and wearer != _shown:
		deeds.add_child(Widgets.text_in(tr("Worn by %s") % wearer.display_name, &"Note"))
	var slots: HBoxContainer = HBoxContainer.new()
	slots.name = "Slots"
	slots.add_theme_constant_override(&"separation", 8)
	for index: int in range(Character.RING_SLOTS):
		slots.add_child(_slot(index))
	deeds.add_child(slots)
	var pip: Button = null
	if _placing:
		pip = _deed(tr("Cancel"), _set_placing.bind(false))
		AudioManager.give_sound(pip, &"back")
	elif wearer == _shown:
		pip = _deed(tr("Take Off %s") % _shown.display_name, func() -> void:
				if _save_data.take_ring(_shown, _chosen):
					AudioManager.play_press(&"unequip")
				refresh(_save_data))
	else:
		pip = _deed(tr("Put On %s") % _shown.display_name, _set_placing.bind(true))
	deeds.add_child(pip)
	if not _placing:
		return
	for index: int in range(slots.get_child_count()):
		var slot: Button = slots.get_child(index) as Button
		slot.focus_neighbor_left = slot.get_path_to(slots.get_child(maxi(index - 1, 0)))
		slot.focus_neighbor_right = slot.get_path_to(slots.get_child(mini(index + 1,
				slots.get_child_count() - 1)))
		slot.focus_neighbor_top = NodePath(".")
		slot.focus_neighbor_bottom = slot.get_path_to(pip)
	for side: StringName in [&"focus_neighbor_left", &"focus_neighbor_right",
			&"focus_neighbor_bottom"]:
		pip.set(side, NodePath("."))
	pip.focus_neighbor_top = pip.get_path_to(slots.get_child(0))
	pass

# One of the shown Character's five ring slots: the ring worn there as its picture, or a dash for
# an empty one. It is only looked at until a slot is being chosen for a ring, when it takes the
# keys and the pointer and pressing it puts the ring there.
func _slot(index: int) -> Button:
	var ring: Item = _shown.rings[index] if index < _shown.rings.size() else null
	var pip: Button = Button.new()
	pip.custom_minimum_size = Vector2.ONE * SLOT_SIDE
	pip.theme_type_variation = &"SlotWorn" if ring != null else &"SlotEmpty"
	pip.focus_mode = Control.FOCUS_ALL if _placing else Control.FOCUS_NONE
	pip.mouse_filter = Control.MOUSE_FILTER_STOP if _placing else Control.MOUSE_FILTER_IGNORE
	if ring == null:
		pip.text = "—"
		pip.tooltip_text = tr("An empty ring slot")
	else:
		var worn: PanelContainer = Widgets.item_picture(ring.article, SLOT_PICTURE)
		pip.add_child(worn)
		worn.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		pip.tooltip_text = "%s\n%s" % [ring.title(), tr(ring.article.blurb)]
	AudioManager.give_sound(pip, AudioManager.SILENT)
	pip.pressed.connect(_place.bind(index))
	return pip

# Starts choosing which of the five slots the chosen ring goes into, or gives it up: while it
# lasts only the slots and Cancel can be reached, the rows, the pockets and the reel let be.
func _set_placing(on: bool) -> void:
	_placing = on
	for nest: Node in [rows, tabs, reel]:
		for part: Node in nest.find_children("*", "BaseButton", true, false):
			(part as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE if on \
					else Control.MOUSE_FILTER_STOP
	for row: Node in rows.get_children():
		if row is Button:
			(row as Button).focus_mode = Control.FOCUS_NONE if on else Control.FOCUS_ALL
	_build_deeds()
	var slots: Node = deeds.get_node_or_null(^"Slots")
	if on and slots != null:
		(slots.get_child(mini(_shown.rings.size(), Character.RING_SLOTS - 1)) as Button) \
				.grab_focus()
	else:
		Widgets.grab_first_focus(deeds)
	pass

# Puts the chosen ring into a slot of whoever is shown (SaveData.wear_ring_at()) and ends the
# choosing.
func _place(slot: int) -> void:
	if not _placing:
		return
	AudioManager.play_press(&"equip" if _save_data.wear_ring_at(_shown, _chosen, slot)
			else &"refuse")
	_placing = false
	refresh(_save_data)
	Widgets.grab_first_focus.call_deferred(deeds)
	pass

# What a Tonic of Rebirth offers: every node of the tree back, to buy again
# on the tree; drink it, or go back.
func _build_rebirth() -> void:
	var head: Label = Widgets.text_in(tr("%s drinks the Tonic of Rebirth: every node of the "
			+ "tree is given back, with the %d Sora they cost. Where they start stays as it is.")
			% [_shown.display_name, SkillTree.paid_by(_shown.level)], &"Detail")
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deeds.add_child(head)
	deeds.add_child(_deed(tr("Drink the Tonic"), func() -> void:
			AudioManager.play_press(&"use")
			_save_data.rebirth()
			_save_data.inventory.remove(_reborn)
			_reborn = null
			refresh(_save_data)))
	deeds.add_child(_deed(tr("Back"), func() -> void:
			AudioManager.play_press(&"back")
			_reborn = null
			refresh(_save_data)))
	pass

# One button of what can be done, wired to do it.
func _deed(text: String, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = PICK_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = text
	pip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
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
		reel.add_child(Widgets.action_cap(&"focus_left"))
		reel.add_child(_near_face(order[posmod(at - 1, order.size())], -1))
	reel.add_child(_now_face(_shown))
	if turns:
		reel.add_child(_near_face(order[posmod(at + 1, order.size())], 1))
		reel.add_child(Widgets.action_cap(&"focus_right"))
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
	var face: Face = _face(one, NEAR_FACE)
	face.set_anchors_preset(Control.PRESET_FULL_RECT)
	pip.add_child(face)
	pip.pressed.connect(turn_bearer.bind(step))
	return pip

# A square portrait, in greys for someone left at the tower.
func _face(one: Character, wide: float) -> Face:
	var face: Face = Face.of(one, wide)
	face.material = null if one.in_party else Widgets.greyscale()
	return face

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

# Whether one item belongs in the current pocket.
func _fits(item: Item) -> bool:
	return filter == Filter.ALL or item.article.category() == CATEGORIES[filter]
