class_name GrimoireTab
extends MenuTab

# The Grimoire: where the leader, a mage, writes spells (Roberto, November 2026). A page of its
# own, which pauses the game, on the three panels every page has.
#
# On the left, the spells already written: a row each, with the spell's picture drawn from its
# own effects (SpellIcon), its name, the marks of what it is made of in order (its shape, its
# element, its steps), and the slot it is set in, drawn as the D-pad with that arm lit.
#
# In the middle, the desk, where the spell in hand is made, from its base up. Its name, which
# is the mage's to give and until then is made from its element and its shape. Its nature. Its
# **Shape**, which is how it is cast, and its **element**, each a row of cells, a mark over a
# name, the one chosen underlined. Then the ten Principia always in their order, as cells of
# the same kind: one already applied is spent and carries its step's number in its corner
# (a cell's name is never added to, since a long one already fills it, and a Principium's is
# never cut short: its column gives way to it). Then the steps
# applied so far, in order, with the places still open after them: a step is taken in hand by
# pressing it and moved earlier or later or taken off, since a step changes the spell as the
# ones before it left it and their order is meaning; with none in hand the last one is meant.
#
# On the right, the spell: its picture large, what it does line by line and its cooldown and
# blow, compiled as the leader would cast it now (`Character.plan_of()`), so the words and the
# picture are the cast's own; and the four slots laid out as the D-pad that casts them, where
# setting it in one writes it into the Grimoire. A written spell can be torn out.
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
const COUNT: String = "%d of %d pages"
const ROOM: String = "%d of %d steps open. More are found out in the world."
const SECONDS: String = "%.1f s"
const MADE_NAME: String = "%s %s"
const KINDS: String = "%s  ·  %s"
const OPEN_SIGN: String = "%d  ·"
const STEP_TAG: String = "Step"
const TAG_AT: Vector2 = Vector2(6.0, 2.0)

# -------------------------------------------------------------------------------------------------

const ROW_SIZE: Vector2 = Vector2(0.0, 64.0)
const CELL_SIZE: Vector2 = Vector2(92.0, 64.0)
const ELEMENT_SIZE: Vector2 = Vector2(76.0, 64.0)
const PRINCIPIUM_SIZE: Vector2 = Vector2(96.0, 64.0)
const NATURE_SIZE: Vector2 = Vector2(116.0, 40.0)
const STEP_SIZE: Vector2 = Vector2(64.0, 44.0)
const SLOT_SIZE: Vector2 = Vector2(112.0, 40.0)
const DEED_SIZE: Vector2 = Vector2(150.0, 40.0)
const ROW_ICON: float = 48.0
const ROW_MARK: float = 18.0
const ROW_SLOT: float = 30.0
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
@onready var picture: SpellIcon = %Picture
@onready var named: Label = %Named
@onready var kinds: Label = %Kinds
@onready var does: VBoxContainer = %Does
@onready var facts: HBoxContainer = %Facts
@onready var slots: GridContainer = %Slots
@onready var deeds: HFlowContainer = %Deeds

var draft: Spell = Spell.new()
var picked: int = NO_STEP

var _save_data: SaveData = null
var _homes: Dictionary[StringName, Principium] = {}
var _opened: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The page of the Grimoire the spell in hand is written on, or `SaveData.NO_SPELL`.
func page_of_draft() -> int:
	for page: int in range(_save_data.spells.size()):
		if _save_data.spells[page].same_as(draft):
			return page
	return SaveData.NO_SPELL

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

# Takes a written spell in hand.
func take_page(page: int) -> void:
	draft = _save_data.spells[page].copied()
	picked = NO_STEP
	_show_desk()
	pass

# Begins a new spell of the nature and the shape in hand, of no element, step or name.
func begin_new() -> void:
	draft = Spell.of(draft.nature, [], draft.shape)
	picked = NO_STEP
	_show_desk()
	pass

# Names the spell in hand, and the page it is written on if it is written.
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

# Learns the Principia, makes every cell of the desk once, and wires the name and the steps'
# three deeds.
func _ready() -> void:
	for home: Principium in SkillTree.listed():
		_homes[home.key] = home
	for nature: Spell.Nature in Spell.NATURES:
		var pip: Button = _pick(Spell.NATURES[nature], tr(Spell.NATURES[nature]), &"PocketOff",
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
	if again != null and again.focus_mode != Control.FOCUS_NONE and is_visible_in_tree():
		again.grab_focus()
	elif not was.is_empty() and is_visible_in_tree():
		take_focus()
	pass

# Lists the written spells under the row that begins a new one.
func _show_written() -> void:
	Widgets.clear(written)
	written.add_child(_pick("New", tr(NEW), &"", Vector2(0.0, 44.0), begin_new))
	for page: int in range(_save_data.spells.size()):
		written.add_child(_row(page))
	count.text = tr(COUNT) % [_save_data.spells.size(), SaveData.SPELLS_MOST]
	pass

# The row of one written spell: its picture, its name over the marks of what it is made of,
# and the slot it is set in.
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
	var set_at: SlotMark = SlotMark.of(_save_data.slot_of(page), ROW_SLOT)
	set_at.name = "Slot"
	set_at.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(set_at)
	return row

# The marks of what a spell is made of, in a line: its shape, its element when it has one,
# and its steps in their order.
func _marks_of(spell: Spell) -> HBoxContainer:
	var line: HBoxContainer = HBoxContainer.new()
	line.name = "Marks"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override(&"separation", 6)
	var ink: Color = get_theme_color(&"font_color", &"Note")
	var cast_as: SpellShape = SpellShape.find(spell.shape)
	var made_of: SpellElement = SpellElement.find(spell.element)
	var signs: Array[Texture2D] = [cast_as.mark if cast_as != null else null]
	if made_of != null and not made_of.plain():
		signs.append(made_of.mark)
	for step: StringName in spell.steps:
		signs.append(_homes[step].mark if _homes.has(step) else null)
	for sign_of: Texture2D in signs:
		var shown: TextureRect = TextureRect.new()
		shown.texture = sign_of
		shown.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shown.custom_minimum_size = Vector2.ONE * ROW_MARK
		shown.modulate = ink
		line.add_child(shown)
	return line

# Shows the spell in hand on the desk: its name, its nature, its shape and element, what can
# still be applied, its steps and what may be done with the one in hand; then what it does.
func _show_desk(quiet: bool = true) -> void:
	var held: Control = get_viewport().gui_get_focus_owner()
	var was: NodePath = get_path_to(held) if quiet and held != null and is_ancestor_of(held) \
			else NodePath()
	if not called.has_focus():
		called.text = draft.title
	called.placeholder_text = made_name(draft)
	for pip: Node in natures.get_children():
		var nature: Spell.Nature = (pip as Button).get_meta(&"nature") as Spell.Nature
		(pip as Button).theme_type_variation = &"PocketOn" if nature == draft.nature \
				else &"PocketOff"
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
		steps.add_child(Widgets.text_in(OPEN_SIGN % (index + 1), &"Note"))
	var at: int = step_in_hand()
	earlier.disabled = at <= 0
	later.disabled = at < 0 or at >= draft.steps.size() - 1
	take_off.disabled = at < 0
	pass

# Shows the spell in hand as the leader would cast it: its picture and its name, what it does
# line by line, its cooldown and what one blow of it lands, the four slots as the D-pad lays
# them, and, for a written one, tearing it out.
func _show_plan() -> void:
	Widgets.clear(does)
	Widgets.clear(facts)
	Widgets.clear(slots)
	Widgets.clear(deeds)
	var plan: SpellPlan = _save_data.leader().plan_of(draft)
	picture.show_plan(plan if plan.sound else null)
	named.text = name_of(draft)
	var cast_as: SpellShape = SpellShape.find(draft.shape)
	kinds.text = KINDS % [tr(Spell.NATURES[draft.nature]),
			tr(cast_as.display_name) if cast_as != null else ""]
	if not plan.sound:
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
	var set_at: int = _save_data.slot_of(page)
	for place: int in range(9):
		if SLOT_CELLS.has(place):
			var slot: int = SLOT_CELLS[place]
			slots.add_child(_pick(SLOTS[slot], tr(SLOTS[slot]),
					&"PocketOn" if slot == set_at else &"PocketOff", SLOT_SIZE,
					set_in.bind(slot)))
		else:
			var gap: Control = Control.new()
			gap.name = "Gap%d" % place
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gap.custom_minimum_size = SLOT_SIZE
			slots.add_child(gap)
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
