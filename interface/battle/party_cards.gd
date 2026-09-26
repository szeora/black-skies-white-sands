class_name PartyCards
extends HBoxContainer

# The party along the bottom right, as the combat interface mockup lays it out: one black card
# per marcher, the Dreamer at the far right, each reading its name, its Life and its three pools,
# and the one acting in orange. A card is also a target: hovering it aims at that ally and
# clicking commits, which is how the mouse reaches the party.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal pointed(unit: Entity)
signal picked(unit: Entity)

# -------------------------------------------------------------------------------------------------

const CARD_SIZE: Vector2 = Vector2(300.0, 84.0)
const IDLE_TINT: Color = Palette.PLATE
const ACTING_TINT: Color = Palette.ACTING
const WATCH_EDGE: Color = Palette.GOLD
const DOWN_TINT: Color = Color(0.55, 0.55, 0.6)
const NAME_SIZE: int = 18
const LINE_SIZE: int = 17

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _line: Array[Entity] = []
var _cards: Array[PanelContainer] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the cards to a battle and builds one per marcher.
func setup(battle: Battle) -> void:
	_battle = battle
	rebuild()
	pass

# Rebuilds every card, the Dreamer at the right and the rest to its left in roster order.
func rebuild() -> void:
	Widgets.clear(self)
	_line.clear()
	_cards.clear()
	if _battle == null:
		return
	var roll: Array[Entity] = _battle.formation.line_of(Entity.Team.ALLY)
	roll.reverse()
	for unit: Entity in roll:
		var card: PanelContainer = _card(unit)
		add_child(card)
		_cards.append(card)
		_line.append(unit)
	refresh()
	pass

# The card standing for one ally, or null.
func card_of(unit: Entity) -> PanelContainer:
	var index: int = _line.find(unit)
	return _cards[index] if index >= 0 else null

# Repaints every card's lines and colours without rebuilding them.
func refresh() -> void:
	for index: int in range(_cards.size()):
		var unit: Entity = _line[index]
		var card: PanelContainer = _cards[index]
		var whole: Vitals = unit.vitals()
		(card.find_child("Called", true, false) as Label).text = unit.title()
		(card.find_child("Life", true, false) as Label).text = "Life: %d/%d" % [unit.life,
				whole.life] if unit.alive() else "Unconscious"
		(card.find_child("Pools", true, false) as Label).text = \
				"Energy: %d/%d | Power: %d/%d | Essence: %d/%d" % [unit.energy, whole.energy,
				unit.power, whole.power, unit.essence, whole.essence]
		var marks: HBoxContainer = card.find_child("Marks", true, false) as HBoxContainer
		Widgets.clear(marks)
		for key: StringName in unit.stacks:
			var kind: Element = Element.of(key)
			marks.add_child(Entity.chip("%s %d" % [kind.display_name, unit.stacks[key]],
					kind.tint, kind.blurb))
		for one: Condition in unit.worn():
			marks.add_child(Entity.chip(one.display_name, one.tint, one.blurb))
		if unit.held != null:
			marks.add_child(Entity.chip("Defiant", Palette.GOLD,
					"Holds %s ready" % unit.held.display_name))
		var skin: StyleBoxFlat = card.get_theme_stylebox(&"panel") as StyleBoxFlat
		var acting: bool = _battle.cycle.current == unit
		skin.bg_color = ACTING_TINT if acting else IDLE_TINT
		var glow: Entity.Glow = unit.glow()
		var watched: bool = _battle.watched == unit and not _battle.acting()
		skin.set_border_width_all(3 if glow == Entity.Glow.HOVER or watched
				else (1 if glow == Entity.Glow.LIT else 0))
		skin.border_color = WATCH_EDGE
		card.modulate = Color.WHITE if unit.alive() else DOWN_TINT
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one card: name, Life, pools, and a row for what the ally carries.
func _card(unit: Entity) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.name = "Card%d" % (_cards.size() + 1)
	card.custom_minimum_size = CARD_SIZE
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var skin: StyleBoxFlat = StyleBoxFlat.new()
	skin.bg_color = IDLE_TINT
	skin.set_content_margin_all(6.0)
	card.add_theme_stylebox_override(&"panel", skin)
	card.mouse_entered.connect(func() -> void: pointed.emit(unit))
	card.gui_input.connect(func(event: InputEvent) -> void:
			var press: InputEventMouseButton = event as InputEventMouseButton
			if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
				picked.emit(unit))
	var lines: VBoxContainer = VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_theme_constant_override(&"separation", 0)
	card.add_child(lines)
	for called: String in ["Called", "Life", "Pools"]:
		var line: Label = Label.new()
		line.name = called
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_theme_font_size_override(&"font_size", NAME_SIZE if called == "Called"
				else LINE_SIZE)
		line.add_theme_color_override(&"font_color", Color.WHITE)
		lines.add_child(line)
	var marks: HBoxContainer = HBoxContainer.new()
	marks.name = "Marks"
	marks.alignment = BoxContainer.ALIGNMENT_CENTER
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.add_theme_constant_override(&"separation", 3)
	lines.add_child(marks)
	return card
