class_name GrimoireTab
extends MenuTab

# The Grimoire: where the leader, a mage, writes spells (Roberto, November 2026). A page of its
# own, which pauses the game, on the three panels every page has, opened by itself from a site
# to rest at or the Tower's lectern and never from the overlay (MenuTab.on_overlay off; Roberto,
# November 2026: spells are not written anywhere).
#
# On the left, the spells written: a row each, turning over onto the sand with the focus, with
# the spell's picture drawn from its own effects (SpellIcon), its name, the marks of what it is
# made of in order (its shape, its element, its steps), and, for one set in a slot, the key
# that slot answers to on its pill (KeyCap: the D-pad's arm on a controller, 1 to 4 on a
# keyboard), so what is set and what is not reads at a glance. New Spell heads them.
#
# In the middle, the desk, where the spell in hand is made, from its base up, each row of it
# named by a kicker over it. Its name, which is the mage's to give and until then is made from
# its element and its shape. Its nature. Its **Shape**, which is how it is cast, and its
# **element**, each a row of cells, a mark over a name, the one chosen underlined. Then the ten
# Principia always in their order, as cells of the same kind: one already applied is spent and
# carries its step's number in its corner. Then the steps applied so far, in order, with the
# places still open after them: a step is taken in hand by pressing it and moved earlier or
# later or taken off, since a step changes the spell as the ones before it left it and their
# order is meaning; with none in hand the last one is meant. At its foot, **what writing it
# costs**, beside the Sora held, and **Write** (Rewrite, for a written spell changed): the spell
# in hand is a draft until it is written, for what it is made of (Spell.price(),
# SaveData.buy_spell(); Roberto, November 2026: creating a spell costs Sora), over its own page
# when it was taken from one, or on a new page; a line says why it cannot be written when it
# cannot (written as it stands, too dear, the Grimoire full).
#
# On the right, the spell, laid out as the Inventory lays out an item: its picture on a slab of
# its own with its cooldown and its blow as figures beside it, compiled as the leader would
# cast it now (`Character.plan_of()`); **its name the panel's one large word**, standing on a
# horizon, with what kind it is in tags under the line; what it does, line by line; and **Set
# In**: the four slots laid out as the HUD lays them, Up over Left and Right over Down, each a
# square plate with the picture of the spell set there and its key on a pill, the one the
# spell in hand is set in underlined. Pressing a slot sets the spell in hand there, out of the
# slot it was in; pressing the one it is in takes it out. A spell is set only once it is
# written. A written spell can be torn out.
#
# Only Offensive is written yet: the other natures are shown and cannot be chosen. Every cell
# is made once and repainted, so the keys stay where they are as the spell changes.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SLOTS: Array[String] = ["Down", "Up", "Right", "Left"]
const SLOT_CELLS: Dictionary[int, int] = {1: 1, 3: 3, 5: 2, 7: 0}
const NEW: String = "New Spell"
const UNWRITTEN: String = "This nature is not written yet."
const FULL: String = "The Grimoire is full: tear a page out first."
const WRITTEN: String = "It is written as it stands."
const SHORT: String = "The purse holds %d Sora of the %d it costs."
const UNSET: String = "Write it to set it in a slot."
const SETTING: String = "Press a slot to set it there, or the one it is in to take it out."
const COUNT: String = "%d of %d pages"
const ROOM: String = "%d of %d steps open. More are found out in the world."
const SECONDS: String = "%.1f s"
const MADE_NAME: String = "%s %s"
const OPEN_SIGN: String = "%d  ·"
const STEP_TAG: String = "Step"
const TAG_AT: Vector2 = Vector2(6.0, 2.0)

# -------------------------------------------------------------------------------------------------

const ROW_SIZE: Vector2 = Vector2(0.0, 64.0)
const NEW_SIZE: Vector2 = Vector2(0.0, 48.0)
const CELL_SIZE: Vector2 = Vector2(92.0, 56.0)
const ELEMENT_SIZE: Vector2 = Vector2(76.0, 56.0)
const PRINCIPIUM_SIZE: Vector2 = Vector2(96.0, 56.0)
const NATURE_SIZE: Vector2 = Vector2(116.0, 40.0)
const STEP_SIZE: Vector2 = Vector2(64.0, 44.0)
const SLOT_SIDE: float = 76.0
const SLOT_PICTURE: float = 52.0
const KEY_EDGE: int = 4
const DEED_SIZE: Vector2 = Vector2(150.0, 40.0)
const ROW_ICON: float = 48.0
const ROW_MARK: float = 18.0
const ROW_EDGE: int = 8
const CELL: StringName = &"MarkCell"
const CELL_ON: StringName = &"MarkCellOn"
const NO_STEP: int = -1

# -------------------------------------------------------------------------------------------------

@onready var written: VBoxContainer = %Written
@onready var count: Label = %Count
@onready var called: LineEdit = %Called
@onready var natures: HBoxContainer = %Natures
@onready var shapes: HBoxContainer = %Shapes
@onready var elements: GridContainer = %Elements
@onready var principia: GridContainer = %Principia
@onready var steps: HFlowContainer = %Steps
@onready var earlier: Button = %Earlier
@onready var later: Button = %Later
@onready var take_off: Button = %TakeOff
@onready var room: Label = %Room
@onready var price: HBoxContainer = %Price
@onready var write: Button = %Write
@onready var write_note: Label = %WriteNote
@onready var stage: Control = %Stage
@onready var picture: SpellIcon = %Picture
@onready var facts: VBoxContainer = %Facts
@onready var named: FitLine = %Named
@onready var horizon: Hairline = %Horizon
@onready var kinds: HBoxContainer = %Kinds
@onready var does: VBoxContainer = %Does
@onready var slots: GridContainer = %Slots
@onready var slot_note: Label = %SlotNote
@onready var deeds: HFlowContainer = %Deeds

var draft: Spell = Spell.new()
var picked: int = NO_STEP

var _save_data: SaveData = null
var _page: int = SaveData.NO_SPELL
var _homes: Dictionary[StringName, Principium] = {}
var _opened: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The page of the Grimoire the spell in hand is written on as it stands: the one it was taken
# from, unless it has been changed since, or any other page of the same spell; else
# `SaveData.NO_SPELL`.
func page_of_draft() -> int:
	if _page >= 0 and _page < _save_data.spells.size() and _save_data.spells[_page].same_as(draft):
		return _page
	for page: int in range(_save_data.spells.size()):
		if _save_data.spells[page].same_as(draft):
			return page
	return SaveData.NO_SPELL

# The page the spell in hand was taken from, to be written over, or `SaveData.NO_SPELL` for a
# new spell.
func source_page() -> int:
	return _page

# What a spell is called: the name its mage gave it, or else one made from what it is.
func name_of(spell: Spell) -> String:
	return spell.title if not spell.title.is_empty() else made_name(spell)

# The name made for a spell from what it is: its element, when it has one, and its shape.
func made_name(spell: Spell) -> String:
	var cast_as: SpellShape = SpellShape.find(spell.shape)
	var made_of: SpellElement = SpellElement.find(spell.element)
	var shaped: String = tr(cast_as.display_name) if cast_as != null else ""
	if made_of == null or made_of.plain():
		return shaped
	return tr(MADE_NAME) % [tr(made_of.display_name), shaped]

# Why the spell in hand cannot be written now, as the desk says it; nothing when it can.
func why_unwritable() -> String:
	if not StepRule.written(draft.nature) or not draft.sound():
		return tr(UNWRITTEN)
	if page_of_draft() != SaveData.NO_SPELL:
		return tr(WRITTEN)
	if _page == SaveData.NO_SPELL and _save_data.spells.size() >= SaveData.SPELLS_MOST:
		return tr(FULL)
	if _save_data.inventory.currency < draft.price():
		return tr(SHORT) % [_save_data.inventory.currency, draft.price()]
	return ""

# Takes a written spell in hand.
func take_page(page: int) -> void:
	draft = _save_data.spells[page].copied()
	_page = page
	picked = NO_STEP
	_show_desk()
	pass

# Begins a new spell of the nature and the shape in hand, of no element, step or name.
func begin_new() -> void:
	draft = Spell.of(draft.nature, [], draft.shape)
	_page = SaveData.NO_SPELL
	picked = NO_STEP
	_show_desk()
	pass

# Names the spell in hand, and the page it is written on if it is written as it stands; the
# name of a spell not written yet is written with it.
func rename(words: String) -> void:
	var given: String = words.strip_edges().left(Spell.TITLE_MOST)
	if given == draft.title:
		return
	draft.title = given
	_save_data.rename_spell(page_of_draft(), given)
	_show_written()
	_show_plan()
	pass

# Has the spell in hand cast in another shape.
func set_shape(cast_as: StringName) -> void:
	if draft.shape != cast_as and SpellShape.find(cast_as) != null:
		draft.shape = cast_as
		AudioManager.play_press(&"equip")
		_show_desk()
	pass

# Has the spell in hand made of another element, or of none for pure Rún.
func set_element(made_of: StringName) -> void:
	var wanted: StringName = &"" if made_of == SpellElement.NONE else made_of
	if draft.element != wanted and SpellElement.find(wanted) != null:
		draft.element = wanted
		AudioManager.play_press(&"equip")
		_show_desk()
	pass

# Applies a Principium to the spell in hand as its next step.
func apply(principium: StringName) -> void:
	if draft.take(principium, _save_data.steps_open):
		picked = NO_STEP
		AudioManager.play_press(&"equip")
		_show_desk()
	pass

# Takes a step of the spell in hand in hand, or lets go of the one that was.
func pick_step(at: int) -> void:
	picked = NO_STEP if at == picked else at
	_show_desk()
	pass

# The step that Earlier, Later and Take Off act on: the one in hand, else the last; none for
# a spell of no step.
func step_in_hand() -> int:
	return picked if picked >= 0 and picked < draft.steps.size() else draft.steps.size() - 1

# Moves the step in hand one earlier or one later in the spell, and keeps it in hand.
func move_step(to_later: bool) -> void:
	var at: int = step_in_hand()
	if draft.move_step(at, to_later):
		picked = at + (1 if to_later else -1)
		AudioManager.play_press(&"equip")
		_show_desk()
	pass

# Takes the step in hand off the spell.
func take_step_off() -> void:
	var at: int = step_in_hand()
	if at >= 0:
		draft.steps.remove_at(at)
		picked = NO_STEP
		AudioManager.play_press(&"unequip")
		_show_desk()
	pass

# Writes the spell in hand into the Grimoire for its price: over the page it was taken from, or
# on a new page; refused, with a sound, when it cannot be written now.
func write_draft() -> void:
	var page: int = _save_data.buy_spell(draft, _page) if why_unwritable().is_empty() \
			else SaveData.NO_SPELL
	if page == SaveData.NO_SPELL:
		AudioManager.play_press(&"refuse")
		return
	_page = page
	AudioManager.play_press(&"raise")
	_show_all()
	pass

# Sets the spell in hand in a slot, out of the one it was in, or takes it out of the slot it is
# already in; refused for a spell not written as it stands.
func set_in(slot: int) -> void:
	var page: int = page_of_draft()
	if page == SaveData.NO_SPELL:
		AudioManager.play_press(&"refuse")
		return
	var out: bool = _save_data.slot_of(page) == slot
	_save_data.equip_spell(slot, SaveData.NO_SPELL if out else page)
	AudioManager.play_press(&"unequip" if out else &"equip")
	_show_all()
	pass

# Tears the spell in hand out of the Grimoire: it stays in hand, written nowhere.
func tear_out() -> void:
	if _save_data.erase_spell(page_of_draft()):
		_page = SaveData.NO_SPELL
		AudioManager.play_press(&"unequip")
	_show_all()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns the Principia, makes every cell of the desk once, and wires the name, the steps' three
# deeds and writing; keeps the spell's name fitted to the stage.
func _ready() -> void:
	for home: Principium in SkillTree.listed():
		_homes[home.key] = home
	for nature: Spell.Nature in Spell.NATURES:
		var pip: Button = _pick(Spell.NATURES[nature], tr(Spell.NATURES[nature]), CELL,
				NATURE_SIZE, _turn_nature.bind(nature))
		pip.set_meta(&"nature", nature)
		natures.add_child(pip)
	for cast_as: SpellShape in SpellShape.listed():
		shapes.add_child(_cell(String(cast_as.key).to_pascal_case(), tr(cast_as.display_name),
				cast_as.mark, CELL_SIZE, set_shape.bind(cast_as.key)))
	for made_of: SpellElement in SpellElement.listed():
		elements.add_child(_cell(String(made_of.key).to_pascal_case(),
				tr(made_of.display_name), made_of.mark, ELEMENT_SIZE,
				set_element.bind(made_of.key)))
	for home: Principium in SkillTree.listed():
		var cell: Button = _cell(String(home.key).to_pascal_case(), tr(home.display_name),
				home.mark, PRINCIPIUM_SIZE, apply.bind(home.key))
		cell.clip_text = false
		cell.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		var tag: Label = Widgets.text_in("", &"Tally")
		tag.name = STEP_TAG
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag.position = TAG_AT
		cell.add_child(tag)
		principia.add_child(cell)
	called.max_length = Spell.TITLE_MOST
	called.text_submitted.connect(rename)
	called.focus_exited.connect(func() -> void: rename(called.text))
	earlier.pressed.connect(move_step.bind(false))
	later.pressed.connect(move_step.bind(true))
	take_off.pressed.connect(take_step_off)
	write.pressed.connect(write_draft)
	stage.resized.connect(_fit_name)
	visibility_changed.connect(func() -> void:
			if visible:
				horizon.draw_in(Hairline.DRAW_TIME * 2.0))
	pass

# The language changed: the buttons made once take their names again in it, since they set
# their words themselves and are never made anew.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_name_cells()
	pass

# Repaints the Grimoire from the run; the first time, with the first written spell in hand.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	if not _opened and not save_data.spells.is_empty():
		draft = save_data.spells[0].copied()
		_page = 0
	_opened = true
	_show_all()
	pass

# Puts the keys on the spell in hand's row, or on the first row there is.
func take_focus() -> void:
	var page: int = page_of_draft()
	var row: Control = written.get_child(page + 1) as Control if page >= 0 \
			else written.get_child(0) as Control
	if row != null:
		row.grab_focus()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints both sides, keeping the keys where they were as nearly as it can.
func _show_all() -> void:
	var held: Control = get_viewport().gui_get_focus_owner()
	var was: NodePath = get_path_to(held) if held != null and is_ancestor_of(held) \
			else NodePath()
	_show_written()
	_show_desk(false)
	var again: Control = get_node_or_null(was) as Control if not was.is_empty() else null
	if again != null and again.focus_mode != Control.FOCUS_NONE and not _barred(again) \
			and is_visible_in_tree():
		again.grab_focus()
	elif not was.is_empty() and is_visible_in_tree():
		take_focus()
	pass

# Lists the written spells under the row that begins a new one, chained up and down.
func _show_written() -> void:
	Widgets.clear(written)
	var start: Button = _pick("New", "", &"Row", NEW_SIZE, begin_new)
	var start_words: Label = Widgets.text_in(tr(NEW), &"Strong")
	start_words.name = "Title"
	start_words.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE,
			Control.PRESET_MODE_MINSIZE, ROW_EDGE * 2)
	start_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	start_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start.add_child(start_words)
	Widgets.sand_on_focus(start)
	written.add_child(start)
	for page: int in range(_save_data.spells.size()):
		written.add_child(_row(page))
	var rows: Array[Node] = written.get_children()
	for index: int in range(rows.size()):
		var row: Button = rows[index] as Button
		row.focus_neighbor_top = row.get_path_to(rows[maxi(index - 1, 0)])
		row.focus_neighbor_bottom = row.get_path_to(rows[mini(index + 1, rows.size() - 1)])
	count.text = tr(COUNT) % [_save_data.spells.size(), SaveData.SPELLS_MOST]
	pass

# The row of one written spell: its picture, its name over the marks of what it is made of,
# and, set in a slot, that slot's key on its pill; it turns over onto the sand with the focus.
func _row(page: int) -> Button:
	var spell: Spell = _save_data.spells[page]
	var row: Button = _pick("Page%d" % page, "", &"Row", ROW_SIZE, take_page.bind(page))
	var line: HBoxContainer = HBoxContainer.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 12)
	line.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE,
			ROW_EDGE)
	row.add_child(line)
	line.add_child(SpellIcon.of(_save_data.leader().plan_of(spell), ROW_ICON))
	var words: VBoxContainer = VBoxContainer.new()
	words.name = "Words"
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(words)
	var heading: Label = Widgets.text_in(name_of(spell), &"Strong")
	heading.name = "Title"
	heading.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	heading.clip_text = true
	words.add_child(heading)
	words.add_child(_marks_of(spell))
	var slot: int = _save_data.slot_of(page)
	if slot != SaveData.NO_SPELL:
		var pill: KeyCap = Widgets.action_cap(MotionInput.SPELLS[slot])
		pill.name = "Key"
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(pill)
	Widgets.sand_on_focus(row)
	return row

# The marks of what a spell is made of, in a line, in the ink of the words beside them: its
# shape, its element when it has one, and its steps in their order.
func _marks_of(spell: Spell) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.name = "Marks"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 6)
	var cast_as: SpellShape = SpellShape.find(spell.shape)
	var made_of: SpellElement = SpellElement.find(spell.element)
	var signs: Array[Texture2D] = [cast_as.mark if cast_as != null else null]
	if made_of != null and not made_of.plain():
		signs.append(made_of.mark)
	for step: StringName in spell.steps:
		signs.append(_homes[step].mark if _homes.has(step) else null)
	for sign_of: Texture2D in signs:
		line.add_child(MarkGlyph.of(sign_of, ROW_MARK))
	return line

# Shows the spell in hand on the desk: its name, its nature, its shape and element, what can
# still be applied, its steps and what may be done with the one in hand, and what writing it
# costs; then the spell itself.
func _show_desk(quiet: bool = true) -> void:
	var held: Control = get_viewport().gui_get_focus_owner()
	var was: NodePath = get_path_to(held) if quiet and held != null and is_ancestor_of(held) \
			else NodePath()
	if not called.has_focus():
		called.text = draft.title
	called.placeholder_text = made_name(draft)
	for pip: Node in natures.get_children():
		var nature: Spell.Nature = (pip as Button).get_meta(&"nature") as Spell.Nature
		(pip as Button).theme_type_variation = CELL_ON if nature == draft.nature else CELL
		(pip as Button).disabled = not StepRule.written(nature)
		(pip as Button).tooltip_text = tr(UNWRITTEN) if (pip as Button).disabled else ""
	for cast_as: SpellShape in SpellShape.listed():
		(shapes.get_node(String(cast_as.key).to_pascal_case()) as Button).theme_type_variation \
				= CELL_ON if cast_as.key == draft.shape else CELL
	var chosen: StringName = SpellElement.NONE if draft.element.is_empty() else draft.element
	for made_of: SpellElement in SpellElement.listed():
		(elements.get_node(String(made_of.key).to_pascal_case()) as Button) \
				.theme_type_variation = CELL_ON if made_of.key == chosen else CELL
	for home: Principium in SkillTree.listed():
		var at: int = draft.steps.find(home.key)
		var cell: Button = principia.get_node(String(home.key).to_pascal_case()) as Button
		(cell.get_node(STEP_TAG) as Label).text = str(at + 1) if at >= 0 else ""
		cell.disabled = not draft.can_take(home.key, _save_data.steps_open)
	_show_steps()
	room.text = tr(ROOM) % [_save_data.steps_open, Spell.STEPS_MOST]
	_show_writing()
	_show_plan()
	if not was.is_empty() and is_visible_in_tree():
		var again: Control = get_node_or_null(was) as Control
		if again != null and again.focus_mode != Control.FOCUS_NONE and not _barred(again):
			again.grab_focus()
		else:
			Widgets.grab_first_focus(principia)
	pass

# Lays the steps applied out in their order, the one in hand underlined, with the places
# still open after them, and says which of the three deeds can be done to the one in hand.
func _show_steps() -> void:
	Widgets.clear(steps)
	for index: int in range(draft.steps.size()):
		var home: Principium = _homes.get(draft.steps[index])
		var cell: Button = _pick("Step%d" % (index + 1), str(index + 1),
				CELL_ON if index == picked else CELL, STEP_SIZE, pick_step.bind(index))
		cell.icon = home.mark if home != null else null
		cell.tooltip_text = tr(home.display_name) if home != null else ""
		steps.add_child(cell)
	for index: int in range(draft.steps.size(), _save_data.steps_open):
		var place: Label = Widgets.text_in(OPEN_SIGN % (index + 1), &"Note")
		place.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		steps.add_child(place)
	var at: int = step_in_hand()
	earlier.disabled = at <= 0
	later.disabled = at < 0 or at >= draft.steps.size() - 1
	take_off.disabled = at < 0
	pass

# What writing the spell in hand costs, as a figure under a small word over a stroke of the
# Sora's gold, beside the Sora held; Write, or Rewrite for a written spell changed, barred with
# a line that says why when it cannot be written now.
func _show_writing() -> void:
	Widgets.clear(price)
	_fact(price, "Price", tr("Price"), str(draft.price()), Palette.SORA)
	_fact(price, "Held", tr("Held"), str(_save_data.inventory.currency), Palette.SORA)
	write.text = tr("Rewrite") if _page != SaveData.NO_SPELL else tr("Write")
	var why: String = why_unwritable()
	write.disabled = not why.is_empty()
	write_note.text = why
	pass

# Shows the spell in hand as the leader would cast it: its picture, its cooldown and blow as
# figures, its name on the horizon with its kinds under it, what it does line by line, the four
# slots as the HUD lays them, and, for a written one, tearing it out.
func _show_plan() -> void:
	Widgets.clear(does)
	Widgets.clear(facts)
	Widgets.clear(kinds)
	Widgets.clear(slots)
	Widgets.clear(deeds)
	var plan: SpellPlan = _save_data.leader().plan_of(draft)
	picture.show_plan(plan if plan.sound else null)
	named.words = name_of(draft)
	_fit_name()
	var cast_as: SpellShape = SpellShape.find(draft.shape)
	var made_of: SpellElement = SpellElement.find(draft.element)
	var tags: PackedStringArray = [tr(Spell.NATURES[draft.nature])]
	if cast_as != null:
		tags.append(tr(cast_as.display_name))
	if made_of != null:
		tags.append(tr(made_of.display_name))
	for word: String in tags:
		var tag: Label = Widgets.text_in(word, &"Tagline")
		tag.uppercase = true
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		kinds.add_child(tag)
	if not plan.sound:
		return
	for line: String in plan.describe():
		var words: Label = Widgets.text_in(tr(line), &"Detail")
		words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		does.add_child(words)
	_fact(facts, "Cooldown", tr("Cooldown"), SECONDS % plan.cooldown)
	_fact(facts, "Blow", tr("Blow"), str(plan.damage))
	var page: int = page_of_draft()
	for place: int in range(9):
		if SLOT_CELLS.has(place):
			slots.add_child(_slot_plate(SLOT_CELLS[place], page))
		else:
			var gap: Control = Control.new()
			gap.name = "Gap%d" % place
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.custom_minimum_size = Vector2.ONE * SLOT_SIDE
			slots.add_child(gap)
	_chain_slots()
	slot_note.text = tr(SETTING) if page != SaveData.NO_SPELL else tr(UNSET)
	if page != SaveData.NO_SPELL:
		deeds.add_child(_pick("TearOut", tr("Tear Out"), &"", DEED_SIZE, tear_out))
	pass

# One of the four slots: a square plate with the picture of the spell set there and the key it
# answers to on its pill, underlined when the spell in hand is set there, barred while the
# spell in hand is not written.
func _slot_plate(slot: int, page: int) -> Button:
	var set_there: Spell = _save_data.equipped_spells()[slot]
	var mine: bool = page != SaveData.NO_SPELL and _save_data.slot_of(page) == slot
	var plate: Button = _pick(SLOTS[slot], "", &"SlotChosen" if mine
			else (&"SlotWorn" if set_there != null else &"SlotEmpty"),
			Vector2.ONE * SLOT_SIDE, set_in.bind(slot))
	plate.disabled = page == SaveData.NO_SPELL
	plate.tooltip_text = tr(SLOTS[slot])
	if set_there != null:
		var shown: SpellIcon = SpellIcon.of(_save_data.leader().plan_of(set_there),
				SLOT_PICTURE)
		shown.name = "Picture"
		plate.add_child(shown)
		shown.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	var pill: KeyCap = Widgets.action_cap(MotionInput.SPELLS[slot])
	pill.name = "Key"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(pill)
	pill.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	pill.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE,
			KEY_EDGE)
	return plate

# Chains the four slots as the D-pad is walked: from any arm, the others the way they lie.
func _chain_slots() -> void:
	var up: Button = slots.get_node("Up") as Button
	var left: Button = slots.get_node("Left") as Button
	var right: Button = slots.get_node("Right") as Button
	var down: Button = slots.get_node("Down") as Button
	for plate: Button in [up, left, right, down]:
		plate.focus_neighbor_top = plate.get_path_to(up if plate != up else plate)
		plate.focus_neighbor_bottom = plate.get_path_to(down if plate != down else plate)
		plate.focus_neighbor_left = plate.get_path_to(left if plate != left else plate)
		plate.focus_neighbor_right = plate.get_path_to(right if plate != right else plate)
	pass

# One fact of the spell's as a figure under its small word, a stroke of a colour that means
# something under it, its column named for a probe to find.
func _fact(into: Container, called_as: String, word: String, figure: String,
		stroke: Color = Color.TRANSPARENT) -> void:
	var column: VBoxContainer = Widgets.figure_column(word, figure, stroke)
	column.name = called_as
	into.add_child(column)
	pass

# Sets the spell's name as large as the stage's width allows.
func _fit_name() -> void:
	named.fit(named.words, stage.size.x)
	pass

# Turns the spell in hand to another nature, its steps kept where that nature has their rules.
func _turn_nature(nature: Spell.Nature) -> void:
	if nature == draft.nature or not StepRule.written(nature):
		return
	draft = draft.copied()
	draft.nature = nature
	_show_desk()
	pass

# Names the desk's buttons made once (the natures, and the cells of the shapes, the elements and
# the Principia) again in the language the game speaks now.
func _name_cells() -> void:
	for pip: Node in natures.get_children():
		var nature: Spell.Nature = (pip as Button).get_meta(&"nature") as Spell.Nature
		(pip as Button).text = tr(Spell.NATURES[nature])
	var rows: Array[Container] = [shapes, elements, principia]
	var sources: Array[Array] = [SpellShape.listed(), SpellElement.listed(), SkillTree.listed()]
	for row: int in range(rows.size()):
		for index: int in range(mini(rows[row].get_child_count(), sources[row].size())):
			var source: Resource = sources[row][index] as Resource
			(rows[row].get_child(index) as Button).text = tr(String(source.get(&"display_name")))
	pass

# One cell of the desk: a mark over a name, named for a probe to find, as large as asked.
func _cell(called_as: String, words: String, sign_of: Texture2D, least: Vector2,
		hit: Callable) -> Button:
	var cell: Button = _pick(called_as, words, CELL, least, hit)
	cell.icon = sign_of
	cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	cell.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	cell.clip_text = true
	return cell

# One button of the page: named for a probe to find, in a kind of the skin, as large as asked.
func _pick(called_as: String, words: String, kind: StringName, least: Vector2,
		hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.name = called_as
	pip.text = words
	pip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pip.theme_type_variation = kind
	pip.custom_minimum_size = least
	pip.focus_mode = Control.FOCUS_ALL
	pip.pressed.connect(hit)
	return pip

# Whether a control is a button that cannot be pressed.
func _barred(pip: Control) -> bool:
	return pip is Button and (pip as Button).disabled
