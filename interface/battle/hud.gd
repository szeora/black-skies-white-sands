class_name BattleHud
extends CanvasLayer

# The battle's interface, placed where the combat interface mockup (documents/references) puts
# each piece: the turn order across the top with the round under it; the commands beside the
# acting character on the left — Spell above, Action and Defiance below, Item and End Turn under
# them, each with its key until the button icons arrive — each opening a page of cards, one deed
# a card (DeedCard) the way Expedition 33 shows its skills, with the keywords of the card in focus
# explained in boxes beside the page (Glossary); the party's cards along the bottom right; the
# preview of an aimed deed; the Defy prompt; and a short log in the corner.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal turn_asked()
signal deed_asked(deed: Action, option: StringName)

# -------------------------------------------------------------------------------------------------

const ROOT_PAGE: int = -1
const CHIP_TINT: Color = Palette.PANEL
const ALLY_EDGE: Color = Palette.PARTY
const FOE_EDGE: Color = Palette.FOE
const NOW_EDGE: Color = Palette.GOLD
const FACE_SIZE: float = 56.0
const NOW_SIZE: float = 72.0
const EDGE_WIDTH: int = 2
const NOW_WIDTH: int = 4
const CHIP_GAP: int = 3
const CHIP_BAR: float = 6.0
const CHIP_MARK: float = 10.0
const BAR_BACK: Color = Color(0.2, 0.16, 0.26)
const BAR_FILL: Color = Color(0.86, 0.28, 0.30)
const PLAIN_TINT: Color = Color(0.9, 0.9, 0.94)
const ENTRY_HIGH: float = 52.0
const BANNER_FADE: float = 0.2
const BANNER_HOLD: float = 0.75
const BANNER_QUEUE: int = 4
const LOG_TEXT: int = 13
const LOG_KEPT: int = 60
const HOTKEYS: Array[StringName] = [&"command_action", &"command_spell", &"command_defiance",
		&"command_item"]
const POOL_TINTS: Array[Color] = [Color(0.96, 0.84, 0.46), Color(0.5, 0.72, 1.0),
		Color(0.8, 0.6, 1.0)]
const BOX_WIDE: float = 300.0
const BOX_TEXT: int = 13
const BOX_TITLE: int = 15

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
@onready var entries: GridContainer = %Entries
@onready var glossary: VBoxContainer = %Glossary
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
	glossary.hide()
	pass

# Slides the watched ally's card to the lead and repaints the commands.
func follow(unit: Entity) -> void:
	cards.follow(unit)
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
	glossary.hide()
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
			_card(deed, &"", deed.display_name, deed.aim_text(), deed.summary(), deed.blurb)
	_back()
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
		var effect: Ability = Use.effect_of(item)
		_card(use, key, item.title(), effect.aim_text() if effect != null else use.aim_text(),
				effect.summary() if effect != null else use.blurb, item.article.blurb)
	pass

# One card on a group's page: a deed (with the option it is used with, such as the item), what
# it is called, whom it aims at, what it does and its flavour. Focused, it explains its keywords.
func _card(deed: Action, option: StringName, title: String, aim_text: String, does: String,
		flavour: String) -> void:
	var card: DeedCard = DeedCard.new()
	card.name = "Entry%d" % (_pips.size() + 1)
	card.fill(title, "%d %s" % [deed.price(_unit), Vitals.POOLS[deed.pool()]],
			POOL_TINTS[int(deed.kind)], aim_text, does, flavour)
	card.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	card.pressed.connect(func() -> void: deed_asked.emit(deed, option))
	card.focus_entered.connect(_explain.bind(card, deed))
	card.mouse_entered.connect(_explain.bind(card, deed))
	card.focus_entered.connect(_refresh)
	card.mouse_entered.connect(_refresh)
	entries.add_child(card)
	_pips.append(card)
	_deeds.append(deed)
	_options.append(option)
	pass

# The page's Back, after its cards.
func _back() -> void:
	var pip: Button = Button.new()
	pip.name = "Entry%d" % (_pips.size() + 1)
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = Vector2(0.0, ENTRY_HIGH)
	pip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pip.text = "Back"
	pip.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	pip.pressed.connect(open_root)
	pip.focus_entered.connect(func() -> void: glossary.hide())
	pip.focus_entered.connect(_refresh)
	entries.add_child(pip)
	_pips.append(pip)
	_deeds.append(null)
	_options.append(&"")
	pass

# Explains a card's keywords in boxes beside the page: every element, Condition, pool and rule its
# words name (Glossary), then the pool it is paid from, and what a Defiance is for one.
func _explain(card: DeedCard, deed: Action) -> void:
	Widgets.clear(glossary)
	var words: PackedStringArray = Glossary.found_in(card.summary)
	var extra: Array[String] = [Vitals.POOLS[deed.pool()]]
	if deed.kind == Action.Kind.DEFIANCE:
		extra.push_front("Defiance")
	for word: String in extra:
		if not words.has(word):
			words.append(word)
	var known: Dictionary[String, Dictionary] = Glossary.entries()
	for word: String in words:
		if known.has(word):
			glossary.add_child(_keyword_box(word, known[word]))
	glossary.visible = glossary.get_child_count() > 0
	pass

# One keyword's box: its name in its colour, what kind of thing it is, and what it does.
func _keyword_box(word: String, meaning: Dictionary) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.custom_minimum_size = Vector2(BOX_WIDE, 0.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var skin: StyleBoxFlat = _chip_skin(Palette.PANEL)
	skin.set_content_margin_all(10.0)
	skin.border_color = meaning["tint"]
	skin.border_width_left = 3
	box.add_theme_stylebox_override(&"panel", skin)
	var column: VBoxContainer = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(column)
	var title: Label = Label.new()
	title.text = "%s  ·  %s" % [word, meaning["kind"]]
	title.add_theme_font_size_override(&"font_size", BOX_TITLE)
	title.add_theme_color_override(&"font_color", meaning["tint"])
	column.add_child(title)
	var text: Label = Label.new()
	text.text = meaning["text"]
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(BOX_WIDE - 20.0, 0.0)
	text.add_theme_font_size_override(&"font_size", BOX_TEXT)
	text.add_theme_color_override(&"font_color", PLAIN_TINT)
	column.add_child(text)
	return box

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
		var card: DeedCard = pip as DeedCard
		var why: String = _why(deed, _options[index])
		card.bar(why)
		card.disabled = busy or not why.is_empty()
		card.set_pressed_no_signal(deed == _battle.controller.deed
				and _options[index] == _battle.controller.option)
		if card.has_focus():
			reason = why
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

# One entry of the turn order: a boxed square portrait with that unit's Life under it, gold and
# larger for whoever is acting, and what it carries in small marks below the box.
func _chip(unit: Entity, acting: bool) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override(&"separation", CHIP_GAP)
	column.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip: PanelContainer = PanelContainer.new()
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = CHIP_TINT
	skin.set_border_width_all(NOW_WIDTH if acting else EDGE_WIDTH)
	skin.border_color = NOW_EDGE if acting else (ALLY_EDGE if unit.team == Entity.Team.ALLY
			else FOE_EDGE)
	skin.set_content_margin_all(4.0)
	skin.set_corner_radius_all(4)
	chip.add_theme_stylebox_override(&"panel", skin)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.tooltip_text = unit.title()
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", CHIP_GAP)
	chip.add_child(stack)
	var wide: float = NOW_SIZE if acting else FACE_SIZE
	stack.add_child(_chip_face(unit, wide))
	stack.add_child(_chip_life(unit, wide))
	column.add_child(chip)
	column.add_child(_chip_marks(unit, wide))
	return column

# The square portrait at the head of a chip, cropped to fill rather than letterboxed into the box.
func _chip_face(unit: Entity, wide: float) -> TextureRect:
	var face: TextureRect = TextureRect.new()
	face.name = "Face"
	face.texture = unit.portrait_image()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.custom_minimum_size = Vector2.ONE * wide
	face.clip_contents = true
	return face

# The Life bar under a chip's portrait.
func _chip_life(unit: Entity, wide: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "Health"
	bar.custom_minimum_size = Vector2(wide, CHIP_BAR)
	bar.max_value = maxi(unit.vitals().life, 1)
	bar.value = unit.life
	bar.show_percentage = false
	bar.add_theme_stylebox_override(&"background", _chip_skin(BAR_BACK))
	bar.add_theme_stylebox_override(&"fill", _chip_skin(BAR_FILL))
	return bar

# The marks under a chip, one small tinted square per element, Condition and held Defiance. No
# minimum height, so a unit carrying nothing adds no row at all.
func _chip_marks(unit: Entity, wide: float) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Marks"
	row.custom_minimum_size = Vector2(wide, 0.0)
	row.add_theme_constant_override(&"separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: StringName in unit.stacks:
		var kind: Element = Element.of(key)
		row.add_child(_chip_mark(kind.tint, "%s %d: %s" % [kind.display_name, unit.stacks[key],
				kind.blurb]))
	for one: Condition in unit.worn():
		row.add_child(_chip_mark(one.tint, "%s: %s" % [one.display_name, one.blurb]))
	if unit.held != null:
		row.add_child(_chip_mark(Palette.GOLD, "Defiant: holds %s ready"
				% unit.held.display_name))
	return row

# One small tinted square under a chip, with its meaning on hover.
func _chip_mark(tint: Color, meaning: String) -> PanelContainer:
	var mark: PanelContainer = PanelContainer.new()
	mark.custom_minimum_size = Vector2.ONE * CHIP_MARK
	mark.tooltip_text = meaning
	mark.add_theme_stylebox_override(&"panel", _chip_skin(tint))
	return mark

# A small rounded fill in one colour, for a chip's Life bar and its marks.
func _chip_skin(tint: Color) -> StyleBoxFlat:
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = tint
	skin.set_corner_radius_all(2)
	return skin

# -------------------------------------------------------------------------------------------------

# Shows the round number.
func _on_round(number: int) -> void:
	tally.text = "Round %d" % number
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

# A turn opening: the banner, the cards, and the commands back at the top, sliding in for an
# ally.
func _on_turn(unit: Entity) -> void:
	_unit = unit
	_page = ROOT_PAGE
	_standing = false
	cards.refresh()
	tell("%s's turn" % unit.title())
	announce("%s's Turn" % unit.title())
	_build_page()
	if unit.team == Entity.Team.ALLY:
		_slide_in()
	pass

# Fades the commands in and lets them settle from a slight squash, as a turn opens.
func _slide_in() -> void:
	commands.modulate.a = 0.0
	commands.scale = Vector2(1.0, 0.96)
	commands.pivot_offset = Vector2(0.0, commands.size.y)
	var slide: Tween = create_tween()
	slide.set_parallel(true)
	slide.tween_property(commands, "modulate:a", 1.0, BANNER_FADE)
	slide.tween_property(commands, "scale", Vector2.ONE, BANNER_FADE) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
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
