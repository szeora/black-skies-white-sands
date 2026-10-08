class_name PartyCards
extends Control

# The party along the bottom right: one portrait card per marcher, the watched ally's card leading
# at the right edge at full size and turned over onto the sand, the rest smaller and dimmed to its
# left, sliding round when the watch moves on. Each reads, beside its portrait, its name and then
# its four pools, a line each from the top (Roberto, October 2026; PoolLine): Life as a bar, Guard
# in shields, Power in discs and Essence in stars (spent ones hollow), each with what is left of
# its whole as a figure at its right. The discs and stars the action looked at would spend flash
# on the acting ally's card (preview_cost()). Beside the name, in the red of an enemy's intent,
# stand the names of every foe whose declared intent falls on that ally. A card is also a target:
# banded faintly in the aim's gold when the action held can be aimed at it and fully under the
# pointer; hovering it aims at that ally and clicking commits, which is how the mouse reaches the
# party.
#
# **The portrait breaks the plate** (the drawn layer's "figure breaks the plate"): it stands at
# the card's left on a hard slab of its own and rises out of the card's top edge (`FACE_RISE`),
# as the model stands out of the Party page's panel, so a card is a figure and a plate, not a box
# with a picture in it.
#
# What the ally carries stands over the card, not in it: a line of its element stacks on the
# card's top edge and a line of its Conditions on that (`_shelf()`), beside the portrait.
#
# A card never changes size (Roberto, October 2026: the menus keep fixed sizes): what it holds
# stands in a frame of its own that asks the card for nothing, every line keeps to `LINES_ROOM`
# and is as high as a shape whatever it holds, the names beside the name give way before the
# name does, and the two lines of marks shrink, shorten and at last count what they cannot show
# (MarkLine).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(unit: Entity)
signal picked(unit: Entity)

# -------------------------------------------------------------------------------------------------

const CARD_SIZE: Vector2 = Vector2(320.0, 120.0)
const GAP: float = 8.0
const FACE_SIZE: float = 72.0
const FACE_RISE: float = 16.0
const FACE_GAP: int = 12
const LINES_ROOM: float = 212.0
const LINE_GAP: int = 2
const HEAD_GAP: int = 8
const SHELF_GAP: float = 4.0
const POOLS: Array[Vitals.Pool] = [Vitals.Pool.LIFE, Vitals.Pool.GUARD, Vitals.Pool.POWER,
		Vitals.Pool.ESSENCE]
const SLIDE_TIME: float = 0.25
const WRAP_GAP: float = 1.5
const SMALL: float = 0.75
const IDLE_TINT: Color = Color(0.84, 0.84, 0.88, 0.8)

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _cards: Array[PanelContainer] = []
var _pools: Array[Dictionary] = []
var _fallen: Array[Label] = []
var _names: Array[Label] = []
var _shelves: Array[VBoxContainer] = []
var _faces: Array[PanelContainer] = []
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
	_pools.clear()
	_fallen.clear()
	_names.clear()
	_shelves.clear()
	_faces.clear()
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
		pool_line(index, Vitals.Pool.POWER).show_spending(power if mine else 0)
		pool_line(index, Vitals.Pool.ESSENCE).show_spending(essence if mine else 0)
	pass

# One pool's line on the card of the ally standing so far along the row.
func pool_line(index: int, pool: Vitals.Pool) -> PoolLine:
	return _pools[index][pool]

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
		_dress(index, unit, index == _first)
		_fill_pools(index, unit)
		_names[index].text = unit.title()
		_mark(index, unit)
		_warn(index, unit)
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
# banded gold under the pointer and faintly gold when the action held can be aimed at it; and
# keeps the portrait rising out of its top edge and the marks standing on it, whatever room that
# plate keeps inside itself.
func _dress(index: int, unit: Entity, lead: bool) -> void:
	var card: PanelContainer = _cards[index]
	var glow: EntityView.Glow = unit.view.glow()
	card.theme_type_variation = &"PlateAimed" if glow == EntityView.Glow.HOVER \
			else (&"PlateAimable" if glow == EntityView.Glow.LIT else &"Plate")
	Widgets.set_sand(card, lead)
	var plate: StyleBox = card.get_theme_stylebox(&"panel")
	var above: float = plate.get_margin(SIDE_TOP)
	var shelf: VBoxContainer = _shelves[index]
	shelf.offset_left = FACE_SIZE + float(FACE_GAP)
	shelf.offset_right = plate.get_margin(SIDE_RIGHT)
	shelf.offset_bottom = -above - SHELF_GAP
	var face: PanelContainer = _faces[index]
	face.position = Vector2(0.0, -above - FACE_RISE)
	face.size = Vector2(FACE_SIZE, FACE_SIZE + above + FACE_RISE)
	pass

# Repaints a card's four pools, each on its line with what is left of its whole; a fallen ally
# reads Unconscious in the place of all but their Life.
func _fill_pools(index: int, unit: Entity) -> void:
	var whole: Vitals = unit.vitals()
	var up: bool = unit.alive()
	var held: Dictionary[Vitals.Pool, Vector2i] = {
		Vitals.Pool.LIFE: Vector2i(whole.life, unit.life),
		Vitals.Pool.GUARD: Vector2i(unit.guard_whole(), unit.guard),
		Vitals.Pool.POWER: Vector2i(whole.power, unit.power),
		Vitals.Pool.ESSENCE: Vector2i(whole.essence, unit.essence),
	}
	for pool: Vitals.Pool in POOLS:
		var line: PoolLine = pool_line(index, pool)
		line.show_count(held[pool].x, held[pool].y)
		line.visible = up or pool == Vitals.Pool.LIFE
	_fallen[index].visible = not up
	pass

# Refills the two lines of marks over a card: an icon for every element stack on its top edge,
# and over that a chip for every Condition; none over a fallen ally.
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

# Names beside an ally's name the foes that mean to strike them next, in no more room than the
# name leaves them (the whole list is their tooltip), or hides them.
func _warn(index: int, unit: Entity) -> void:
	var alert: Label = _alerts[index]
	var names: PackedStringArray = []
	for foe: Entity in unit.threats:
		if is_instance_valid(foe) and foe.alive() and not names.has(foe.title()):
			names.append(foe.title())
	alert.text = ", ".join(names)
	alert.tooltip_text = tr("Targeted by %s") % alert.text
	alert.visible = unit.alive() and not names.is_empty()
	var called: Label = _names[index]
	var named: float = called.get_theme_font(&"font").get_string_size(called.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, called.get_theme_font_size(&"font_size")).x
	var wanted: float = alert.get_theme_font(&"font").get_string_size(alert.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, alert.get_theme_font_size(&"font_size")).x
	alert.custom_minimum_size.x = ceilf(minf(wanted, maxf(LINES_ROOM - named - float(HEAD_GAP),
			0.0)))
	pass

# What stands over a card, on a plain layer that fills the card so the card's own layout never
# moves it: the portrait, on a slab of its own, rising out of the card's top edge; and beside
# it the two lines of marks, the element stacks on the card's top edge and the Conditions over
# them, growing upward from it.
func _shelf(card: PanelContainer, unit: Entity) -> void:
	var layer: Control = Control.new()
	layer.name = "Over"
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(layer)
	var bust: PanelContainer = PanelContainer.new()
	bust.name = "Bust"
	bust.theme_type_variation = &"Bust"
	bust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(bust)
	var face: TextureRect = TextureRect.new()
	face.name = "Face"
	face.texture = unit.portrait_image()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.clip_contents = true
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bust.add_child(face)
	_faces.append(bust)
	var shelf: VBoxContainer = VBoxContainer.new()
	shelf.name = "Shelf"
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shelf.alignment = BoxContainer.ALIGNMENT_END
	shelf.add_theme_constant_override(&"separation", LINE_GAP)
	shelf.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shelf.grow_vertical = Control.GROW_DIRECTION_BEGIN
	layer.add_child(shelf)
	_shelves.append(shelf)
	_chips.append(_mark_line("Chips"))
	shelf.add_child(_chips.back())
	_stacks.append(_mark_line("Stacks"))
	shelf.add_child(_stacks.back())
	pass

# Builds one card: room for the portrait, and beside it the name and the four pools, a line
# each, all in a frame that asks the card for no room, so the card keeps its size whatever they
# hold; over it the portrait and the two lines of marks; and wires it as a target.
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
	var seat: Control = Control.new()
	seat.name = "Seat"
	seat.custom_minimum_size = Vector2.ONE * FACE_SIZE
	seat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(seat)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.name = "Lines"
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.mouse_filter = Control.MOUSE_FILTER_PASS
	lines.add_theme_constant_override(&"separation", LINE_GAP)
	row.add_child(lines)
	lines.add_child(_head_line())
	var held: Dictionary[Vitals.Pool, PoolLine] = {}
	for pool: Vitals.Pool in POOLS:
		held[pool] = PoolLine.of(pool)
		lines.add_child(held[pool])
	_pools.append(held)
	var fallen: Label = Widgets.text_in(tr("Unconscious"), &"Caption")
	fallen.name = "Fallen"
	fallen.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	fallen.uppercase = true
	fallen.visible = false
	lines.add_child(fallen)
	_fallen.append(fallen)
	_shelf(card, unit)
	return card

# The head of a card's lines: the name, and beside it, in red, the names of whoever means to
# strike its bearer, which give way before the name does.
func _head_line() -> HBoxContainer:
	var top: HBoxContainer = HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	top.add_theme_constant_override(&"separation", HEAD_GAP)
	var called: Label = Widgets.text_in("", &"Strong")
	called.name = "Called"
	called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top.add_child(called)
	var alert: Label = Widgets.text_in("", &"Threat")
	alert.name = "Alert"
	alert.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	alert.mouse_filter = Control.MOUSE_FILTER_PASS
	alert.clip_text = true
	alert.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	alert.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	alert.visible = false
	top.add_child(alert)
	_names.append(called)
	_alerts.append(alert)
	return top

# One of the two lines of marks over a card: kept to the card's width beside the portrait, and
# hidden until it holds something.
func _mark_line(called: String) -> MarkLine:
	var line: MarkLine = MarkLine.new()
	line.name = called
	line.room = LINES_ROOM + float(FACE_GAP)
	line.visible = false
	return line
