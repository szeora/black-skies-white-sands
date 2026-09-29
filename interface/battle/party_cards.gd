class_name PartyCards
extends Control

# The party along the bottom right: one portrait card per marcher, the watched ally's card leading
# at the right edge at full size and the rest smaller and dimmed to its left, sliding round when
# the watch moves on. A red alert over a card names every foe whose declared intent falls on that
# ally. A card is also a target: hovering it aims at that ally and clicking commits, which is how
# the mouse reaches the party.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(unit: Entity)
signal picked(unit: Entity)

# -------------------------------------------------------------------------------------------------

const CARD_SIZE: Vector2 = Vector2(300.0, 120.0)
const GAP: float = 10.0
const FACE_SIZE: float = 64.0
const SLIDE_TIME: float = 0.28
const WRAP_GAP: float = 1.5
const SMALL: float = 0.74
const BACK_TINT: Color = Palette.PANEL
const LEAD_EDGE: Color = Palette.GOLD
const ACTING_EDGE: Color = Color(1.0, 1.0, 1.0)
const LIT_EDGE: Color = Palette.PARTY
const IDLE_TINT: Color = Color(0.68, 0.68, 0.74, 0.75)
const BAR_BACK: Color = Color(0.2, 0.16, 0.26)
const BAR_FILL: Color = Color(0.86, 0.28, 0.30)
const NAME_SIZE: int = 18
const LINE_SIZE: int = 14
const ALERT_SIZE: int = 15
const ALERT_HIGH: float = 30.0
const ALERT_TINT: Color = Color(0.62, 0.1, 0.1, 0.94)
const ALERT_EDGE: Color = Color(1.0, 0.42, 0.36)

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _cards: Array[PanelContainer] = []
var _bars: Array[ProgressBar] = []
var _tallies: Array[Label] = []
var _spirits: Array[Label] = []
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
	_spirits.clear()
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
		_spirits[index].text = _spirit(unit)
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

# Puts the edge on a card: gold under the pointer or on the leader, blue when it can be aimed at,
# white on whoever is acting.
func _dress(card: PanelContainer, unit: Entity, lead: bool) -> void:
	var skin: StyleBoxFlat = card.get_theme_stylebox(&"panel") as StyleBoxFlat
	if skin == null:
		return
	var glow: EntityView.Glow = unit.view.glow()
	var acting: bool = _battle.cycle.current == unit
	var width: int = 3 if glow == EntityView.Glow.HOVER else (2 if lead or acting
			or glow == EntityView.Glow.LIT else 0)
	skin.set_border_width_all(width)
	if glow == EntityView.Glow.HOVER or (lead and glow == EntityView.Glow.NONE):
		skin.border_color = LEAD_EDGE
	elif glow == EntityView.Glow.LIT:
		skin.border_color = LIT_EDGE
	else:
		skin.border_color = ACTING_EDGE
	pass

# The pools line under a card's Life bar.
func _spirit(unit: Entity) -> String:
	if not unit.alive():
		return tr("Unconscious")
	var whole: Vitals = unit.vitals()
	return tr("%d / %d en  %d / %d pw  %d / %d es") % [unit.energy, whole.energy, unit.power,
			whole.power, unit.essence, whole.essence]

# Refills a card's marks: one chip per element stack, Condition and held Defiance.
func _mark(row: HBoxContainer, unit: Entity) -> void:
	Widgets.clear(row)
	if not unit.alive():
		return
	for key: StringName in unit.stacks:
		var kind: Element = Element.of(key)
		row.add_child(EntityView.chip("%s %d" % [kind.display_name, unit.stacks[key]], kind.tint,
				kind.blurb))
	for one: Condition in unit.worn():
		row.add_child(EntityView.chip(one.display_name, one.tint, one.blurb))
	if unit.held != null:
		row.add_child(EntityView.chip(tr("Defiant"), Palette.GOLD,
				tr("Holds %s ready") % unit.held.display_name))
	pass

# Shows over a card which foes mean to strike that ally next, or hides the alert.
func _warn(alert: Label, unit: Entity) -> void:
	var names: PackedStringArray = []
	for foe: Entity in unit.threats:
		if is_instance_valid(foe) and foe.alive() and not names.has(foe.title()):
			names.append(foe.title())
	alert.text = tr("!  Targeted by %s") % ", ".join(names)
	alert.get_parent().visible = unit.alive() and not names.is_empty()
	pass

# The alert standing on a card's top edge: a red tab over a plain layer that fills the card, so
# the card's own layout never moves it.
func _alert_tab(card: PanelContainer) -> Label:
	var layer: Control = Control.new()
	layer.name = "Over"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(layer)
	var tab: PanelContainer = PanelContainer.new()
	tab.name = "Alert"
	tab.visible = false
	tab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab.position = Vector2(0.0, -ALERT_HIGH - 14.0)
	var skin: StyleBoxFlat = _skin(ALERT_TINT)
	skin.border_color = ALERT_EDGE
	skin.set_border_width_all(1)
	skin.set_content_margin_all(4.0)
	skin.content_margin_left = 8.0
	skin.content_margin_right = 8.0
	tab.add_theme_stylebox_override(&"panel", skin)
	layer.add_child(tab)
	var words: Label = Label.new()
	words.add_theme_font_size_override(&"font_size", ALERT_SIZE)
	words.add_theme_color_override(&"font_color", Color.WHITE)
	tab.add_child(words)
	return words

# Builds one card: portrait, name, Life bar, pools and marks, and wires it as a target.
func _card(unit: Entity) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "Card%d" % (_cards.size() + 1)
	card.custom_minimum_size = CARD_SIZE
	card.size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.modulate = IDLE_TINT
	card.pivot_offset = CARD_SIZE
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = BACK_TINT
	skin.set_corner_radius_all(4)
	skin.set_content_margin_all(10.0)
	card.add_theme_stylebox_override(&"panel", skin)
	card.mouse_entered.connect(func() -> void: pointed.emit(unit))
	card.gui_input.connect(func(event: InputEvent) -> void:
			var press: InputEventMouseButton = event as InputEventMouseButton
			if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(unit))
	var row: HBoxContainer = HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_theme_constant_override(&"separation", 10)
	card.add_child(row)
	var face: TextureRect = TextureRect.new()
	face.name = "Face"
	face.texture = unit.portrait_image()
	face.custom_minimum_size = Vector2.ONE * FACE_SIZE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.mouse_filter = Control.MOUSE_FILTER_PASS
	lines.add_theme_constant_override(&"separation", 4)
	row.add_child(lines)
	var called: Label = Label.new()
	called.name = "Called"
	called.add_theme_font_size_override(&"font_size", NAME_SIZE)
	lines.add_child(called)
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "Vigour"
	bar.custom_minimum_size = Vector2(0.0, 16.0)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_theme_stylebox_override(&"background", _skin(BAR_BACK))
	bar.add_theme_stylebox_override(&"fill", _skin(BAR_FILL))
	lines.add_child(bar)
	var tally: Label = Label.new()
	tally.name = "Tally"
	tally.set_anchors_preset(Control.PRESET_FULL_RECT)
	tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tally.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tally.add_theme_font_size_override(&"font_size", 12)
	bar.add_child(tally)
	var spirit: Label = Label.new()
	spirit.name = "Spirit"
	spirit.add_theme_font_size_override(&"font_size", LINE_SIZE)
	lines.add_child(spirit)
	var marks: HBoxContainer = HBoxContainer.new()
	marks.name = "Marks"
	marks.mouse_filter = Control.MOUSE_FILTER_PASS
	marks.add_theme_constant_override(&"separation", 2)
	lines.add_child(marks)
	_bars.append(bar)
	_tallies.append(tally)
	_spirits.append(spirit)
	_names.append(called)
	_marks.append(marks)
	_alerts.append(_alert_tab(card))
	return card

# A small rounded fill in one colour, for a card's Life bar.
func _skin(tint: Color) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = tint
	made.set_corner_radius_all(2)
	return made
