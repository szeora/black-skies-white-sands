class_name BattleHud
extends CanvasLayer

# The battle's interface: the turn order across the top (TurnStrip) with the round at its head,
# a small word over the fight's one large figure; the battle menu on a screen standing in the
# scene to the right of the acting ally (CommandScreen), as Expedition 33 stands its menus; the
# party's cards along the bottom right; and a short log in the corner.
#
# The menu is pages of four entries — the acting ally's Actions, the four after them when they
# hold more than four (SOURCE.md: eight at most), and the Items — one action a wide card
# (ActionCard). Nothing on it takes the keyboard focus; every key says what it does
# beside it, in the words of whichever device the player last touched
# (Settings.prompt_for()), and a keyboard and a controller can do exactly the same things:
#
# - the four slot keys (1 2 3 4, or Square Triangle Circle Cross) take up the entry in that slot,
#   and the same key again commits it at whoever it is aimed at; Confirm (E, Cross) takes up the
#   entry looked at and commits a held one, Cancel (Q, Circle) lets a held one go. While one is
#   held, Cross and Circle are Confirm and Cancel before they are slot keys, so on a controller
#   an action taken up with Circle is confirmed with Cross and let go with Circle;
# - left and right turn the page (the pages' names stand on a hairline whose star rides to the
#   open one, `%TabRule`), up and down look from one entry to the next (the keywords of the one
#   looked at are explained in boxes beside the page, Glossary) and scroll the bag when it holds
#   more than four;
# - Empower turns every card into its empowered form (its own, or the default one), paid in
#   Essence too; Defend (the key End Turn once had) takes up the turn's Defend, and the same key
#   again commits it. A turn is one Action (SOURCE.md, The turn): it ends on its own once that
#   has played out, unless the Action earned a follow-up, which the banner calls.
#
# Once an action is taken up the whole screen steps aside and only the aim is left, with its keys
# along the foot of the screen and nothing of what the action would do shown. The HUD tells the
# camera how much of the screen is in use, so the shot keeps that much clear of the enemies.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal action_asked(action: Action, option: StringName, empowered: bool)
signal page_opened(group: int)

# -------------------------------------------------------------------------------------------------

const SLOTS: Array[StringName] = [&"slot_1", &"slot_2", &"slot_3", &"slot_4"]
const BANNER_FADE: float = 0.2
const BANNER_HOLD: float = 0.75
const BANNER_QUEUE: int = 4
const LOG_KEPT: int = 60
const BOX_WIDE: float = 300.0
const BOX_ROOM: float = 24.0
const DOT_SIDE: float = 12.0
const GLOSSARY_LEAST: float = 360.0

# -------------------------------------------------------------------------------------------------

@onready var queue: TurnStrip = %Queue
@onready var tally: Label = %Number
@onready var screen: CommandScreen = %Screen
@onready var board: SubViewport = %Board
@onready var column: VBoxContainer = %Column
@onready var tabs: HBoxContainer = %Tabs
@onready var tab_rule: Hairline = %TabRule
@onready var entries: VBoxContainer = %Entries
@onready var more: Label = %More
@onready var empower: PromptButton = %Empower
@onready var defend: PromptButton = %Defend
@onready var glossary: VBoxContainer = %Glossary
@onready var hint: VBoxContainer = %Hint
@onready var hint_row: HBoxContainer = %HintRow
@onready var hint_rule: Hairline = %HintRule
@onready var cards: PartyCards = %Cards
@onready var banner: Headline = %Banner
@onready var log_scroll: ScrollContainer = %Scroll
@onready var log_lines: VBoxContainer = %Lines

var heading: Label = null

var _battle: Battle = null
var _unit: Entity = null
var _page: int = Entity.ACTION_GROUP
var _listed: Array[MenuEntry] = []
var _first: int = 0
var _looked: int = 0
var _held: int = -1
var _standing: bool = false
var _playing: bool = false
var _aiming: bool = false
var _empowering: bool = false
var _lines: PackedStringArray = []
var _telling: bool = false
var _scrolling: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the HUD to a battle and wires every signal it listens to.
func setup(battle: Battle) -> void:
	_battle = battle
	battle.cycle.round_opened.connect(_on_round)
	battle.cycle.queue_changed.connect(_on_queue)
	battle.cycle.turn_opened.connect(_on_turn)
	battle.controller.picked.connect(_on_picked)
	battle.controller.committed.connect(_on_committed)
	battle.runner.ended.connect(_on_ended)
	battle.runner.felled.connect(func(_down: Entity) -> void:
			_on_queue(_battle.cycle.queue()))
	Settings.device_changed.connect(_on_device_changed)
	cards.setup(battle)
	screen.camera = battle.camera
	pass

# Closes the menu, for the end of a turn.
func stand_down() -> void:
	_standing = true
	_aiming = false
	column.hide()
	hint.hide()
	glossary.hide()
	pass

# Whether the menu is up for the player.
func commanding() -> bool:
	return column.visible

# Slides the watched ally's card to the lead and repaints the menu.
func follow(unit: Entity) -> void:
	cards.follow(unit)
	_refresh()
	pass

# Adds a line to the battle log: the newest at the foot, the rest scrolling back, each one row.
func tell(text: String) -> void:
	if text.is_empty():
		return
	var line: Label = Widgets.text_in(text, &"WorldNote")
	line.mouse_filter = Control.MOUSE_FILTER_PASS
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.clip_text = true
	log_lines.add_child(line)
	while log_lines.get_child_count() > LOG_KEPT:
		var oldest: Node = log_lines.get_child(0)
		log_lines.remove_child(oldest)
		oldest.queue_free()
	if not _scrolling:
		_scrolling = true
		_scroll_log.call_deferred()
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

# Opens one page of the menu, Actions or Items, letting go of any action held.
func open_page(group: int) -> void:
	if _unit == null or _unit.team != Entity.Team.ALLY or _battle.runner.busy() \
			or not _battle.acting():
		return
	if _battle.controller.action != null:
		action_asked.emit(null, &"", false)
	_page = group
	_first = 0
	_looked = 0
	_build_page()
	pass

# Turns the page one step, round from the last to the first.
func turn_page(step: int) -> void:
	var pages: Array[int] = pages_shown()
	open_page(pages[posmod(pages.find(_page) + step, pages.size())])
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	pass

# Turns the page's cards into their empowered forms, paid in Essence too, or back.
func toggle_empower() -> void:
	if _page == Entity.ITEM_GROUP or empower.disabled or _battle.controller.action != null:
		AudioManager.play_press(&"refuse")
		return
	_empowering = not _empowering
	AudioManager.play_press(&"empower" if _empowering else &"empower_off")
	_build_page()
	pass

# Looks at another entry of the page, scrolling to it when it is out of view, and explains it.
func look(index: int) -> void:
	if _listed.is_empty():
		return
	var moved: bool = _looked != clampi(index, 0, _listed.size() - 1)
	_looked = clampi(index, 0, _listed.size() - 1)
	if moved:
		AudioManager.play_sound(AudioManager.MOVE_SOUND)
	var first: int = clampi(_first, _looked - SLOTS.size() + 1, _looked)
	if first != _first:
		_first = first
		_show_entries()
	_mark_looked()
	pass

# Takes up the entry in a slot, or, when it is the one already held, commits it at whoever it is
# aimed at.
func take(slot: int) -> void:
	var index: int = _first + slot
	if _unit == null or index >= _listed.size() or _standing or _playing:
		return
	var entry: MenuEntry = _listed[index]
	var strong: bool = _strong(entry)
	if not _why(entry).is_empty():
		AudioManager.play_press(&"refuse")
		return
	AudioManager.play_press(AudioManager.PRESS_SOUND)
	if _battle.controller.holds(entry.action, entry.option, strong):
		_battle.controller.press()
		return
	_held = index
	action_asked.emit(entry.action, entry.option, strong)
	pass

# Takes up the turn's Defend, or, when it is the one already held, commits it.
func take_defend() -> void:
	var guarding: Action = _unit.defending() if _unit != null else null
	if guarding == null or _standing or _playing:
		AudioManager.play_press(&"refuse")
		return
	AudioManager.play_press(&"defend")
	if _battle.controller.holds(guarding, &"", false):
		_battle.controller.press()
		return
	_held = -1
	action_asked.emit(guarding, &"", false)
	pass

# While an action is held, Confirm commits it and Cancel lets it go; says whether the press was one
# of those.
func _answer_aim(event: InputEvent) -> bool:
	if Settings.fresh_press(event, &"battle_confirm"):
		_confirm()
		return true
	if Settings.fresh_press(event, &"battle_cancel"):
		AudioManager.play_press(&"back")
		action_asked.emit(null, &"", false)
		return true
	return false

# Confirm: commits the action held at whoever it is aimed at, or takes up the entry looked at.
func _confirm() -> void:
	if _aiming and _battle.controller.action != null:
		AudioManager.play_press(AudioManager.PRESS_SOUND)
		_battle.controller.press()
		return
	if _looked >= _first and _looked < _first + SLOTS.size():
		take(_looked - _first)
	pass

# Whether the page's cards are shown, and taken up, in their empowered forms.
func empowering() -> bool:
	return _empowering

# The pages the acting ally's menu has: their first four Actions, the four after them when they
# have more than four, and the Items.
func pages_shown() -> Array[int]:
	var found: Array[int] = [Entity.ACTION_GROUP]
	if _unit != null and not _unit.menu(Entity.MORE_GROUP).is_empty():
		found.append(Entity.MORE_GROUP)
	found.append(Entity.ITEM_GROUP)
	return found

# Which page is open: one of pages_shown().
func page_shown() -> int:
	return _page

# How much of the command screen is in use, in its own pixels from its top left: the page, and
# beside it the room its keyword boxes may take.
func board_used() -> Vector2:
	if not column.visible:
		return Vector2.ZERO
	return Vector2(glossary.position.x + glossary.size.x, maxf(column.size.y, GLOSSARY_LEAST))

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the menu's two buttons and starts with nothing up.
func _ready() -> void:
	column.hide()
	column.visibility_changed.connect(_lay_tab_rule)
	tabs.sort_children.connect(_lay_tab_rule)
	empower.pressed.connect(toggle_empower)
	defend.pressed.connect(take_defend)
	pass

# The menu's keys: the four slots (which also commit an action held), and, while nothing is held,
# the page, the entry looked at and Empower — each once a press, a stick's or a trigger's too
# (Settings.fresh_press()).
func _unhandled_input(event: InputEvent) -> void:
	if _battle == null or _unit == null or not _battle.controller.awake or PauseMenu.active \
			or not _battle.acting() or _standing or _playing:
		return
	if _aiming and _answer_aim(event):
		get_viewport().set_input_as_handled()
		return
	if _aiming and Settings.fresh_press(event, &"defend"):
		take_defend()
		get_viewport().set_input_as_handled()
		return
	for slot: int in range(SLOTS.size()):
		if Settings.fresh_press(event, SLOTS[slot]):
			take(slot)
			get_viewport().set_input_as_handled()
			return
	if Settings.fresh_press(event, &"battle_confirm"):
		_confirm()
		get_viewport().set_input_as_handled()
		return
	if Settings.fresh_press(event, &"battle_cancel"):
		get_viewport().set_input_as_handled()
		return
	if _aiming:
		return
	if Settings.fresh_press(event, &"move_left"):
		turn_page(-1)
	elif Settings.fresh_press(event, &"move_right"):
		turn_page(1)
	elif Settings.fresh_press(event, &"move_up"):
		look(_looked - 1)
	elif Settings.fresh_press(event, &"move_down"):
		look(_looked + 1)
	elif Settings.fresh_press(event, &"empower"):
		toggle_empower()
	elif Settings.fresh_press(event, &"defend"):
		take_defend()
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# Brings the menu back once an action the player gave has played out and the turn is theirs again,
# shows the command screen only while the camera is on the acting ally, and tells the camera how
# much of it is in use.
func _process(_delta: float) -> void:
	if _battle == null:
		return
	if _playing and _battle.controller.current_state is ControlChosen:
		_playing = false
		if _battle.cycle.follow_up and _battle.cycle.taken == 1:
			announce(tr("Follow-Up"))
			tell(tr("%s earns a follow-up") % _unit.title())
		_build_page()
	screen.visible = commanding() and _battle.acting()
	_battle.camera.make_room(board_used())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays the open page out for the acting ally on the command screen beside them, and says which is
# open so the camera can frame it.
func _build_page() -> void:
	var mine: bool = _unit != null and _unit.team == Entity.Team.ALLY and not _standing \
			and not _playing
	column.visible = mine and not _aiming
	if not mine:
		glossary.hide()
		cards.preview_cost(null, 0, 0)
		return
	if screen.subject != _unit:
		screen.stand_by(_unit)
	page_opened.emit(_page)
	_list()
	_dress_tabs()
	_dress_foot()
	_looked = clampi(_looked, 0, maxi(_listed.size() - 1, 0))
	_first = clampi(_first, 0, maxi(_listed.size() - SLOTS.size(), 0))
	_show_entries()
	_flash_cost()
	pass

# Everything the open page offers: one entry an action, or, on the Items page, one an article in
# the bag that does anything in a fight.
func _list() -> void:
	_listed.clear()
	if _page == Entity.ITEM_GROUP:
		var seen: Array[StringName] = []
		for use: Action in _unit.menu(_page):
			for item: Item in Use.stocked(_unit):
				var key: StringName = StringName(item.article.resource_path)
				if not seen.has(key):
					seen.append(key)
					_listed.append(MenuEntry.of_item(use, item))
		return
	for action: Action in _unit.menu(_page):
		_listed.append(MenuEntry.of_action(action))
	pass

# The row of pages along the head: the open one underlined, the others quiet, with the keys that
# turn the page on their pills at either end.
func _dress_tabs() -> void:
	Widgets.clear(tabs)
	tabs.add_child(Widgets.action_cap(&"move_left"))
	for group: int in pages_shown():
		var tab: Label = Widgets.text_in(tr(Entity.GROUPS[group]),
				&"TabOn" if group == _page else &"TabOff")
		tabs.add_child(tab)
		if group == _page:
			heading = tab
	tabs.add_child(Widgets.action_cap(&"move_right"))
	pass

# Stands the hairline under the row of pages, as wide as the row, its star under the open one,
# whenever the row is laid out; it shows and hides with the menu.
func _lay_tab_rule() -> void:
	tab_rule.visible = column.visible
	var row: Rect2 = tabs.get_global_rect()
	tab_rule.position = Vector2(row.position.x, row.end.y - Hairline.RIDER_SIDE * 0.5)
	tab_rule.size = Vector2(row.size.x, Hairline.RIDER_SIDE)
	if heading != null and is_instance_valid(heading):
		tab_rule.ride_to(heading.get_global_rect().get_center().x - row.position.x)
	pass

# The foot of the page: Empower, turned over onto the sand while it is on and barred where
# nothing may be empowered, and Defend, each with its key on a pill.
func _dress_foot() -> void:
	var any: bool = false
	for entry: MenuEntry in _listed:
		any = any or (entry.option.is_empty() and entry.action.empowerable())
	any = any and _unit.may_empower()
	empower.visible = _page != Entity.ITEM_GROUP
	empower.disabled = not any
	if not any:
		_empowering = false
	empower.set_pressed_no_signal(_empowering)
	empower.name_key(&"empower", tr("Empowered") if _empowering else tr("Empower"))
	Widgets.set_sand(empower, _empowering)
	empower.tooltip_text = tr("%d Essence left") % _unit.essence
	defend.name_key(&"defend", tr("Defend"))
	defend.tooltip_text = _unit.defending().summary() if _unit.defending() != null else ""
	defend.visible = _unit.defending() != null
	pass

# The four cards in view: the entries from the first one shown, each with the key of its slot,
# and a faint empty frame for every slot the page does not fill; under them, when the page holds
# more than four, how to reach the rest.
func _show_entries() -> void:
	Widgets.clear(entries)
	for slot: int in range(SLOTS.size()):
		var index: int = _first + slot
		var card: ActionCard = ActionCard.new()
		card.name = "Entry%d" % (slot + 1)
		entries.add_child(card)
		card.key(Settings.prompt_for(SLOTS[slot]))
		if index >= _listed.size():
			card.leave_empty(tr("Empty"))
			continue
		var entry: MenuEntry = _listed[index]
		if _strong(entry):
			var form: Action = _form_of(entry.action)
			card.fill(tr("%s, Empowered") % tr(entry.title), form.price(_unit),
					entry.action.essence_cost(), form.aim_text(), _form_text(entry.action),
					entry.flavour)
		else:
			card.fill(entry.title, entry.action.price(_unit), 0, entry.aim, entry.does,
					entry.flavour)
		card.pressed.connect(take.bind(slot))
		card.mouse_entered.connect(look.bind(index))
	more.visible = _listed.size() > SLOTS.size() or _listed.is_empty()
	more.text = tr("%s and %s for more: %d to %d of %d") % [Settings.prompt_for(&"move_up"),
			Settings.prompt_for(&"move_down"), _first + 1,
			mini(_first + SLOTS.size(), _listed.size()), _listed.size()]
	if _listed.is_empty():
		more.text = tr("The bag holds nothing to use in a fight") \
				if _page == Entity.ITEM_GROUP else tr("Nothing here yet")
	_refresh()
	_mark_looked()
	pass

# Lights the card being looked at and explains its keywords beside the page.
func _mark_looked() -> void:
	for slot: int in range(entries.get_child_count()):
		(entries.get_child(slot) as ActionCard).look(_first + slot == _looked
				and _first + slot < _listed.size())
	if _looked < _listed.size() and column.visible:
		_explain(entries.get_child(_looked - _first) as ActionCard, _listed[_looked].action)
	else:
		glossary.hide()
	_flash_cost()
	pass

# Flashes on the acting ally's card what the card looked at would spend, or, while one is held
# and aimed, what the held one will; nothing while no card is in play.
func _flash_cost() -> void:
	var slot: int = (_held if _aiming else _looked) - _first
	var priced: ActionCard = entries.get_child(slot) as ActionCard \
			if slot >= 0 and slot < entries.get_child_count() else null
	var shown: bool = priced != null and (column.visible or _aiming) and not _playing \
			and _first + slot < _listed.size()
	cards.preview_cost(_unit if shown else null, priced.cost if shown else 0,
			priced.essence_cost if shown else 0)
	pass

# Whether an entry is shown and taken up in its empowered form: Empower is on and it may be.
func _strong(entry: MenuEntry) -> bool:
	return _empowering and entry.option.is_empty() and entry.action.empowerable()

# The Action an entry becomes empowered: its own empowered form, or itself in the default way.
func _form_of(action: Action) -> Action:
	return action.empowered if action.empowered != null else action

# What an Action does empowered, as its card reads: its own form's rules, or its plain rules and
# then what the default form adds.
func _form_text(action: Action) -> String:
	if action.empowered != null:
		return action.empowered.summary()
	return "%s %s" % [action.summary(), action.empowered_summary()]

# Explains a card's keywords in boxes beside the page: its flavour first, then its empowered form
# and what it costs, then every element, Condition, pool and rule its words name (Glossary), and
# the Power it is paid with, dropping the last of them that would run past the column's foot. The
# boxes start level with the card, as far as the column allows.
func _explain(card: ActionCard, action: Action) -> void:
	Widgets.clear(glossary)
	if not card.flavour.is_empty():
		glossary.add_child(_keyword_box(card.title, {"kind": "", "tint": Glossary.NO_TINT,
				"text": card.flavour}))
	var words: PackedStringArray = Glossary.found_in(card.summary)
	if action.empowerable():
		glossary.add_child(_keyword_box(tr("Empowered"), {"kind": tr("%d Essence")
				% action.essence_cost(), "tint": Glossary.NO_TINT,
				"text": action.empowered_summary()}))
		for word: String in Glossary.found_in(action.empowered_summary()):
			if not words.has(word):
				words.append(word)
	var extra: Array[String] = ["Power"]
	if action.empowerable():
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

# One keyword's box: a plate with its name behind a dot of its colour, what kind of thing it is,
# and what it does; the card's own flavour, which has no kind, in italics.
func _keyword_box(word: String, meaning: Dictionary) -> PanelContainer:
	var box: PanelContainer = PanelContainer.new()
	box.theme_type_variation = &"Plate"
	box.custom_minimum_size = Vector2(BOX_WIDE, 0.0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lines)
	var head: HBoxContainer = HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", 8)
	lines.add_child(head)
	var shade: Color = meaning["tint"]
	if shade.a > 0.0:
		var dot: Badge = Badge.of(shade, DOT_SIDE)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(dot)
	head.add_child(Widgets.text_in(tr(word), &"Strong"))
	var kind: String = meaning["kind"]
	if not kind.is_empty():
		var called: Label = Widgets.text_in(tr(kind), &"Caption")
		called.uppercase = true
		called.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		head.add_child(called)
	var text: Label = Widgets.text_in(meaning["text"], &"Flavour" if kind.is_empty()
			else &"Detail")
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(BOX_WIDE - BOX_ROOM, 0.0)
	text.size.x = BOX_WIDE - BOX_ROOM
	lines.add_child(text)
	return box

# Repaints what can be used and why not, without rebuilding anything.
func _refresh() -> void:
	if _unit == null:
		return
	var held: bool = not _battle.acting()
	hint.visible = _aiming
	if not commanding():
		return
	var busy: bool = _battle.runner.busy() or held
	defend.disabled = held
	for slot: int in range(entries.get_child_count()):
		var index: int = _first + slot
		if index >= _listed.size():
			continue
		var card: ActionCard = entries.get_child(slot) as ActionCard
		var why: String = _why(_listed[index])
		card.bar(why)
		card.disabled = busy or not why.is_empty()
	pass

# Why an entry cannot be used now, in the form it is shown in: the Power or the Essence it is
# short of, or nothing to aim it at.
func _why(entry: MenuEntry) -> String:
	var action: Action = entry.action
	var strong: bool = _strong(entry)
	var paid: Action = _form_of(action) if strong else action
	if _unit.power < paid.price(_unit):
		return tr("Not enough Power — %d of %d") % [_unit.power, paid.price(_unit)]
	if strong and _unit.essence_reach() < action.essence_cost():
		return tr("Not enough Essence — %d of %d") % [_unit.essence, action.essence_cost()]
	var orders: Array[Order] = (action as Use).targets_for(_unit, _battle, entry.option) \
			if action is Use else action.orders(_unit, _battle, strong)
	return tr("Nothing to aim it at") if orders.is_empty() else ""

# Scrolls the log to its newest line, once the container has laid it out.
func _scroll_log() -> void:
	_scrolling = false
	log_scroll.scroll_vertical = int(log_scroll.get_v_scroll_bar().max_value)
	pass

# Plays the next banner line: fade in, hold, fade out, then the one after it.
func _speak() -> void:
	if _lines.is_empty():
		_telling = false
		return
	_telling = true
	banner.say(_lines[0])
	_lines.remove_at(0)
	banner.modulate.a = 0.0
	var beat: Tween = create_tween()
	beat.tween_property(banner, "modulate:a", 1.0, BANNER_FADE)
	beat.tween_interval(BANNER_HOLD)
	beat.tween_property(banner, "modulate:a", 0.0, BANNER_FADE)
	beat.tween_callback(_speak)
	pass

# Names along the foot of the screen, while an action is held, the keys that walk the aim, the
# one that commits it and the one that lets it go: each key on its pill before what it does,
# straight on the world over a hairline, as the world's own prompt is (it stood on a dark band).
func _name_aim_keys() -> void:
	Widgets.clear(hint_row)
	if _battle.controller.candidates().size() > 1:
		hint_row.add_child(Widgets.action_cap(&"move_left"))
		hint_row.add_child(Widgets.action_cap(&"move_right"))
		hint_row.add_child(_aim_word(tr("choose the target")))
	hint_row.add_child(Widgets.action_cap(&"battle_confirm"))
	hint_row.add_child(_aim_word(tr("confirms")))
	hint_row.add_child(Widgets.action_cap(&"battle_cancel"))
	hint_row.add_child(_aim_word(tr("goes back")))
	pass

# What a key of the aim does, in words that read on the world.
func _aim_word(said: String) -> Label:
	var words: Label = Widgets.text_in(said, &"WorldLine")
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return words

# What the keys named along the foot do while an action is held, as they are written, in order.
func aim_words() -> String:
	var said: PackedStringArray = []
	for part: Node in hint_row.get_children():
		if part is Label and not part is KeyCap:
			said.append((part as Label).text)
	return "  ".join(said)

# -------------------------------------------------------------------------------------------------

# Shows the round number.
func _on_round(number: int) -> void:
	tally.text = str(number)
	pass

# Rebuilds the turn order: whoever is acting, then everyone still to act this round.
func _on_queue(upcoming: Array[Entity]) -> void:
	queue.show_order(_battle.cycle.current, upcoming)
	pass

# A turn opening: the banner, the cards, and the menu back on its first page, opening out beside
# an ally.
func _on_turn(unit: Entity) -> void:
	_unit = unit
	_page = Entity.ACTION_GROUP
	_first = 0
	_looked = 0
	_held = -1
	_standing = false
	_playing = false
	_aiming = false
	_empowering = false
	tell(tr("%s's turn") % unit.title())
	announce(tr("%s's Turn") % unit.title())
	_build_page()
	if unit.team == Entity.Team.ALLY:
		_slide_in()
	pass

# Opens the menu out from the acting character's side, as a turn opens.
func _slide_in() -> void:
	column.modulate.a = 0.0
	var slide: Tween = create_tween()
	slide.tween_property(column, "modulate:a", 1.0, BANNER_FADE)
	pass

# An action taken up or let go. Taken up, the whole command screen steps aside, so only the aim is
# left, with the keys for it along the foot of the screen. Let go, the page comes back as it was.
func _on_picked(action: Action) -> void:
	if action != null:
		_aiming = true
		column.hide()
		glossary.hide()
		_name_aim_keys()
		hint.show()
		hint_rule.draw_in()
		return
	var was: bool = _aiming
	_aiming = false
	_held = -1
	hint.hide()
	if not was or _standing or _playing:
		return
	column.show()
	page_opened.emit(_page)
	_refresh()
	_mark_looked()
	pass

# The player giving an action: the menu stays aside while it plays, so it is seen whole.
func _on_committed() -> void:
	_playing = true
	_aiming = false
	column.hide()
	glossary.hide()
	hint.hide()
	pass

# Repaints the turn order and the menu once an action has played out; the cards are repainted with
# the intents (Battle.show_intents()).
func _on_ended(_outcome: Outcome) -> void:
	_on_queue(_battle.cycle.queue())
	_refresh()
	pass

# The player picking up the other device: every key on the screen is named again.
func _on_device_changed(_pad: bool) -> void:
	if _aiming:
		_name_aim_keys()
	elif commanding():
		_build_page()
	pass
