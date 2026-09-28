class_name BattleHud
extends CanvasLayer

# The battle's interface: the turn order across the top with the round under it; the commands in
# a ring round the acting character, following them on screen the way Persona and Expedition 33
# lay theirs out — Spell above, Action to the left, Defiance to the right, Item below and End
# Turn beside it, each with its key until the button icons arrive; a command's page as a column
# of wide cards down the left, one deed a card (DeedCard), with the keywords of the card in focus
# explained in boxes beside it (Glossary), so nothing covers the enemies or their plates; once a
# deed is aimed, the column keeps only its card and the preview under it; the party's cards along
# the bottom right; the Defy prompt; and a short log in the corner.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal turn_asked()
signal deed_asked(deed: Action, option: StringName)
signal page_opened(group: int)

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
const ENTRY_HIGH: float = 44.0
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
const RING_REACH: Vector2 = Vector2(400.0, 230.0)
const RING_MARGIN: float = 16.0
const RING_ROOF: float = 190.0
const RING_CHEST: float = 0.5
const RING_EASE: float = 12.0
const FLAVOUR_TINT: Color = Color(0.72, 0.7, 0.8)

# -------------------------------------------------------------------------------------------------

@onready var queue: HBoxContainer = %Queue
@onready var tally: Label = %Round
@onready var ring: Control = %Ring
@onready var column: VBoxContainer = %Column
@onready var spell_button: Button = %Spell
@onready var action_button: Button = %Action
@onready var defiance_button: Button = %Defiance
@onready var item_button: Button = %Item
@onready var done: Button = %Done
@onready var heading: Label = %Heading
@onready var entries: VBoxContainer = %Entries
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
var _playing: bool = false
var _ring_at: Vector2 = Vector2.INF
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
	battle.controller.previewed.connect(_on_preview)
	battle.controller.picked.connect(_on_picked)
	battle.runner.ended.connect(_on_ended)
	battle.controller.committed.connect(_on_committed)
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
	ring.hide()
	column.hide()
	tip.hide()
	hint.hide()
	glossary.hide()
	pass

# Whether the commands or a command's page are up for the player.
func commanding() -> bool:
	return ring.visible or column.visible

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

# Returns to the ring of commands, dropping any deed held.
func open_root() -> void:
	if _battle.controller.deed != null:
		deed_asked.emit(null, &"")
	_page = ROOT_PAGE
	_build_page()
	pass

# Which page is open: a command group, or ROOT_PAGE for the ring.
func page_shown() -> int:
	return _page

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the command buttons and starts with nothing up.
func _ready() -> void:
	tip.hide()
	ring.hide()
	column.hide()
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
	if _battle == null or not _battle.controller.awake or not commanding():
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

# Keeps the ring of commands round the acting character as the camera moves, and brings it back
# once a deed the player gave has played out and the turn is theirs again.
func _process(delta: float) -> void:
	if _playing and _battle.controller.current_state is ControlChosen:
		_playing = false
		_page = ROOT_PAGE
		_build_page()
		_slide_in()
	if ring.visible:
		_place_ring(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Puts the ring's middle on the acting character's chest as the camera sees it, held inside the
# screen and under the turn order, easing after it rather than jumping.
func _place_ring(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _unit == null or not is_instance_valid(_unit):
		return
	var chest: Vector3 = _unit.global_position + Vector3.UP * _unit.height() * RING_CHEST
	if camera.is_position_behind(chest):
		return
	var screen: Vector2 = ring.get_parent_control().size
	var goal: Vector2 = camera.unproject_position(chest)
	goal.x = clampf(goal.x, RING_REACH.x + RING_MARGIN, screen.x - RING_REACH.x - RING_MARGIN)
	goal.y = clampf(goal.y, RING_ROOF + RING_REACH.y, screen.y - RING_REACH.y - RING_MARGIN)
	_ring_at = goal if not _ring_at.is_finite() \
			else _ring_at.lerp(goal, minf(RING_EASE * delta, 1.0))
	ring.position = _ring_at
	pass

# Shows the ring of commands, or the open group's column of cards, for the acting ally, and says
# which is open so the camera can frame it.
func _build_page() -> void:
	var mine: bool = _unit != null and _unit.team == Entity.Team.ALLY and not _standing \
			and not _playing
	ring.visible = mine and _page == ROOT_PAGE
	column.visible = mine and _page != ROOT_PAGE
	if not mine:
		return
	page_opened.emit(_page)
	tip.hide()
	glossary.hide()
	Widgets.clear(entries)
	_pips.clear()
	_deeds.clear()
	_options.clear()
	if _page == ROOT_PAGE:
		_ring_at = Vector2.INF
		_place_ring(0.0)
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
	pip.custom_minimum_size = Vector2(DeedCard.WIDE, ENTRY_HIGH)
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

# Explains a card's keywords in boxes beside the page: its flavour first, then every element,
# Condition, pool and rule its words name (Glossary), the pool it is paid from, and what a
# Defiance is for one. The boxes start level with the card, as far as the screen allows.
func _explain(card: DeedCard, deed: Action) -> void:
	Widgets.clear(glossary)
	if not card.flavour.is_empty():
		glossary.add_child(_keyword_box(card.title, {"kind": "Deed", "tint": FLAVOUR_TINT,
				"text": card.flavour}))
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
	glossary.visible = glossary.get_child_count() > 0 and column.visible
	glossary.size.y = 0.0
	var floor_y: float = glossary.get_parent_control().size.y - RING_MARGIN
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
	if _unit == null or not commanding():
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
	if deed.kind == Action.Kind.DEFIANCE and _unit.held != null:
		return "%s is already held ready" % _unit.held.display_name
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
	_playing = false
	cards.refresh()
	tell("%s's turn" % unit.title())
	announce("%s's Turn" % unit.title())
	_build_page()
	if unit.team == Entity.Team.ALLY:
		_slide_in()
	pass

# Opens the ring of commands out from the acting character, as a turn opens or comes back to
# the player.
func _slide_in() -> void:
	ring.modulate.a = 0.0
	ring.scale = Vector2.ONE * 0.8
	var slide: Tween = create_tween()
	slide.set_parallel(true)
	slide.tween_property(ring, "modulate:a", 1.0, BANNER_FADE)
	slide.tween_property(ring, "scale", Vector2.ONE, BANNER_FADE) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pass

# A deed picked or dropped. Picked, the column keeps only its card, with the preview under it,
# and lets go of the keyboard focus so the directions walk the aim, not the cards. Dropped, every
# card comes back and focus returns to the one that was picked.
func _on_picked(deed: Action) -> void:
	_refresh()
	var chosen: Button = null
	for index: int in range(_pips.size()):
		var held: bool = deed != null and _deeds[index] == deed \
				and _options[index] == _battle.controller.option
		_pips[index].visible = deed == null or held
		if held:
			chosen = _pips[index]
	if deed != null:
		_last_deed = deed
		_last_option = _battle.controller.option
		glossary.hide()
		get_viewport().gui_release_focus()
		return
	tip.hide()
	if not commanding():
		return
	if _page == ROOT_PAGE:
		_focus_root()
	elif not _pips.is_empty():
		var back_to: Button = _pips[0]
		for index: int in range(_pips.size()):
			if _deeds[index] == _last_deed and _options[index] == _last_option:
				back_to = _pips[index]
		back_to.grab_focus()
	pass

# The player giving a deed: the commands step aside while it plays, so it is seen whole.
func _on_committed() -> void:
	_playing = true
	ring.hide()
	column.hide()
	glossary.hide()
	tip.hide()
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
	var pool: String = Vitals.POOLS[deed.pool()].to_lower()
	if outcome.holds != null:
		lines.append("%d %s when it is enacted, nothing now" % [deed.price(_unit), pool])
	else:
		lines.append("%d %s" % [outcome.cost, pool])
	lines.append("A and D to aim, E to confirm, Q to go back" if not _candidates_empty()
			else "E to confirm, Q to go back")
	aim.text = "\n".join(lines)
	tip.show()
	pass
