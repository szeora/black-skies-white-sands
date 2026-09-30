class_name BattleHud
extends CanvasLayer

# The battle's interface: the turn order across the top with the round under it, each unit's
# stacks under its chip one icon a stack, left to right in the order they burst; the commands as
# a list on a screen standing in the scene to the right of the acting ally (CommandScreen), as
# Expedition 33 stands its menus — Attack, Actions, Item and End Turn, each with its key until
# the button icons arrive; a command's page on the same screen as a column of wide cards, one
# deed a card (DeedCard), three in view at a time and scrolling with the focus, with the keywords
# of the card in focus and its empowered form explained in boxes beside them (Glossary), and an
# Empower toggle that turns every card into its empowered form, paid in Essence too; once a deed
# is taken up the whole screen steps aside and only the aim is left, with nothing of what the
# deed would do shown; the party's cards along the bottom right; and a short log in the corner.
# It tells the camera how much of the screen is in use, so the shot keeps that much clear of the
# enemies.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal turn_asked()
signal deed_asked(deed: Action, option: StringName, empowered: bool)
signal page_opened(group: int)

# -------------------------------------------------------------------------------------------------

const ROOT_PAGE: int = -1
const ATTACK_PAGE: int = -2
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
const ENTRY_HIGH: float = 44.0
const BANNER_FADE: float = 0.2
const BANNER_HOLD: float = 0.75
const BANNER_QUEUE: int = 4
const LOG_TEXT: int = 13
const LOG_KEPT: int = 60
const HOTKEYS: Array[StringName] = [&"command_action", &"command_item"]
const POWER_TINT: Color = Color(0.5, 0.72, 1.0)
const ESSENCE_TINT: Color = Color(0.8, 0.6, 1.0)
const BOX_WIDE: float = 300.0
const BOX_TEXT: int = 13
const BOX_TITLE: int = 15
const BOARD_MARGIN: float = 16.0
const DECK_ROWS: int = 3
const GLOSSARY_LEAST: float = 360.0
const FLAVOUR_TINT: Color = Color(0.72, 0.7, 0.8)

# -------------------------------------------------------------------------------------------------

@onready var queue: HBoxContainer = %Queue
@onready var tally: Label = %Round
@onready var commands: VBoxContainer = %Commands
@onready var screen: CommandScreen = %Screen
@onready var board: SubViewport = %Board
@onready var column: VBoxContainer = %Column
@onready var attack_button: Button = %Attack
@onready var action_button: Button = %Action
@onready var item_button: Button = %Item
@onready var done: Button = %Done
@onready var heading: Label = %Heading
@onready var entries: VBoxContainer = %Entries
@onready var deck: ScrollContainer = %Deck
@onready var glossary: VBoxContainer = %Glossary
@onready var hint: Label = %Hint
@onready var empower: Button = %Empower
@onready var cards: PartyCards = %Cards
@onready var banner: Label = %Banner
@onready var log_scroll: ScrollContainer = %Scroll
@onready var log_lines: VBoxContainer = %Lines

var _battle: Battle = null
var _unit: Entity = null
var _page: int = ROOT_PAGE
var _standing: bool = false
var _pips: Array[Button] = []
var _deeds: Array[Action] = []
var _options: Array[StringName] = []
var _lines: PackedStringArray = []
var _telling: bool = false
var _playing: bool = false
var _aiming: bool = false
var _empowering: bool = false
var _last_deed: Action = null
var _last_option: StringName = &""

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the HUD to a battle and wires every signal it listens to.
func setup(battle: Battle) -> void:
	_battle = battle
	battle.cycle.round_opened.connect(_on_round)
	battle.cycle.queue_changed.connect(_on_queue)
	battle.cycle.turn_opened.connect(_on_turn)
	battle.controller.previewed.connect(func(_outcome: Outcome) -> void: cards.refresh())
	battle.controller.picked.connect(_on_picked)
	battle.runner.ended.connect(_on_ended)
	battle.controller.committed.connect(_on_committed)
	battle.controller.empowered.connect(func(_on: bool) -> void: _refresh())
	battle.runner.felled.connect(func(_down: Entity) -> void:
			_on_queue(_battle.cycle.queue())
			cards.refresh())
	cards.setup(battle)
	screen.camera = battle.camera
	pass

# Closes the commands, for the end of a turn.
func stand_down() -> void:
	_standing = true
	_aiming = false
	commands.hide()
	column.hide()
	hint.hide()
	glossary.hide()
	pass

# Whether the commands or a command's page are up for the player.
func commanding() -> bool:
	return commands.visible or column.visible

# Slides the watched ally's card to the lead and repaints the commands.
func follow(unit: Entity) -> void:
	cards.follow(unit)
	_refresh()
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
		deed_asked.emit(null, &"", false)
	_page = group
	_build_page()
	pass

# Opens the acting ally's basic Attack from the commands: a page of its own card, where it can be
# empowered before it is taken up.
func open_attack() -> void:
	if _unit == null or _unit.attack() == null:
		return
	open_group(ATTACK_PAGE)
	pass

# Returns to the list of commands, dropping any deed held.
func open_root() -> void:
	if _battle.controller.deed != null:
		deed_asked.emit(null, &"", false)
	_page = ROOT_PAGE
	_build_page()
	pass

# Turns the page's cards into their empowered forms, paid in Essence too, or back; the cards and
# their keywords are rewritten to match, the focus kept on the card it was on.
func toggle_empower() -> void:
	if _page == ROOT_PAGE or _page == Entity.ITEM_GROUP or _battle.controller.deed != null:
		return
	var on: int = maxi(_pips.find(board.gui_get_focus_owner() as Button), 0)
	_empowering = not _empowering
	_build_page()
	if on < _pips.size() and _pips[on].visible and not _pips[on].disabled:
		_pips[on].grab_focus()
	pass

# Whether the page's cards are shown, and taken up, in their empowered forms.
func empowering() -> bool:
	return _empowering

# Whether a deed has been taken up and the player is choosing whom it lands on.
func aiming() -> bool:
	return _aiming

# Which page is open: a command group, ATTACK_PAGE for the Attack's own card, or ROOT_PAGE for
# the list of commands.
func page_shown() -> int:
	return _page

# How much of the command screen is in use, in its own pixels from its top left: the commands,
# or the column, and beside a page being browsed the room its keyword boxes may take.
func board_used() -> Vector2:
	if commands.visible:
		return commands.size
	if not column.visible:
		return Vector2.ZERO
	var used: Vector2 = column.size
	if _battle != null and _battle.controller.deed == null:
		used.x = glossary.position.x + glossary.size.x
		used.y = maxf(used.y, GLOSSARY_LEAST)
	return used

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the command buttons and starts with nothing up.
func _ready() -> void:
	commands.hide()
	column.hide()
	attack_button.pressed.connect(open_attack)
	action_button.pressed.connect(open_group.bind(Entity.ACTION_GROUP))
	item_button.pressed.connect(open_group.bind(Entity.ITEM_GROUP))
	done.pressed.connect(func() -> void:
			stand_down()
			turn_asked.emit())
	for pip: Button in [attack_button, action_button, item_button, done, empower]:
		pip.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	empower.pressed.connect(toggle_empower)
	pass

# The command hotkeys, the empower key on a page, and backing out of a group.
func _unhandled_input(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	if _battle == null or not _battle.controller.awake or not commanding() \
			or PauseMenu.active:
		return
	var at_root: bool = _page == ROOT_PAGE and _battle.controller.deed == null
	if event.is_action_pressed(&"command_empower") and empower.is_visible_in_tree() \
			and not empower.disabled:
		toggle_empower()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"command_attack") and (at_root or not pad):
		open_attack()
		get_viewport().set_input_as_handled()
		return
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

# Brings the commands back once a deed the player gave has played out and the turn is theirs
# again, shows the command screen only while the camera is on the acting ally, and tells the
# camera how much of it is in use.
func _process(_delta: float) -> void:
	if _battle == null:
		return
	if _playing and _battle.controller.current_state is ControlChosen:
		_playing = false
		_page = ROOT_PAGE
		_build_page()
		_slide_in()
	screen.visible = commanding() and _battle.acting()
	_battle.camera.make_room(board_used())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows the list of commands, or the open group's column of cards, for the acting ally on the
# command screen beside them, and says which is open so the camera can frame it.
func _build_page() -> void:
	var mine: bool = _unit != null and _unit.team == Entity.Team.ALLY and not _standing \
			and not _playing
	commands.visible = mine and _page == ROOT_PAGE and not _aiming
	column.visible = mine and _page != ROOT_PAGE and not _aiming
	if not mine:
		return
	if screen.subject != _unit:
		screen.stand_by(_unit)
	page_opened.emit(_page)
	glossary.hide()
	Widgets.clear(entries)
	_pips.clear()
	_deeds.clear()
	_options.clear()
	if _page == ROOT_PAGE:
		_refresh()
		_focus_root()
		return
	var listed: Array[Action] = []
	if _page == ATTACK_PAGE:
		listed.append(_unit.attack())
	else:
		listed = _unit.menu(_page)
	heading.text = tr("Attack") if _page == ATTACK_PAGE else Entity.GROUPS[_page]
	_dress_empower(listed)
	if _page == Entity.ITEM_GROUP:
		_build_items()
	else:
		for deed: Action in listed:
			_deed_card(deed)
	_back()
	_fit_deck()
	_refresh()
	if not _pips.is_empty():
		_pips[0].grab_focus()
	pass

# Sizes the deck to show at most `DECK_ROWS` of the entries in view, the rest scrolled to as the
# focus reaches them.
func _fit_deck() -> void:
	var tall: float = 0.0
	var shown: int = 0
	var gap: float = float(entries.get_theme_constant(&"separation"))
	for entry: Node in entries.get_children():
		var part: Control = entry as Control
		if part == null or not part.visible:
			continue
		if shown == DECK_ROWS:
			break
		tall += part.get_combined_minimum_size().y + (gap if shown > 0 else 0.0)
		shown += 1
	deck.custom_minimum_size.y = tall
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

# Shows the Empower toggle on the Attack's and the Actions' pages, lit while it is on, and barred
# when nothing on the page has an empowered form.
func _dress_empower(listed: Array[Action]) -> void:
	var any: bool = false
	for deed: Action in listed:
		any = any or (deed != null and deed.empowerable())
	empower.visible = _page != Entity.ITEM_GROUP
	empower.disabled = not any
	if not any:
		_empowering = false
	empower.set_pressed_no_signal(_empowering)
	empower.text = tr("Empowered  3") if _empowering else tr("Empower  3")
	empower.add_theme_color_override(&"font_color", ESSENCE_TINT if _empowering
			else PLAIN_TINT)
	empower.tooltip_text = tr("%d Essence left") % _unit.essence
	pass

# One card for a deed on the Attack's or the Actions' page, in its empowered form, priced in
# Essence as well, while Empower is on and it has one.
func _deed_card(deed: Action) -> void:
	if _empowering and deed.empowerable():
		var form: Action = deed.empowered
		_card(deed, &"", tr("%s, empowered") % tr(deed.display_name), form.aim_text(),
				form.summary(), deed.blurb, tr("%d Power  ·  %d Essence")
				% [form.price(_unit), deed.empower_cost], ESSENCE_TINT)
		return
	_card(deed, &"", deed.display_name, deed.aim_text(), deed.summary(), deed.blurb)
	pass

# One card on a group's page: a deed (with the option it is used with, such as the item), what
# it is called, whom it aims at, what it does, its flavour, and its price (Power, unless said).
# Focused, it explains its keywords; pressed, it takes the deed up, empowered while Empower is on.
func _card(deed: Action, option: StringName, title: String, aim_text: String, does: String,
		flavour: String, price: String = "", price_tint: Color = POWER_TINT) -> void:
	var card: DeedCard = DeedCard.new()
	card.name = "Entry%d" % (_pips.size() + 1)
	card.fill(title, price if not price.is_empty() else tr("%d Power") % deed.price(_unit),
			price_tint, aim_text, does, flavour)
	var strong: bool = _empowering and deed.empowerable() and option.is_empty()
	card.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	card.pressed.connect(func() -> void: deed_asked.emit(deed, option, strong))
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
	pip.custom_minimum_size = Vector2(DeedCard.WIDE, ENTRY_HIGH)
	pip.text = tr("Back")
	pip.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	pip.pressed.connect(open_root)
	pip.focus_entered.connect(func() -> void: glossary.hide())
	pip.focus_entered.connect(_refresh)
	entries.add_child(pip)
	_pips.append(pip)
	_deeds.append(null)
	_options.append(&"")
	pass

# Explains a card's keywords in boxes beside the page: its flavour first, then its empowered form
# and what it costs, then every element, Condition, pool and rule its words name (Glossary), and
# the Power it is paid with, dropping the last of them that would run past the column's foot. The
# boxes start level with the card, as far as the column allows.
func _explain(card: DeedCard, deed: Action) -> void:
	Widgets.clear(glossary)
	if not card.flavour.is_empty():
		glossary.add_child(_keyword_box(card.title, {"kind": "Deed", "tint": FLAVOUR_TINT,
				"text": card.flavour}))
	var words: PackedStringArray = Glossary.found_in(card.summary)
	if deed.empowerable():
		glossary.add_child(_keyword_box(tr("Empowered"), {"kind": tr("%d Essence")
				% deed.empower_cost, "tint": ESSENCE_TINT, "text": deed.empowered.summary()}))
		for word: String in Glossary.found_in(deed.empowered.summary()):
			if not words.has(word):
				words.append(word)
	var extra: Array[String] = ["Power"]
	if deed.empowerable():
		extra.append("Essence")
	for word: String in extra:
		if not words.has(word):
			words.append(word)
	var known: Dictionary[String, Dictionary] = Glossary.entries()
	for word: String in words:
		if known.has(word):
			glossary.add_child(_keyword_box(word, known[word]))
	var room: float = maxf(column.get_combined_minimum_size().y, GLOSSARY_LEAST)
	while glossary.get_child_count() > 1 and glossary.get_combined_minimum_size().y > room:
		var last: Node = glossary.get_child(glossary.get_child_count() - 1)
		glossary.remove_child(last)
		last.queue_free()
	glossary.visible = glossary.get_child_count() > 0 and column.visible
	glossary.size.y = 0.0
	var floor_y: float = column.position.y + room
	glossary.position.y = clampf(card.global_position.y, column.position.y,
			maxf(floor_y - glossary.get_combined_minimum_size().y, column.position.y))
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
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lines)
	var title: Label = Label.new()
	title.text = "%s  ·  %s" % [tr(word), tr(meaning["kind"])]
	title.add_theme_font_size_override(&"font_size", BOX_TITLE)
	title.add_theme_color_override(&"font_color", meaning["tint"])
	lines.add_child(title)
	var text: Label = Label.new()
	text.text = meaning["text"]
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(BOX_WIDE - 20.0, 0.0)
	text.size.x = BOX_WIDE - 20.0
	text.add_theme_font_size_override(&"font_size", BOX_TEXT)
	text.add_theme_color_override(&"font_color", PLAIN_TINT)
	lines.add_child(text)
	return box

# Puts focus on the first command that can be used.
func _focus_root() -> void:
	for pip: Button in [attack_button, action_button, item_button, done]:
		if not pip.disabled:
			pip.grab_focus()
			return
	pass

# Repaints what can be used and why not, without rebuilding anything.
func _refresh() -> void:
	if _unit == null or not commanding():
		return
	var held: bool = not _battle.acting()
	var busy: bool = _battle.runner.busy() or held
	var groups: Array[Button] = [action_button, item_button]
	for index: int in range(groups.size()):
		groups[index].disabled = busy or not _group_ready(index)
		groups[index].tooltip_text = _group_why(index)
	var striking: Action = _unit.attack()
	attack_button.disabled = busy or striking == null or not _why(striking).is_empty()
	attack_button.tooltip_text = _why(striking) if striking != null else ""
	done.disabled = held
	var reason: String = ""
	for index: int in range(_pips.size()):
		var deed: Action = _deeds[index]
		var pip: Button = _pips[index]
		if deed == null:
			pip.disabled = busy
			continue
		var card: DeedCard = pip as DeedCard
		var why: String = _why(deed, _options[index], _empowering and deed.empowerable()
				and _options[index].is_empty())
		card.bar(why)
		card.disabled = busy or not why.is_empty()
		card.set_pressed_no_signal(deed == _battle.controller.deed
				and _options[index] == _battle.controller.option)
		if card.has_focus():
			reason = why
	if held:
		reason = tr("Watching %s    Z or C to return to %s") % [_battle.watched.title(),
				_unit.title()]
	hint.text = reason
	hint.visible = not reason.is_empty()
	pass

# Why a deed cannot be used now, in its empowered form when asked: the Power or the Essence it is
# short of, or nothing to aim it at.
func _why(deed: Action, option: StringName = &"", strong: bool = false) -> String:
	if _unit == null or deed == null:
		return ""
	var paid: Action = deed.empowered if strong else deed
	if not paid.affordable(_unit):
		return tr("Not enough Power — %d of %d") % [_unit.power, paid.price(_unit)]
	if strong and _unit.essence < deed.empower_cost:
		return tr("Not enough Essence — %d of %d") % [_unit.essence, deed.empower_cost]
	var orders: Array[Order] = (deed as Use).targets_for(_unit, _battle, option) \
			if deed is Use else deed.orders(_unit, _battle, strong)
	if orders.is_empty():
		return tr("Nothing to aim it at")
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
		return tr("The bag holds nothing to use in a fight")
	if reasons.is_empty():
		return ""
	return reasons[0] if reasons.size() == 1 else tr("Nothing here can be used yet")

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
	var entry: VBoxContainer = VBoxContainer.new()
	entry.add_theme_constant_override(&"separation", CHIP_GAP)
	entry.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	entry.add_child(chip)
	entry.add_child(_chip_marks(unit, wide))
	return entry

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

# The marks under a chip: one small tinted square for every stack of every element, grouped by
# element in the order they burst (GAME.md, Elements), then one for every Condition. No minimum
# height, so a unit carrying nothing adds no row at all.
func _chip_marks(unit: Entity, wide: float) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Marks"
	row.custom_minimum_size = Vector2(wide, 0.0)
	row.add_theme_constant_override(&"separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: StringName in unit.stacks:
		var kind: Element = Element.of(key)
		for index: int in range(unit.stacks[key]):
			row.add_child(_chip_mark(kind.tint, "%s %d: %s" % [tr(kind.display_name),
					unit.stacks[key], tr(kind.blurb)]))
	for one: Condition in unit.worn():
		var level: int = unit.level_of(one)
		var named: String = tr(one.display_name) if level <= 0 \
				else "%s %d" % [tr(one.display_name), level]
		row.add_child(_chip_mark(one.tint, "%s: %s" % [named, tr(one.blurb)]))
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
	tally.text = tr("Round %d") % number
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
	_playing = false
	_aiming = false
	_empowering = false
	cards.refresh()
	tell(tr("%s's turn") % unit.title())
	announce(tr("%s's Turn") % unit.title())
	_build_page()
	if unit.team == Entity.Team.ALLY:
		_slide_in()
	pass

# Opens the list of commands out from the acting character's side, as a turn opens or comes
# back to the player.
func _slide_in() -> void:
	commands.modulate.a = 0.0
	commands.pivot_offset = Vector2(0.0, commands.size.y * 0.5)
	commands.scale = Vector2.ONE * 0.8
	var slide: Tween = create_tween()
	slide.set_parallel(true)
	slide.tween_property(commands, "modulate:a", 1.0, BANNER_FADE)
	slide.tween_property(commands, "scale", Vector2.ONE, BANNER_FADE) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pass

# A deed taken up or dropped. Taken up, the whole command screen steps aside and lets go of the
# keyboard focus, so only the aim is left and the directions walk it, with the keys for it along
# the foot of the screen. Dropped, the page comes back with the focus on the card that was taken.
func _on_picked(deed: Action) -> void:
	if deed != null:
		_aiming = true
		_last_deed = deed
		_last_option = _battle.controller.option
		commands.hide()
		column.hide()
		glossary.hide()
		board.gui_release_focus()
		hint.text = tr("A and D to aim, E to confirm, Q to go back") \
				if not _candidates_empty() else tr("E to confirm, Q to go back")
		hint.show()
		return
	var was: bool = _aiming
	_aiming = false
	hint.hide()
	if not was or _standing or _playing:
		return
	commands.visible = _page == ROOT_PAGE
	column.visible = _page != ROOT_PAGE
	page_opened.emit(_page)
	_refresh()
	if _page == ROOT_PAGE:
		_focus_root()
	elif not _pips.is_empty():
		var back_to: Button = _pips[0]
		for index: int in range(_pips.size()):
			if _deeds[index] == _last_deed and _options[index] == _last_option:
				back_to = _pips[index]
		back_to.grab_focus()
	pass

# The player giving a deed: the commands stay aside while it plays, so it is seen whole.
func _on_committed() -> void:
	_playing = true
	_aiming = false
	commands.hide()
	column.hide()
	glossary.hide()
	hint.hide()
	pass

# Repaints the commands, the cards and the turn order once a deed has played out.
func _on_ended(_outcome: Outcome) -> void:
	cards.refresh()
	_on_queue(_battle.cycle.queue())
	_refresh()
	pass

# Whether the held deed has no one to walk the aim along: aimed at a side, its user, or nobody.
func _candidates_empty() -> bool:
	return _battle.controller.candidates().size() <= 1
