class_name GrimoireTab
extends MenuTab

# The Grimoire: where the leader, a mage, writes spells (Roberto, November 2026). On the left
# panel, the spells already written, each called by its Principia in their order, with the slot it
# is set in. On the centre one, the spell in hand: its nature, the ten Principia always in their
# order (one already applied is spent, and carries its step's number), the steps applied so far
# with the places still open after them, and how many steps the journey has open of the ten there
# can be (`SaveData.steps_open`). On the right one, what the spell does and its cooldown, compiled
# as the leader would cast it now (`Character.plan_of()`), so the words are the cast's own, and the
# four slots: setting it in one writes it; a written spell can be torn out. A page of its own,
# which pauses the game. Only Offensive is written yet: the other natures are shown and cannot be
# chosen.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SLOTS: Array[String] = ["Down", "Up", "Right", "Left"]
const NEW: String = "New Spell"
const BLANK: String = "Apply a Principium to begin."
const UNWRITTEN: String = "This nature is not written yet."
const FULL: String = "The Grimoire is full: tear a page out first."
const COUNT: String = "%d of %d pages"
const ROW_SIZE: Vector2 = Vector2(0.0, 44.0)
const CELL_SIZE: Vector2 = Vector2(240.0, 44.0)
const DEED_SIZE: Vector2 = Vector2(240.0, 44.0)
const STEP_SIGN: String = "%d  %s"
const OPEN_SIGN: String = "%d  ·"
const ROOM: String = "%d of %d steps open. More are found out in the world."
const SECONDS: String = "%.1f s"

# -------------------------------------------------------------------------------------------------

@onready var written: VBoxContainer = %Written
@onready var count: Label = %Count
@onready var natures: GridContainer = %Natures
@onready var principia: GridContainer = %Principia
@onready var steps: HFlowContainer = %Steps
@onready var room: Label = %Room
@onready var does: VBoxContainer = %Does
@onready var facts: HBoxContainer = %Facts
@onready var deeds: HFlowContainer = %Deeds

var draft: Spell = Spell.new()

var _save_data: SaveData = null
var _names: Dictionary[StringName, String] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The page of the Grimoire the spell in hand is written on, or `SaveData.NO_SPELL`.
func page_of_draft() -> int:
	for page: int in range(_save_data.spells.size()):
		if _save_data.spells[page].same_as(draft):
			return page
	return SaveData.NO_SPELL

# What a spell is called: its Principia in the order applied.
func title_of(spell: Spell) -> String:
	var cast_as: SpellShape = SpellShape.find(spell.shape)
	var called: PackedStringArray = [tr(cast_as.display_name) if cast_as != null else ""]
	for step: StringName in spell.steps:
		called.append(tr(_names.get(step, String(step))))
	return ", ".join(called)

# Takes a written spell in hand.
func take_page(page: int) -> void:
	var kept: Spell = _save_data.spells[page]
	draft = kept.copied()
	_show_desk()
	pass

# Begins a new spell of the nature in hand.
func begin_new() -> void:
	draft = Spell.of(draft.nature, [], draft.shape)
	_show_desk()
	pass

# Applies a Principium to the spell in hand as its next step.
func apply(principium: StringName) -> void:
	if draft.take(principium, _save_data.steps_open):
		AudioManager.play_press(&"equip")
		_show_desk()
	pass

# Takes the last step off the spell in hand.
func take_back() -> void:
	if not draft.steps.is_empty():
		draft.steps.pop_back()
		AudioManager.play_press(&"unequip")
		_show_desk()
	pass

# Sets the spell in hand in a slot, writing it into the Grimoire when it is not there yet.
func set_in(slot: int) -> void:
	var page: int = _save_data.write_spell(draft)
	var done: bool = page != SaveData.NO_SPELL and _save_data.equip_spell(slot, page)
	AudioManager.play_press(&"equip" if done else &"back")
	if not done and draft.sound():
		PauseMenu.say(tr(FULL))
	_show_all()
	pass

# Tears the spell in hand out of the Grimoire.
func tear_out() -> void:
	if _save_data.erase_spell(page_of_draft()):
		AudioManager.play_press(&"unequip")
	_show_all()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns the Principia's names.
func _ready() -> void:
	for home: Principium in SkillTree.listed():
		_names[home.key] = home.display_name
	pass

# Repaints the Grimoire from the run, the first written spell in hand when none is.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	if draft.steps.is_empty() and not save_data.spells.is_empty():
		draft = save_data.spells[0].copied()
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
	if again != null and again.focus_mode != Control.FOCUS_NONE and is_visible_in_tree():
		again.grab_focus()
	elif not was.is_empty() and is_visible_in_tree():
		take_focus()
	pass

# Lists the written spells under the row that begins a new one.
func _show_written() -> void:
	Widgets.clear(written)
	written.add_child(_pick("New", tr(NEW), &"", ROW_SIZE, begin_new))
	for page: int in range(_save_data.spells.size()):
		var slot: int = _save_data.slot_of(page)
		var words: String = title_of(_save_data.spells[page])
		if slot != SaveData.NO_SPELL:
			words = "%s  ·  %s" % [words, tr(SLOTS[slot])]
		var row: Button = _pick("Page%d" % page, words, &"", ROW_SIZE, take_page.bind(page))
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		written.add_child(row)
	count.text = tr(COUNT) % [_save_data.spells.size(), SaveData.SPELLS_MOST]
	pass

# Shows the spell in hand: its nature, what can still be applied, its steps, what it does and
# where it can be set.
func _show_desk(quiet: bool = true) -> void:
	var held: Control = get_viewport().gui_get_focus_owner()
	var was: NodePath = get_path_to(held) if quiet and held != null and is_ancestor_of(held) \
			else NodePath()
	Widgets.clear(natures)
	for nature: Spell.Nature in Spell.NATURES:
		var pip: Button = _pick(Spell.NATURES[nature], tr(Spell.NATURES[nature]),
				&"PocketOn" if nature == draft.nature else &"PocketOff", DEED_SIZE,
				_turn_nature.bind(nature))
		pip.disabled = not StepRule.written(nature)
		pip.tooltip_text = tr(UNWRITTEN) if pip.disabled else ""
		natures.add_child(pip)
	Widgets.clear(principia)
	for home: Principium in SkillTree.listed():
		var at: int = draft.steps.find(home.key)
		var cell: Button = _pick(String(home.key).to_pascal_case(), tr(home.display_name)
				if at < 0 else STEP_SIGN % [at + 1, tr(home.display_name)], &"", CELL_SIZE,
				apply.bind(home.key))
		cell.disabled = not draft.can_take(home.key, _save_data.steps_open)
		principia.add_child(cell)
	Widgets.clear(steps)
	for index: int in range(draft.steps.size()):
		steps.add_child(Widgets.text_in(STEP_SIGN % [index + 1,
				tr(_names.get(draft.steps[index], ""))], &"Strong"))
	for index: int in range(draft.steps.size(), _save_data.steps_open):
		steps.add_child(Widgets.text_in(OPEN_SIGN % (index + 1), &"Note"))
	if not draft.steps.is_empty():
		steps.add_child(_pick("TakeBack", tr("Take Back"), &"", DEED_SIZE, take_back))
	room.text = tr(ROOM) % [_save_data.steps_open, Spell.STEPS_MOST]
	_show_plan()
	if not was.is_empty() and is_visible_in_tree():
		var again: Control = get_node_or_null(was) as Control
		if again != null and again.focus_mode != Control.FOCUS_NONE and not _barred(again):
			again.grab_focus()
		else:
			Widgets.grab_first_focus(principia)
	pass

# Writes what the spell in hand does, line by line, with its cooldown and what one blow of it
# lands, and offers the four slots and, for a written one, tearing it out.
func _show_plan() -> void:
	Widgets.clear(does)
	Widgets.clear(facts)
	Widgets.clear(deeds)
	var plan: SpellPlan = _save_data.leader().plan_of(draft)
	if not plan.sound:
		does.add_child(Widgets.text_in(tr(BLANK), &"Flavour"))
		return
	for line: String in plan.describe():
		var words: Label = Widgets.text_in(tr(line), &"Detail")
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		does.add_child(words)
	var wait: VBoxContainer = Widgets.figure_column(tr("Cooldown"), SECONDS % plan.cooldown)
	wait.name = "Cooldown"
	facts.add_child(wait)
	var blow: VBoxContainer = Widgets.figure_column(tr("Blow"), str(plan.damage))
	blow.name = "Blow"
	facts.add_child(blow)
	var page: int = page_of_draft()
	var slot: int = _save_data.slot_of(page)
	for index: int in range(SLOTS.size()):
		deeds.add_child(_pick(SLOTS[index], tr(SLOTS[index]),
				&"PocketOn" if index == slot else &"PocketOff", DEED_SIZE,
				set_in.bind(index)))
	if page != SaveData.NO_SPELL:
		deeds.add_child(_pick("TearOut", tr("Tear Out"), &"", DEED_SIZE, tear_out))
	pass

# Turns the spell in hand to another nature, its steps kept where that nature has their rules.
func _turn_nature(nature: Spell.Nature) -> void:
	if nature == draft.nature or not StepRule.written(nature):
		return
	draft = draft.copied()
	draft.nature = nature
	_show_desk()
	pass

# One button of the page: named for a probe to find, in a kind of the skin, as large as asked.
func _pick(called: String, words: String, kind: StringName, least: Vector2,
		hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.name = called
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
