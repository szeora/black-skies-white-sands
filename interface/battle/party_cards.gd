class_name PartyCards
extends Control

# The party along the bottom right: one portrait card per marcher, the watched ally's card leading
# at the right edge at full size and turned over onto the sand, the rest smaller and dimmed to its
# left, sliding round when the watch moves on. Each reads, beside its portrait, its name with its
# Guard and its Life; the Life bar; its Power as discs and its Essence as stars (spent ones
# hollow); a line of its element stacks; and under it a line of its Conditions. The discs and
# stars the action looked at would spend flash on the acting ally's card (preview_cost()). A red
# alert over a card names every foe whose declared intent falls on that ally. A card is also a
# target: banded faintly in the aim's gold when the action held can be aimed at it and fully under
# the pointer; hovering it aims at that ally and clicking commits, which is how the mouse reaches
# the party.
#
# A card never changes size (Roberto, October 2026: the menus keep fixed sizes): what it holds
# stands in a frame of its own that asks the card for nothing, every line keeps to `LINES_ROOM`,
# the two pools share one line between them (`_share_pools()`, Pips.fit_wide) and the two lines
# of marks shrink, shorten and at last count what they cannot show (MarkLine).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(unit: Entity)
signal picked(unit: Entity)

# -------------------------------------------------------------------------------------------------

const CARD_SIZE: Vector2 = Vector2(320.0, 120.0)
const GAP: float = 8.0
const FACE_SIZE: float = 72.0
const FACE_GAP: int = 12
const LINES_ROOM: float = 212.0
const LINE_GAP: int = 3
const POOL_GAP: int = 12
const LIFE_HIGH: float = 8.0
const GUARD_DOT: float = 10.0
const SLIDE_TIME: float = 0.25
const WRAP_GAP: float = 1.5
const SMALL: float = 0.75
const IDLE_TINT: Color = Color(0.84, 0.84, 0.88, 0.8)
const ALERT_HIGH: float = 28.0

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _cards: Array[PanelContainer] = []
var _bars: Array[ProgressBar] = []
var _tallies: Array[Label] = []
var _powers: Array[Pips] = []
var _essences: Array[Pips] = []
var _guards: Array[Label] = []
var _shields: Array[Badge] = []
var _fallen: Array[Label] = []
var _names: Array[Label] = []
var _stacks: Array[MarkLine] = []
var _chips: Array[MarkLine] = []
var _alerts: Array[Label] = []
var _line: Array[Entity] = []
var _slide: Tween = null
var _first: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the cards to a battle and builds one per marcher.
func setup(battle: Battle) -> void:
	_battle = battle
	rebuild()
	pass

# Rebuilds every card from scratch, after the party has changed.
func rebuild() -> void:
	for old: PanelContainer in _cards:
		remove_child(old)
		old.queue_free()
	_cards.clear()
	_bars.clear()
	_tallies.clear()
	_powers.clear()
	_essences.clear()
	_guards.clear()
	_shields.clear()
	_fallen.clear()
	_names.clear()
	_stacks.clear()
	_chips.clear()
	_alerts.clear()
	_line.clear()
	if _battle == null:
		return
	for unit: Entity in _battle.formation.line_of(Entity.Team.ALLY):
		var card: PanelContainer = _card(unit)
		add_child(card)
		_cards.append(card)
		_line.append(unit)
	_first = 0
	_lay(false)
	refresh()
	pass

# Slides the row round so the watched ally's card leads it.
func follow(unit: Entity) -> void:
	var index: int = _line.find(unit)
	if index < 0 or index == _first:
		refresh()
		return
	_first = index
	_lay(true)
	refresh()
	pass

# Flashes the Power and Essence an action would spend on one ally's card, and stops any other
# card flashing; no ally stops them all.
func preview_cost(unit: Entity, power: int, essence: int) -> void:
	for index: int in range(_line.size()):
		var mine: bool = _line[index] == unit
		_powers[index].show_spending(power if mine else 0)
		_essences[index].show_spending(essence if mine else 0)
	pass

# The ally whose card currently leads the row.
func leading() -> Entity:
	return _line[_first] if _first < _line.size() else null

# The card standing for one ally, or null.
func card_of(unit: Entity) -> PanelContainer:
	var index: int = _line.find(unit)
	return _cards[index] if index >= 0 else null

# Repaints every card's Life, pools, marks and edge without rebuilding or moving them.
func refresh() -> void:
	for index: int in range(_cards.size()):
		var unit: Entity = _line[index]
		_dress(_cards[index], unit, index == _first)
		_bars[index].max_value = maxi(unit.vitals().life, 1)
		_bars[index].value = unit.life
		_tallies[index].text = "%d / %d" % [unit.life, unit.vitals().life]
		_pools(index, unit)
		_names[index].text = unit.title()
		_mark(index, unit)
		_warn(_alerts[index], unit)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lays the row out again whenever the strip it stands in changes size.
func _ready() -> void:
	resized.connect(_lay.bind(false))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays the row out from the right edge: the leader full size, the rest small and dimmed to its
# left.
func _lay(animate: bool) -> void:
	if _slide != null:
		_slide.kill()
		_slide = null
	var along: float = 0.0
	for slot: int in range(_cards.size()):
		var index: int = posmod(_first + slot, _cards.size())
		var card: PanelContainer = _cards[index]
		var wide: float = 1.0 if slot == 0 else SMALL
		var place: Vector2 = Vector2(size.x - CARD_SIZE.x - along, 0.0)
		var shade: Color = Color.WHITE if slot == 0 else IDLE_TINT
		if animate and card.position.distance_to(place) > CARD_SIZE.x * WRAP_GAP:
			_wrap(card, place, wide, shade)
		elif animate:
			_slide_tween().tween_property(card, "position", place, SLIDE_TIME) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_slide_tween().tween_property(card, "scale", Vector2.ONE * wide, SLIDE_TIME) \
					.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			_slide_tween().tween_property(card, "modulate", shade, SLIDE_TIME)
		else:
			card.position = place
			card.scale = Vector2.ONE * wide
			card.modulate = shade
		along += CARD_SIZE.x * wide + GAP
	pass

# The shared parallel tween the row slides on, made fresh when the last one is spent.
func _slide_tween() -> Tween:
	if _slide == null or not _slide.is_valid():
		_slide = create_tween()
		_slide.set_parallel(true)
	return _slide

# A card that moved too far to slide: fades out, jumps to its place, and fades back.
func _wrap(card: PanelContainer, place: Vector2, wide: float, shade: Color) -> void:
	var hop: Tween = create_tween()
	hop.tween_property(card, "modulate:a", 0.0, SLIDE_TIME * 0.4)
	hop.tween_callback(func() -> void:
			card.position = place
			card.scale = Vector2.ONE * wide
			card.modulate = Color(shade, 0.0))
	hop.tween_property(card, "modulate:a", shade.a, SLIDE_TIME * 0.5)
	pass

# Dresses a card for where it stands and what it can be: on the sand while it leads the row,
# banded gold under the pointer and faintly gold when the action held can be aimed at it.
func _dress(card: PanelContainer, unit: Entity, lead: bool) -> void:
	var glow: EntityView.Glow = unit.view.glow()
	card.theme_type_variation = &"PlateAimed" if glow == EntityView.Glow.HOVER \
			else (&"PlateAimable" if glow == EntityView.Glow.LIT else &"Plate")
	Widgets.set_sand(card, lead)
	pass

# Repaints a card's pools: Power as discs and Essence as stars, the spent ones hollow, sharing
# their line, and its Guard as a plain number behind its dot; a fallen ally reads Unconscious
# in their place.
func _pools(index: int, unit: Entity) -> void:
	var whole: Vitals = unit.vitals()
	var up: bool = unit.alive()
	_share_pools(index, whole.power if up else 0, whole.essence if up else 0)
	_powers[index].show_count(whole.power if up else 0, unit.power)
	_essences[index].show_count(whole.essence if up else 0, unit.essence)
	_guards[index].text = str(unit.guard())
	_guards[index].tooltip_text = tr("%d Guard") % unit.guard()
	_guards[index].visible = up
	_shields[index].visible = up
	_fallen[index].visible = not up
	pass

# Splits a card's one line between its two pools: each has half of it, and whichever needs less
# than its half leaves the rest to the other, so a long pool is drawn as large as the line allows
# before it shrinks or turns into a figure.
func _share_pools(index: int, power: int, essence: int) -> void:
	var whole: float = LINES_ROOM - float(POOL_GAP)
	var half: float = whole * 0.5
	_powers[index].fit_wide = maxf(half, whole - minf(Pips.wide_of(essence), half))
	_essences[index].fit_wide = maxf(half, whole - minf(Pips.wide_of(power), half))
	pass

# Refills a card's two lines of marks: an icon for every element stack, and under it a chip for
# every Condition; none on a fallen ally.
func _mark(index: int, unit: Entity) -> void:
	Widgets.clear(_stacks[index])
	Widgets.clear(_chips[index])
	_stacks[index].hide()
	_chips[index].hide()
	if not unit.alive():
		return
	EntityView.mark_stacks(_stacks[index], unit)
	EntityView.mark_conditions(_chips[index], unit)
	pass

# Shows over a card which foes mean to strike that ally next, or hides the alert.
func _warn(alert: Label, unit: Entity) -> void:
	var names: PackedStringArray = []
	for foe: Entity in unit.threats:
		if is_instance_valid(foe) and foe.alive() and not names.has(foe.title()):
			names.append(foe.title())
	alert.text = tr("Targeted by %s") % ", ".join(names)
	alert.visible = unit.alive() and not names.is_empty()
	pass

# The alert standing on a card's top edge: a red band over a plain layer that fills the card, so
# the card's own layout never moves it.
func _alert_tab(card: PanelContainer) -> Label:
	var layer: Control = Control.new()
	layer.name = "Over"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(layer)
	var tab: Label = Widgets.text_in("", &"Alert")
	tab.name = "Alert"
	tab.visible = false
	tab.position = Vector2(-12.0, -ALERT_HIGH - 10.0)
	layer.add_child(tab)
	return tab

# Builds one card: the portrait, and beside it the name with the Guard and the Life, the Life
# bar, the pools and the two lines of marks, all in a frame that asks the card for no room, so the
# card keeps its size whatever they hold; and wires it as a target.
func _card(unit: Entity) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "Card%d" % (_cards.size() + 1)
	card.theme_type_variation = &"Plate"
	card.custom_minimum_size = CARD_SIZE
	card.size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.modulate = IDLE_TINT
	card.pivot_offset = CARD_SIZE
	card.mouse_entered.connect(func() -> void: pointed.emit(unit))
	card.gui_input.connect(func(event: InputEvent) -> void:
			var press: InputEventMouseButton = event as InputEventMouseButton
			if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(unit))
	var hold: Control = Control.new()
	hold.name = "Hold"
	hold.clip_contents = true
	hold.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_child(hold)
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override(&"separation", FACE_GAP)
	hold.add_child(row)
	var face: TextureRect = TextureRect.new()
	face.name = "Face"
	face.texture = unit.portrait_image()
	face.custom_minimum_size = Vector2.ONE * FACE_SIZE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.clip_contents = true
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.name = "Lines"
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.mouse_filter = Control.MOUSE_FILTER_PASS
	lines.add_theme_constant_override(&"separation", LINE_GAP)
	row.add_child(lines)
	lines.add_child(_head_line())
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "Vigour"
	bar.custom_minimum_size = Vector2(0.0, LIFE_HIGH)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	lines.add_child(bar)
	lines.add_child(_pool_line())
	_stacks.append(_mark_line("Stacks"))
	lines.add_child(_stacks.back())
	_chips.append(_mark_line("Chips"))
	lines.add_child(_chips.back())
	_bars.append(bar)
	_alerts.append(_alert_tab(card))
	return card

# The head of a card's lines: the name, which gives way first, then the Guard as a plain number
# behind a dot of its colour, then the Life left of the whole.
func _head_line() -> HBoxContainer:
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_theme_constant_override(&"separation", 8)
	var called: Label = Widgets.text_in("", &"Strong")
	called.name = "Called"
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(called)
	var shield: Badge = Badge.of(Palette.GUARD, GUARD_DOT)
	shield.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(shield)
	var guard: Label = Widgets.text_in("", &"Tally")
	guard.name = "Guard"
	guard.mouse_filter = Control.MOUSE_FILTER_PASS
	guard.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(guard)
	var tally: Label = Widgets.text_in("", &"Tally")
	tally.name = "Tally"
	tally.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tally)
	_names.append(called)
	_shields.append(shield)
	_guards.append(guard)
	_tallies.append(tally)
	return top

# A card's line of pools: Power in discs, Essence in stars, and the word a fallen ally reads in
# their place.
func _pool_line() -> HBoxContainer:
	var pools: HBoxContainer = HBoxContainer.new()
	pools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pools.add_theme_constant_override(&"separation", POOL_GAP)
	var power: Pips = Pips.new()
	power.name = "Power"
	power.tint = Palette.POWER
	power.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pools.add_child(power)
	var essence: Pips = Pips.new()
	essence.name = "Essence"
	essence.tint = Palette.ESSENCE
	essence.look = Pips.Look.STAR
	essence.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pools.add_child(essence)
	var fallen: Label = Widgets.text_in(tr("Unconscious"), &"Caption")
	fallen.name = "Fallen"
	fallen.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	fallen.uppercase = true
	fallen.visible = false
	pools.add_child(fallen)
	_powers.append(power)
	_essences.append(essence)
	_fallen.append(fallen)
	return pools

# One of a card's two lines of marks: kept to the lines' room, and hidden until it holds something.
func _mark_line(called: String) -> MarkLine:
	var line: MarkLine = MarkLine.new()
	line.name = called
	line.room = LINES_ROOM
	line.visible = false
	return line
