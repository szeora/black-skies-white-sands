class_name BattleHud
extends CanvasLayer

# The battle's interface, after the combat interface mockup (documents/references): the turn
# order across the top with the round under it; the commands beside the acting character on the
# left — Spell above, Action and Defiance below, known by their face buttons and by 1, 2 and 3,
# with Item and End Turn under them; the party's cards along the bottom right; the preview of an
# aimed deed; the Defy prompt; and a short log in the corner.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal turn_asked()
signal deed_asked(deed: Action, option: StringName)

# -------------------------------------------------------------------------------------------------

const ROOT_PAGE: int = -1
const CHIP_TINT: Color = Palette.PLATE
const NOW_TINT: Color = Palette.ACTING
const PLAIN_TINT: Color = Color(0.94, 0.94, 0.96)
const BARRED_TINT: Color = Color(0.72, 0.46, 0.5)
const CURSOR_TINT: Color = Palette.GOLD
const CHIP_SIZE: Vector2 = Vector2(88.0, 86.0)
const CHIP_TEXT: int = 18
const ENTRY_HIGH: float = 52.0
const BANNER_FADE: float = 0.2
const BANNER_HOLD: float = 0.75
const BANNER_QUEUE: int = 4
const LOG_TEXT: int = 14
const LOG_KEPT: int = 60
const RULE: String = "------------------------------"
const HOTKEYS: Array[StringName] = [&"command_action", &"command_spell", &"command_defiance",
		&"command_item"]
const POOL_TAGS: Array[String] = ["en", "pw", "es"]

# -------------------------------------------------------------------------------------------------

@onready var queue: HBoxContainer = %Queue
@onready var tally: Label = %Round
@onready var commands: Control = %Commands
@onready var diamond: Control = %Diamond
@onready var spell_button: Button = %Spell
@onready var action_button: Button = %Action
@onready var defiance_button: Button = %Defiance
@onready var item_button: Button = %Item
@onready var done: Button = %Done
@onready var page: PanelContainer = %Page
@onready var heading: Label = %Heading
@onready var entries: VBoxContainer = %Entries
@onready var hint: Label = %Hint
@onready var tip: PanelContainer = %Tip
@onready var aim: Label = %Aim
@onready var cards: PartyCards = %Cards
@onready var banner: Label = %Banner
@onready var log_scroll: ScrollContainer = %Scroll
@onready var log_lines: VBoxContainer = %Lines
@onready var prompt: PanelContainer = %Prompt
@onready var question: Label = %Question
@onready var yes: Button = %Yes
@onready var no: Button = %No

var _battle: Battle = null
var _unit: Entity = null
var _page: int = ROOT_PAGE
var _standing: bool = false
var _pips: Array[Button] = []
var _deeds: Array[Action] = []
var _options: Array[StringName] = []
var _lines: PackedStringArray = []
var _telling: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the HUD to a battle and wires every signal it listens to.
func setup(battle: Battle) -> void:
	_battle = battle
	battle.cycle.round_opened.connect(_on_round)
	battle.cycle.queue_changed.connect(_on_queue)
	battle.cycle.turn_opened.connect(_on_turn)
	battle.controller.previewed.connect(_on_preview)
	battle.controller.picked.connect(_on_picked)
	battle.runner.ended.connect(_on_ended)
	battle.runner.felled.connect(func(_down: Entity) -> void:
			_on_queue(_battle.cycle.queue())
			cards.refresh())
	yes.pressed.connect(func() -> void: battle.answer(true))
	no.pressed.connect(func() -> void: battle.answer(false))
	cards.setup(battle)
	pass

# Closes the commands and the preview, for the end of a turn.
func stand_down() -> void:
	_standing = true
	commands.hide()
	tip.hide()
	hint.hide()
	pass

# Repaints the cards and the commands when the camera watches someone else.
func follow(_unit_watched: Entity) -> void:
	cards.refresh()
	_refresh()
	pass

# Shows or hides the Defy prompt.
func ask(offer: DefianceOffer) -> void:
	prompt.visible = offer != null
	question.text = offer.line() if offer != null else ""
	if offer != null:
		yes.grab_focus()
	pass

# Adds a line to the battle log: the newest at the foot, the rest scrolling back, each one row.
func tell(text: String) -> void:
	if text.is_empty():
		return
	var line: Label = Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.clip_text = true
	line.add_theme_font_size_override(&"font_size", LOG_TEXT)
	line.add_theme_color_override(&"font_color", PLAIN_TINT)
	log_lines.add_child(line)
	while log_lines.get_child_count() > LOG_KEPT:
		var oldest: Node = log_lines.get_child(0)
		log_lines.remove_child(oldest)
		oldest.queue_free()
	_scroll_log()
	pass

# Queues a line for the centred banner, dropping the oldest when the queue is full.
func announce(text: String) -> void:
	if text.is_empty():
		return
	if _lines.size() >= BANNER_QUEUE:
		_lines.remove_at(0)
	_lines.append(text)
	if not _telling:
		_speak()
	pass

# Opens one command group's list: its deeds with their costs, or the bag's items, and a Back.
func open_group(group: int) -> void:
	if _unit == null or _unit.team != Entity.Team.ALLY or _battle.runner.busy() \
			or not _battle.acting():
		return
	if _battle.controller.deed != null:
		deed_asked.emit(null, &"")
	_page = group
	_build_page()
	pass

# Returns to the four commands, dropping any deed held.
func open_root() -> void:
	if _battle.controller.deed != null:
		deed_asked.emit(null, &"")
	_page = ROOT_PAGE
	_build_page()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the command buttons and starts with nothing up.
func _ready() -> void:
	tip.hide()
	commands.hide()
	prompt.hide()
	action_button.pressed.connect(open_group.bind(int(Action.Kind.ACTION)))
	spell_button.pressed.connect(open_group.bind(int(Action.Kind.SPELL)))
	defiance_button.pressed.connect(open_group.bind(int(Action.Kind.DEFIANCE)))
	item_button.pressed.connect(open_group.bind(Entity.ITEM_GROUP))
	done.pressed.connect(func() -> void:
			stand_down()
			turn_asked.emit())
	for pip: Button in [action_button, spell_button, defiance_button, item_button, done]:
		pip.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	pass

# The Defy prompt's keys, then the command hotkeys and backing out of a group.
func _unhandled_input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	if prompt.visible:
		if event.is_action_pressed(&"command_defiance"):
			_battle.answer(true)
		elif event.is_action_pressed(&"cancel") and not pad:
			_battle.answer(false)
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if _battle == null or not _battle.controller.awake or not commands.visible:
		return
	var at_root: bool = _page == ROOT_PAGE and _battle.controller.deed == null
	for index: int in range(HOTKEYS.size()):
		if event.is_action_pressed(HOTKEYS[index]) and (at_root or not pad):
			open_group(index)
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"cancel") and _page != ROOT_PAGE \
			and _battle.controller.deed == null:
		open_root()
		get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows the four commands, or the open group's list, for the acting ally.
func _build_page() -> void:
	var mine: bool = _unit != null and _unit.team == Entity.Team.ALLY and not _standing
	commands.visible = mine
	if not mine:
		return
	diamond.visible = _page == ROOT_PAGE
	page.visible = _page != ROOT_PAGE
	Widgets.clear(entries)
	_pips.clear()
	_deeds.clear()
	_options.clear()
	if _page == ROOT_PAGE:
		_refresh()
		_focus_root()
		return
	heading.text = Entity.GROUPS[_page]
	if _page == Entity.ITEM_GROUP:
		_build_items()
	else:
		for deed: Action in _unit.menu(_page):
			_entry("%s     %d %s" % [deed.display_name, deed.price(_unit),
					POOL_TAGS[int(deed.kind)]], deed, &"")
	_entry("Back", null, &"")
	_refresh()
	if not _pips.is_empty():
		_pips[0].grab_focus()
	pass

# One entry per item in the bag that does anything in a fight.
func _build_items() -> void:
	var use: Action = null
	for deed: Action in _unit.menu(Entity.ITEM_GROUP):
		use = deed
	if use == null:
		return
	var seen: Array[StringName] = []
	for item: Item in Use.stocked(_unit):
		var key: StringName = StringName(item.article.resource_path)
		if seen.has(key):
			continue
		seen.append(key)
		_entry("%s     %d en" % [item.title(), use.price(_unit)], use, key)
	pass

# One row of a group's list: a deed, or Back when there is none.
func _entry(text: String, deed: Action, option: StringName) -> void:
	var pip: Button = Button.new()
	pip.name = "Entry%d" % (_pips.size() + 1)
	pip.focus_mode = Control.FOCUS_ALL
	pip.toggle_mode = deed != null
	pip.custom_minimum_size = Vector2(0.0, ENTRY_HIGH)
	pip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pip.text = text
	pip.tooltip_text = deed.blurb if deed != null else ""
	pip.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	if deed == null:
		pip.pressed.connect(open_root)
	else:
		pip.pressed.connect(func() -> void: deed_asked.emit(deed, option))
	pip.focus_entered.connect(_refresh)
	pip.mouse_entered.connect(_refresh)
	entries.add_child(pip)
	_pips.append(pip)
	_deeds.append(deed)
	_options.append(option)
	pass

# Puts focus on the first command that can be used.
func _focus_root() -> void:
	for pip: Button in [action_button, spell_button, defiance_button, item_button, done]:
		if not pip.disabled:
			pip.grab_focus()
			return
	pass

# Repaints what can be used and why not, without rebuilding anything.
func _refresh() -> void:
	if _unit == null or not commands.visible:
		return
	var held: bool = not _battle.acting()
	var busy: bool = _battle.runner.busy() or _battle.committing() or held
	var groups: Array[Button] = [action_button, spell_button, defiance_button, item_button]
	for index: int in range(groups.size()):
		groups[index].disabled = busy or not _group_ready(index)
		groups[index].tooltip_text = _group_why(index)
	done.disabled = held or _battle.committing()
	var reason: String = ""
	for index: int in range(_pips.size()):
		var deed: Action = _deeds[index]
		var pip: Button = _pips[index]
		if deed == null:
			pip.disabled = busy
			continue
		var why: String = _why(deed, _options[index])
		pip.disabled = busy or not why.is_empty()
		pip.tooltip_text = why if not why.is_empty() else deed.blurb
		pip.set_pressed_no_signal(deed == _battle.controller.deed
				and _options[index] == _battle.controller.option)
		var shade: Color = BARRED_TINT if not why.is_empty() else PLAIN_TINT
		if pip.has_focus():
			shade = CURSOR_TINT
			reason = why
		pip.add_theme_color_override(&"font_color", shade)
		pip.add_theme_color_override(&"font_disabled_color", shade)
	if held:
		reason = "Watching %s    Z or C to return to %s" % [_battle.watched.title(),
				_unit.title()]
	hint.text = reason
	hint.visible = not reason.is_empty()
	pass

# Why a deed cannot be used now: the pool it is short of, a Defiance after acting, or nothing to
# aim it at.
func _why(deed: Action, option: StringName = &"") -> String:
	if _unit == null or deed == null:
		return ""
	if not deed.affordable(_unit):
		var pool: String = Vitals.POOLS[deed.pool()]
		return "Not enough %s — %d of %d%s" % [pool, _unit.pool_left(deed.pool()),
				deed.price(_unit), "" if deed.kind == Action.Kind.ACTION
				else ".  %s comes back on Rest" % pool]
	if deed.kind == Action.Kind.DEFIANCE and _unit.notes.has(&"acted"):
		return "A Defiance must be held before anything else this turn"
	var orders: Array[Order] = (deed as Use).targets_for(_unit, _battle, option) \
			if deed is Use else deed.targets(_unit, _battle)
	if orders.is_empty():
		return "Nothing to aim it at"
	return ""

# Whether any deed in a group can be used right now.
func _group_ready(group: int) -> bool:
	if group == Entity.ITEM_GROUP:
		for deed: Action in _unit.menu(group):
			if _why(deed).is_empty() and not Use.stocked(_unit).is_empty():
				return true
		return false
	for deed: Action in _unit.menu(group):
		if _why(deed).is_empty():
			return true
	return false

# Why a whole group is greyed out, when every deed in it shares one reason.
func _group_why(group: int) -> String:
	var reasons: PackedStringArray = []
	for deed: Action in _unit.menu(group):
		var reason: String = _why(deed)
		if not reason.is_empty() and not reasons.has(reason):
			reasons.append(reason)
	if group == Entity.ITEM_GROUP and Use.stocked(_unit).is_empty():
		return "The bag holds nothing to use in a fight"
	if reasons.is_empty():
		return ""
	return reasons[0] if reasons.size() == 1 else "Nothing here can be used yet"

# Scrolls the log to its newest line, a frame later so the container has laid it out first.
func _scroll_log() -> void:
	await get_tree().process_frame
	if is_instance_valid(log_scroll):
		log_scroll.scroll_vertical = int(log_scroll.get_v_scroll_bar().max_value)
	pass

# Plays the next banner line: fade in, hold, fade out, then the one after it.
func _speak() -> void:
	if _lines.is_empty():
		_telling = false
		return
	_telling = true
	banner.text = _lines[0]
	_lines.remove_at(0)
	banner.modulate.a = 0.0
	var beat: Tween = create_tween()
	beat.tween_property(banner, "modulate:a", 1.0, BANNER_FADE)
	beat.tween_interval(BANNER_HOLD)
	beat.tween_property(banner, "modulate:a", 0.0, BANNER_FADE)
	beat.tween_callback(_speak)
	pass

# One box of the turn order: the unit's name, orange for whoever is acting.
func _chip(unit: Entity, acting: bool) -> PanelContainer:
	var chip: PanelContainer = PanelContainer.new()
	chip.custom_minimum_size = CHIP_SIZE
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = NOW_TINT if acting else CHIP_TINT
	skin.set_content_margin_all(6.0)
	chip.add_theme_stylebox_override(&"panel", skin)
	var called: Label = Label.new()
	called.text = unit.title()
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	called.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	called.add_theme_font_size_override(&"font_size", CHIP_TEXT)
	called.add_theme_color_override(&"font_color", Color.WHITE)
	chip.add_child(called)
	return chip

# -------------------------------------------------------------------------------------------------

# Shows the round number between two rules.
func _on_round(number: int) -> void:
	tally.text = "%s Round %d %s" % [RULE, number, RULE]
	pass

# Rebuilds the turn order: whoever is acting, then everyone still to act this round.
func _on_queue(upcoming: Array[Entity]) -> void:
	Widgets.clear(queue)
	var acting: Entity = _battle.cycle.current
	if acting != null and acting.alive():
		queue.add_child(_chip(acting, true))
	for unit: Entity in upcoming:
		queue.add_child(_chip(unit, false))
	pass

# A turn opening: the banner, the cards, and the commands back at the top.
func _on_turn(unit: Entity) -> void:
	_unit = unit
	_page = ROOT_PAGE
	_standing = false
	cards.refresh()
	tell("%s's turn" % unit.title())
	announce("%s's Turn" % unit.title())
	_build_page()
	pass

# A deed picked or dropped: the list shows which, and focus returns to it when dropped.
func _on_picked(deed: Action) -> void:
	_refresh()
	if deed == null:
		tip.hide()
		if _page == ROOT_PAGE:
			_focus_root()
		elif not _pips.is_empty():
			_pips[0].grab_focus()
	pass

# Repaints the commands, the cards and the turn order once a deed has played out.
func _on_ended(_outcome: Outcome) -> void:
	cards.refresh()
	_on_queue(_battle.cycle.queue())
	_refresh()
	pass

# Fills the preview from an aimed deed, or hides it.
func _on_preview(outcome: Outcome) -> void:
	cards.refresh()
	if outcome == null or not outcome.valid or _battle.controller.deed == null:
		aim.text = ""
		tip.hide()
		return
	var deed: Action = outcome.order.action
	var lines: PackedStringArray = [deed.display_name]
	if not deed.blurb.is_empty():
		lines.append(deed.blurb)
	lines.append_array(outcome.lines())
	lines.append("%d %s" % [outcome.cost, Vitals.POOLS[deed.pool()].to_lower()])
	lines.append("Left and right to aim, E to confirm, Q to go back")
	aim.text = "\n".join(lines)
	tip.show()
	pass
