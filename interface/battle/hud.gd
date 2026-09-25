class_name BattleHud
extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal turn_asked()
signal deed_asked(deed: Action)
signal fled()

# -------------------------------------------------------------------------------------------------

const CHIP_TINT: Color = Palette.PANEL
const ALLY_EDGE: Color = Palette.PARTY
const FOE_EDGE: Color = Palette.FOE
const NOW_EDGE: Color = Palette.GOLD
const FACE_SIZE: float = 56.0
const NOW_SIZE: float = 72.0
const EDGE_WIDTH: int = 2
const NOW_WIDTH: int = 4
const ROOT_PAGE: int = -1
const ENTRY_HIGH: float = 52.0
const CURSOR_TINT: Color = Palette.GOLD
const PLAIN_TINT: Color = Color(0.9, 0.9, 0.94)
const BARRED_TINT: Color = Color(0.72, 0.46, 0.5)
const SURE_TIME: float = 3.0
const BANNER_FADE: float = 0.2
const BANNER_HOLD: float = 0.75
const BANNER_QUEUE: int = 4
const CHIP_GAP: int = 3
const CHIP_BAR: float = 6.0
const CHIP_MARK: float = 10.0
const BAR_BACK: Color = Color(0.2, 0.16, 0.26)
const BAR_FILL: Color = Color(0.86, 0.28, 0.30)
const LOG_TEXT: int = 13
const LOG_KEPT: int = 60

# -------------------------------------------------------------------------------------------------

@onready var tally: Label = %Round
@onready var queue: HBoxContainer = %Queue
@onready var now: Label = %Now
@onready var cards: PartyCards = %Cards
@onready var menu: PanelContainer = %Menu
@onready var list: VBoxContainer = %List
@onready var hint: Label = %Hint
@onready var banner: Label = %Banner
@onready var log_scroll: ScrollContainer = %Scroll
@onready var log_lines: VBoxContainer = %Lines
@onready var done: Button = %Done
@onready var flee: Button = %Flee
@onready var picks: HFlowContainer = %Options
@onready var minimap: BattleMinimap = %Minimap
@onready var targets: TargetList = %Targets
@onready var tip: PanelContainer = %Tip
@onready var aim: Label = %Aim
@onready var prompt: PanelContainer = %Prompt
@onready var question: Label = %Question
@onready var yes: Button = %Yes
@onready var no: Button = %No

var _battle: Battle = null
var _unit: Entity = null
var _picked: Action = null
var _pips: Array[Button] = []
var _deeds: Array[Action] = []
var _kinds: Array[int] = []
var _hits: Array[Callable] = []
var _page: int = ROOT_PAGE
var _standing: bool = false
var _cursor: int = 0
var _sure: float = 0.0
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
	battle.runner.felled.connect(_on_felled)
	yes.pressed.connect(func() -> void: battle.answer(true))
	no.pressed.connect(func() -> void: battle.answer(false))
	minimap.setup(battle)
	targets.setup(battle)
	cards.setup(battle)
	pass

# Closes the menu and the target list, for the end of a turn.
func stand_down() -> void:
	_standing = true
	targets.offer(null)
	picks.hide()
	menu.hide()
	tip.hide()
	done.hide()
	flee.hide()
	pass

# Reorders the party cards behind whoever the camera is watching.
func follow(unit: Entity) -> void:
	cards.follow(unit)
	_refresh_menu()
	pass

# Presses one entry of the command menu by index.
func pick(index: int) -> void:
	if index < 0 or index >= _hits.size() or _pips[index].disabled:
		return
	_hits[index].call()
	pass

# Shows or hides the reaction prompt.
func ask(offer: ReactionOffer) -> void:
	prompt.visible = offer != null
	question.text = offer.line() if offer != null else ""
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the buttons and starts with an empty menu.
func _ready() -> void:
	tip.hide()
	menu.hide()
	done.pressed.connect(func() -> void:
			stand_down()
			turn_asked.emit())
	flee.pressed.connect(_on_flee)
	pass

# Runs the escape confirmation down and keeps the cursor's reason current.
func _process(delta: float) -> void:
	if _standing:
		return
	if _sure > 0.0:
		_sure = maxf(_sure - delta, 0.0)
		if _sure == 0.0:
			flee.text = "Escape"
	if _battle != null:
		var mine: bool = _battle.cycle.current != null \
				and _battle.cycle.current.team == Entity.Team.ALLY
		done.visible = mine
		flee.visible = mine
		if mine and _sure <= 0.0:
			flee.text = _flee_line()
	pass

# Walks the command menu and the target list, and commits or backs out.
func _unhandled_input(event: InputEvent) -> void:
	if _battle == null or not _battle.controller.awake or not menu.visible:
		return
	if event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"move_down"):
		if targets.is_open():
			targets.step(1)
		else:
			_step_cursor(1)
	elif event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"move_up"):
		if targets.is_open():
			targets.step(-1)
		else:
			_step_cursor(-1)
	elif event.is_action_pressed(&"select") and targets.is_open():
		targets.is_confirmed()
	elif event.is_action_pressed(&"select") and _battle.controller.deed == null:
		pick(_cursor)
	elif event.is_action_pressed(&"cancel") and _page != ROOT_PAGE \
			and _battle.controller.deed == null:
		_open_root()
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Rebuilds the command menu for whichever page it is on.
func _build_menu() -> void:
	Widgets.clear(list)
	_pips.clear()
	_deeds.clear()
	_kinds.clear()
	_hits.clear()
	var mine: bool = _unit != null and _unit.team == Entity.Team.ALLY
	menu.visible = mine
	if not mine:
		return
	if _page == ROOT_PAGE:
		_build_root()
	else:
		_build_group(_page)
	_cursor = clampi(_cursor, 0, maxi(_pips.size() - 1, 0))
	_refresh_menu()
	take_focus()
	pass

# Puts keyboard focus on the command menu.
func take_focus() -> void:
	if not menu.visible or _pips.is_empty() or _battle == null or not _battle.acting():
		return
	if targets.is_open():
		return
	_pips[clampi(_cursor, 0, _pips.size() - 1)].grab_focus()
	pass

# The top level of the menu: the five groups.
func _build_root() -> void:
	for group: int in range(Entity.GROUPS.size()):
		if _group_deeds(group).is_empty():
			continue
		_entry(Entity.GROUPS[group], "", _open_group.bind(group), null, group)
	pass

# One group's page: every deed in it, plus a Back.
func _build_group(group: int) -> void:
	for deed: Action in _group_deeds(group):
		_entry(deed.display_name, "%d %s" % [deed.price(_unit), "pw" if deed.spell else "en"],
				func() -> void: deed_asked.emit(deed), deed)
	_entry("Back", "", _open_root)
	pass

# The acting unit's deeds belonging to one group.
func _group_deeds(group: int) -> Array[Action]:
	var found: Array[Action] = []
	if _unit == null:
		return found
	for deed: Action in _unit.menu():
		if Entity.group_of(deed) == group:
			found.append(deed)
	return found

# Opens a group's page.
func _open_group(group: int) -> void:
	_page = group
	_cursor = 0
	var roll: Array[Action] = _group_deeds(group)
	_build_menu()
	if roll.size() == 1:
		deed_asked.emit(roll[0])
	pass

# Returns to the top level, dropping any deed held.
func _open_root() -> void:
	_page = ROOT_PAGE
	_cursor = 0
	if _battle.controller.deed != null:
		deed_asked.emit(null)
	_build_menu()
	pass

# One menu row: its name, its cost, what it does, and why it is greyed out.
func _entry(text: String, cost: String, hit: Callable, deed: Action = null,
		group: int = -1) -> void:
	var pip: Button = Button.new()
	pip.name = "Entry%d" % (_pips.size() + 1)
	pip.focus_mode = Control.FOCUS_ALL
	pip.toggle_mode = deed != null
	pip.custom_minimum_size = Vector2(0.0, ENTRY_HIGH)
	pip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pip.text = "%s%s" % [text, "     %s" % cost if not cost.is_empty() else ""]
	pip.tooltip_text = deed.blurb if deed != null else ""
	pip.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
	pip.pressed.connect(hit)
	pip.mouse_entered.connect(func() -> void:
			_cursor = _pips.find(pip)
			_refresh_menu())
	pip.focus_entered.connect(func() -> void:
			_cursor = _pips.find(pip)
			_refresh_menu())
	list.add_child(pip)
	_pips.append(pip)
	_deeds.append(deed)
	_kinds.append(group)
	_hits.append(hit)
	pass

# Repaints the menu's enabled states and costs without rebuilding it.
func _refresh_menu() -> void:
	if _unit == null or not menu.visible:
		return
	var held: bool = not _battle.acting()
	var busy: bool = _battle.runner.busy() or held
	if held:
		hint.text = "Watching %s    Z or C to return to %s" % [_battle.watched.title(),
				_unit.title()]
		hint.visible = true
	for index: int in range(_pips.size()):
		var pip: Button = _pips[index]
		var deed: Action = _deeds[index]
		if deed != null:
			pip.disabled = busy or not _why(deed).is_empty()
			pip.tooltip_text = _why(deed) if pip.disabled and not busy else deed.blurb
			pip.set_pressed_no_signal(deed == _picked)
		elif _kinds[index] >= 0:
			pip.disabled = busy or _group_ready(_kinds[index]) == 0
			pip.tooltip_text = _group_why(_kinds[index]) if pip.disabled and not busy else ""
		else:
			pip.disabled = busy
	if not held:
		var reason: String = _cursor_why()
		hint.text = reason
		hint.visible = not reason.is_empty()
	done.disabled = held
	flee.disabled = held
	_paint_cursor()
	pass

# Tints the row the keyboard cursor is on.
func _paint_cursor() -> void:
	for index: int in range(_pips.size()):
		var shade: Color = CURSOR_TINT if index == _cursor else PLAIN_TINT
		if _pips[index].disabled and _deeds[index] != null \
				and not _deeds[index].affordable(_unit):
			shade = BARRED_TINT
		_pips[index].add_theme_color_override(&"font_color", shade)
		_pips[index].add_theme_color_override(&"font_disabled_color", shade)
	pass

# Walks the keyboard cursor, skipping rows that cannot be used.
func _step_cursor(step: int) -> void:
	if _pips.is_empty():
		return
	var spot: int = _cursor
	for tries: int in range(_pips.size()):
		spot = posmod(spot + step, _pips.size())
		if not _pips[spot].disabled:
			break
	_cursor = spot
	_paint_cursor()
	pass

# Adds a line to the battle log. The last four sit on screen and the rest scroll back, so the
# player can read what happened rather than catching a banner before it fades. Every entry is one
# row: a long one is trimmed with an ellipsis rather than wrapped, so four entries are always four
# rows and the box never reflows under the reader.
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

# Scrolls the log to its newest line, a frame later so the container has laid that line out first.
func _scroll_log() -> void:
	await get_tree().process_frame
	if is_instance_valid(log_scroll):
		log_scroll.scroll_vertical = int(log_scroll.get_v_scroll_bar().max_value)
	pass

# Queues a line for the centred banner, dropping the oldest when the queue is full.
func _banner_line(text: String) -> void:
	if text.is_empty():
		return
	if _lines.size() >= BANNER_QUEUE:
		_lines.remove_at(0)
	_lines.append(text)
	if not _telling:
		_speak()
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

# Escape asks once and leaves on the second press.
func _on_flee() -> void:
	if _sure > 0.0:
		_sure = 0.0
		flee.text = _flee_line()
		fled.emit()
		return
	_sure = SURE_TIME
	flee.text = "Escape?  Press again"
	pass

# The Escape button's label, carrying the odds of getting away.
func _flee_line() -> String:
	var check: SkillCheck = _battle.escape_check() if _battle != null else null
	return "Escape  %d%%" % roundi(check.chance() * 100.0) if check != null else "Escape"

# Why a deed cannot be used: the pool it is short of, or nothing in reach.
func _why(deed: Action) -> String:
	if _unit == null or deed == null:
		return ""
	if not deed.affordable(_unit):
		var spell: bool = deed.spell
		return "Not enough %s — %d of %d%s" % ["Power" if spell else "Energy",
				_unit.power if spell else _unit.energy, deed.price(_unit),
				".  Power comes back on Rest" if spell else ""]
	if deed.targets(_unit, _battle).is_empty():
		return "Nothing it can reach from here"
	return ""

# Why a whole group is greyed out, if every deed in it shares one reason.
func _group_why(group: int) -> String:
	var roll: Array[Action] = _group_deeds(group)
	if roll.is_empty():
		return ""
	var reasons: PackedStringArray = []
	for deed: Action in roll:
		var reason: String = _why(deed)
		if not reason.is_empty() and not reasons.has(reason):
			reasons.append(reason)
	return reasons[0] if reasons.size() == 1 else "Nothing here can be used yet"

# The reason shown under the cursor, for a deed or a group.
func _cursor_why() -> String:
	if _cursor < 0 or _cursor >= _pips.size() or not _pips[_cursor].disabled:
		return ""
	if _deeds[_cursor] != null:
		return _why(_deeds[_cursor])
	elif _kinds[_cursor] >= 0:
		return _group_why(_kinds[_cursor])
	return ""

# How many deeds in a group can actually be aimed at something.
func _group_ready(group: int) -> int:
	var count: int = 0
	for deed: Action in _group_deeds(group):
		if not deed.targets(_unit, _battle).is_empty():
			count += 1
	return count

# One turn-queue entry: a boxed square portrait with that unit's Life under it, and its Condition
# markers below the box rather than inside it. Outside, they read against the sky instead of a dark
# plate, and a unit carrying nothing leaves no empty strip under its chip.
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

# The Condition markers under a chip, one small tinted square each. No minimum height, so a unit
# carrying nothing contributes no row at all and its chip keeps a clean edge.
func _chip_marks(unit: Entity, wide: float) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Marks"
	row.custom_minimum_size = Vector2(wide, 0.0)
	row.add_theme_constant_override(&"separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	for one: Condition in unit.worn():
		var mark: PanelContainer = PanelContainer.new()
		mark.custom_minimum_size = Vector2.ONE * CHIP_MARK
		mark.tooltip_text = "%s: %s" % [one.display_name, one.blurb]
		mark.add_theme_stylebox_override(&"panel", _chip_skin(one.tint))
		row.add_child(mark)
	return row

# A small rounded fill in one colour, for a chip's Life bar and its Condition markers.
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

# Rebuilds the turn queue chips.
func _on_queue(upcoming: Array[Entity]) -> void:
	Widgets.clear(queue)
	var acting: Entity = _battle.cycle.current
	now.text = acting.title() if acting != null and acting.alive() else ""
	if acting != null and acting.alive():
		queue.add_child(_chip(acting, true))
	for unit: Entity in upcoming:
		queue.add_child(_chip(unit, false))
	pass

# A turn opening: repaints the menu, the cards and the banner.
func _on_turn(unit: Entity) -> void:
	_picked = null
	_page = ROOT_PAGE
	_cursor = 0
	_unit = unit
	_standing = false
	picks.show()
	cards.refresh()
	_build_menu()
	_announce(unit)
	pass

# The banner line naming whose turn it is.
func _announce(unit: Entity) -> void:
	tell("%s's Turn." % unit.title())
	_banner_line("%s's Turn." % unit.title())
	if unit.team != Entity.Team.ALLY:
		return
	menu.modulate.a = 0.0
	menu.scale = Vector2(1.0, 0.96)
	menu.pivot_offset = Vector2(0.0, menu.size.y)
	var slide: Tween = create_tween()
	slide.set_parallel(true)
	slide.tween_property(menu, "modulate:a", 1.0, BANNER_FADE)
	slide.tween_property(menu, "scale", Vector2.ONE, BANNER_FADE) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	pass

# Builds the option buttons a deed offers, such as elements or feats.
func _build_options(deed: Action) -> void:
	Widgets.clear(picks)
	if _unit == null or deed == null or _unit.team != Entity.Team.ALLY:
		return
	var keys: Array[StringName] = _unit.options(deed)
	if keys.is_empty():
		return
	keys.push_front(&"")
	for key: StringName in keys:
		var pip: Button = Button.new()
		pip.text = "None" if key.is_empty() else BattleHud.option_name(key)
		pip.toggle_mode = true
		pip.focus_mode = Control.FOCUS_ALL
		pip.custom_minimum_size = Vector2(88.0, 40.0)
		pip.set_pressed_no_signal(key == _battle.controller.option)
		pip.pressed.connect(func() -> void:
				_battle.controller.choose(key)
				_build_options(deed))
		picks.add_child(pip)
	pass

# What an option key reads as, which for an element is its display name.
static func option_name(key: StringName) -> String:
	return Element.named(key) if Element.KEYS.has(key) else String(key).capitalize()

# Opens the target list for a picked deed, or closes it when one is dropped.
func _on_picked(deed: Action) -> void:
	_picked = deed
	_refresh_menu()
	_build_options(deed)
	targets.offer(deed)
	if deed == null:
		take_focus()
	pass

# Repaints the menu, the cards and the turn queue once an action has played out.
func _on_ended(_outcome: Outcome) -> void:
	cards.refresh()
	_on_queue(_battle.cycle.queue())
	_refresh_menu()
	pass

# Rebuilds the queue and the cards after someone goes down.
func _on_felled(_unit_down: Entity) -> void:
	_on_queue(_battle.cycle.queue())
	cards.refresh()
	pass

# Fills the aim tooltip from a previewed outcome, or hides it.
func _on_preview(outcome: Outcome) -> void:
	if outcome == null or not outcome.valid or _battle.controller.deed == null:
		aim.text = ""
		tip.hide()
		return
	var deed: Action = outcome.order.action
	var lines: PackedStringArray = [deed.display_name]
	if not deed.blurb.is_empty():
		lines.append(deed.blurb)
	if outcome.order.area != null and outcome.order.target == null:
		lines.append("On %s" % outcome.order.area.display_name)
	lines.append_array(outcome.lines())
	lines.append("%d %s" % [outcome.cost, "power" if outcome.order.action.spell else "energy"])
	aim.text = "\n".join(lines)
	tip.show()
	pass
