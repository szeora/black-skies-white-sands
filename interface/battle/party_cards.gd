class_name PartyCards
extends Control

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CARD_SIZE: Vector2 = Vector2(300.0, 112.0)
const GAP: float = 10.0
const FACE_SIZE: float = 64.0
const SLIDE_TIME: float = 0.28
const WRAP_GAP: float = 1.5
const SMALL: float = 0.74
const BACK_TINT: Color = Palette.PANEL
const EDGE_TINT: Color = Palette.GOLD
const ACTING_TINT: Color = Color(1.0, 1.0, 1.0)
const IDLE_TINT: Color = Color(0.68, 0.68, 0.74, 0.75)
const NAME_SIZE: int = 18
const LINE_SIZE: int = 14

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _cards: Array[PanelContainer] = []
var _bars: Array[ProgressBar] = []
var _tallies: Array[Label] = []
var _spirits: Array[Label] = []
var _names: Array[Label] = []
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
	_line.clear()
	if _battle == null:
		return
	for unit: Entity in _battle.side(Entity.Team.ALLY):
		if unit.character == null:
			continue
		var card: PanelContainer = _card(unit)
		add_child(card)
		_cards.append(card)
		_line.append(unit)
	_first = 0
	_lay(false)
	refresh()
	pass

# Reorders the row so the watched ally leads it.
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

# Where a unit's card sits in the row.
func slot_of(unit: Entity) -> int:
	var index: int = _line.find(unit)
	return posmod(index - _first, _line.size()) if index >= 0 else -1

# Repaints every card's Life, pools and state without rebuilding them.
func refresh() -> void:
	for index: int in range(_cards.size()):
		_dress(_cards[index], posmod(index - _first, maxi(_cards.size(), 1)) == 0,
				_line[index] == _battle.cycle.current)
		var unit: Entity = _line[index]
		_bars[index].max_value = maxi(unit.vitals().life, 1)
		_bars[index].value = unit.life
		_tallies[index].text = "%d / %d" % [unit.life, unit.vitals().life]
		_spirits[index].text = _spirit(unit)
		_names[index].text = unit.title()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays the row out: the leader full size, the rest small and dimmed behind it.
func _lay(animate: bool) -> void:
	if _slide != null:
		_slide.kill()
		_slide = null
	var along: float = 0.0
	for slot: int in range(_cards.size()):
		var index: int = posmod(_first + slot, _cards.size())
		var card: PanelContainer = _cards[index]
		var wide: float = 1.0 if slot == 0 else SMALL
		var place: Vector2 = Vector2(along, 0.0)
		var shade: Color = Color.WHITE if slot == 0 else IDLE_TINT
		_dress(card, slot == 0, _line[index] == _battle.cycle.current)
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

# Puts the gold edge on the leading card and the white one on whoever is acting.
func _dress(card: PanelContainer, lead: bool, acting: bool) -> void:
	var skin: StyleBoxFlat = card.get_theme_stylebox(&"panel") as StyleBoxFlat
	if skin == null:
		return
	skin.set_border_width_all(2 if lead or acting else 0)
	skin.border_color = EDGE_TINT if lead else ACTING_TINT
	pass

# The pools line under a card, showing only the pools that Character actually has.
func _spirit(unit: Entity) -> String:
	var whole: Vitals = unit.vitals()
	var marks: PackedStringArray = ["%d / %d en" % [unit.energy, whole.energy]]
	if whole.power > 0:
		marks.append("%d / %d pw" % [unit.power, whole.power])
	if whole.essence > 0:
		marks.append("%d / %d es" % [unit.essence, whole.essence])
	if unit.guard() > 0:
		marks.append("%d gd" % unit.guard())
	if not unit.alive():
		return "Unconscious"
	return "  ".join(marks)

# Builds one card: portrait, name, Life bar and pools.
func _card(unit: Entity) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "Card%d" % (_cards.size() + 1)
	card.custom_minimum_size = CARD_SIZE
	card.size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.modulate = IDLE_TINT
	card.pivot_offset = Vector2(0.0, CARD_SIZE.y)
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = BACK_TINT
	skin.set_corner_radius_all(4)
	skin.set_content_margin_all(10.0)
	card.add_theme_stylebox_override(&"panel", skin)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	card.add_child(row)
	var face: TextureRect = TextureRect.new()
	face.texture = unit.portrait_image()
	face.custom_minimum_size = Vector2.ONE * FACE_SIZE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(face)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	bar.add_theme_stylebox_override(&"background", _skin(Color(0.2, 0.16, 0.26)))
	bar.add_theme_stylebox_override(&"fill", _skin(Color(0.86, 0.28, 0.30)))
	lines.add_child(bar)
	var tally: Label = Label.new()
	tally.name = "Tally"
	tally.set_anchors_preset(Control.PRESET_FULL_RECT)
	tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tally.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	tally.add_theme_font_size_override(&"font_size", 12)
	tally.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(tally)
	var spirit: Label = Label.new()
	spirit.name = "Spirit"
	spirit.add_theme_font_size_override(&"font_size", LINE_SIZE)
	lines.add_child(spirit)
	_bars.append(bar)
	_tallies.append(tally)
	_spirits.append(spirit)
	_names.append(called)
	return card

# A small rounded fill in one colour, for a card's inner plates.
func _skin(tint: Color) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = tint
	made.set_corner_radius_all(2)
	return made
