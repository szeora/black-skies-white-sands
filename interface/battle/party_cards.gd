class_name PartyCards
extends Control

# The party along the bottom right: one portrait card per marcher, the watched ally's card leading
# at the right edge at full size and turned over onto the sand, the rest smaller and dimmed to its
# left, sliding round when the watch moves on. Each reads its Life, its Power as discs and its
# Essence as stars (spent ones hollow), its Guard and its marks; the discs and stars the action
# looked at would spend flash on the acting ally's card (preview_cost()). A red alert over a card
# names every foe whose declared intent falls on that ally. A card is also a target: banded
# faintly in the aim's gold when the action held can be aimed at it and fully under the pointer;
# hovering it aims at that ally and clicking commits, which is how the mouse reaches the party.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(unit: Entity)
signal picked(unit: Entity)

# -------------------------------------------------------------------------------------------------

const CARD_SIZE: Vector2 = Vector2(320.0, 120.0)
const GAP: float = 8.0
const FACE_SIZE: float = 72.0
const LIFE_HIGH: float = 8.0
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
var _names: Array[Label] = []
var _marks: Array[HBoxContainer] = []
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
	_names.clear()
	_marks.clear()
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
		_mark(_marks[index], unit)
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

# Repaints a card's pools: Power as discs and Essence as stars, the spent ones hollow, and its
# Guard; a fallen ally reads Unconscious instead.
func _pools(index: int, unit: Entity) -> void:
	var whole: Vitals = unit.vitals()
	var up: bool = unit.alive()
	_powers[index].show_count(whole.power if up else 0, unit.power)
	_essences[index].show_count(whole.essence if up else 0, unit.essence)
	_guards[index].text = tr("%d Guard") % unit.guard() if up else tr("Unconscious")
	pass

# Refills a card's marks: an icon for every element stack and a chip for every Condition.
func _mark(row: HBoxContainer, unit: Entity) -> void:
	Widgets.clear(row)
	if not unit.alive():
		return
	EntityView.mark_all(row, unit)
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

# Builds one card: portrait, name and Life, the Life bar, the pools and the marks, and wires it as
# a target.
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
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override(&"separation", 12)
	card.add_child(row)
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
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.mouse_filter = Control.MOUSE_FILTER_PASS
	lines.add_theme_constant_override(&"separation", 6)
	row.add_child(lines)
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(top)
	var called: Label = Widgets.text_in("", &"Strong")
	called.name = "Called"
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(called)
	var tally: Label = Widgets.text_in("", &"Tally")
	tally.name = "Tally"
	tally.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tally)
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "Vigour"
	bar.custom_minimum_size = Vector2(0.0, LIFE_HIGH)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	lines.add_child(bar)
	var pools: HBoxContainer = HBoxContainer.new()
	pools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pools.add_theme_constant_override(&"separation", 12)
	lines.add_child(pools)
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
	var foot: HBoxContainer = HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_PASS
	foot.add_theme_constant_override(&"separation", 8)
	lines.add_child(foot)
	var shield: Badge = Badge.of(Palette.GUARD, 10.0)
	shield.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(shield)
	var guard: Label = Widgets.text_in("", &"Caption")
	guard.name = "Guard"
	guard.uppercase = true
	foot.add_child(guard)
	var marks: HBoxContainer = HBoxContainer.new()
	marks.name = "Marks"
	marks.mouse_filter = Control.MOUSE_FILTER_PASS
	marks.add_theme_constant_override(&"separation", 2)
	foot.add_child(marks)
	_bars.append(bar)
	_tallies.append(tally)
	_powers.append(power)
	_essences.append(essence)
	_guards.append(guard)
	_names.append(called)
	_marks.append(marks)
	_alerts.append(_alert_tab(card))
	return card
