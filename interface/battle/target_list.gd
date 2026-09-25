class_name TargetList
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal hovered(unit: Entity, area: BattleArea)
signal picked(unit: Entity, area: BattleArea)

# -------------------------------------------------------------------------------------------------

const ENTRY_HIGH: float = 44.0
const FACING_BIAS: float = 2.0
const CURSOR_TINT: Color = Palette.GOLD
const PLAIN_TINT: Color = Color(0.9, 0.9, 0.94)

# -------------------------------------------------------------------------------------------------

@onready var list: VBoxContainer = %Roll
@onready var head: Label = %Head

var _battle: Battle = null
var _pips: Array[Button] = []
var _units: Array[Entity] = []
var _areas: Array[BattleArea] = []
var _cursor: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the list to a battle.
func setup(battle: Battle) -> void:
	_battle = battle
	pass

# Fills the list with everything a deed can reach, units or areas, and takes focus.
func offer(deed: Action) -> void:
	Widgets.clear(list)
	_pips.clear()
	_units.clear()
	_areas.clear()
	_cursor = 0
	visible = deed != null and _battle != null and _battle.controller.unit != null
	if not visible:
		return
	var actor: Entity = _battle.controller.unit
	var orders: Array[Order] = deed.targets(actor, _battle)
	var wants_units: bool = false
	for order: Order in orders:
		wants_units = wants_units or order.target != null
	head.text = "%s — choose a target" % deed.display_name
	if wants_units:
		_offer_units(orders)
	else:
		_offer_areas(orders)
	visible = not _pips.is_empty()
	if visible:
		_cursor = _nearest()
		_pips[_cursor].grab_focus()
	_paint()
	pass

# Walks the cursor along the list and aims at whatever it lands on.
func step(way: int) -> void:
	if _pips.is_empty():
		return
	var spot: int = _cursor
	for tries: int in range(_pips.size()):
		spot = posmod(spot + way, _pips.size())
		if not _pips[spot].disabled:
			break
	_cursor = spot
	_paint()
	_call_hover(_cursor)
	pass

# Commits the entry under the cursor.
func is_confirmed() -> bool:
	if _cursor < 0 or _cursor >= _pips.size() or _pips[_cursor].disabled:
		return false
	picked.emit(_at(_cursor), _area_at(_cursor))
	return true

# Whether the list is up and taking input.
func is_open() -> bool:
	return visible and not _pips.is_empty()

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one entry per unit the deed can reach.
func _offer_units(orders: Array[Order]) -> void:
	var seen: Array[Entity] = []
	for unit: Entity in _battle.side(Entity.Team.FOE):
		seen.append(unit)
	for unit: Entity in _battle.side(Entity.Team.ALLY):
		seen.append(unit)
	for unit: Entity in seen:
		var may: bool = false
		for order: Order in orders:
			may = may or order.target == unit
		if not may:
			continue
		_entry("%s   %d / %d" % [unit.title(), unit.life, unit.vitals().life],
				unit.area.display_name if unit.area != null else "", unit, null)
	pass

# Builds one entry per area the deed can reach.
func _offer_areas(orders: Array[Order]) -> void:
	for area: BattleArea in _battle.formation.areas():
		var may: bool = false
		for order: Order in orders:
			may = may or order.area == area
		if not may:
			continue
		var crowd: Array[Entity] = _battle.formation.within(area)
		_entry(area.display_name, "%d there" % crowd.size(), null, area)
	pass

# Builds one row of the list and wires its hover and its click.
func _entry(text: String, note: String, unit: Entity, area: BattleArea) -> void:
	var pip: Button = Button.new()
	pip.name = "Mark%d" % (_pips.size() + 1)
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = Vector2(0.0, ENTRY_HIGH)
	pip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pip.text = "%s%s" % [text, "     %s" % note if not note.is_empty() else ""]
	var spot: int = _pips.size()
	pip.pressed.connect(func() -> void:
			AudioManager.play_sound(&"pick")
			picked.emit(unit, area))
	pip.mouse_entered.connect(func() -> void:
			_cursor = spot
			_paint()
			hovered.emit(unit, area))
	pip.focus_entered.connect(func() -> void:
			_cursor = spot
			_paint()
			hovered.emit(unit, area))
	list.add_child(pip)
	_pips.append(pip)
	_units.append(unit)
	_areas.append(area)
	pass

# The entry to start on: the closest target, preferring the way the character faces.
func _nearest() -> int:
	var actor: Entity = _battle.controller.unit if _battle != null else null
	if actor == null:
		return 0
	var from: Vector3 = actor.global_position
	var way: Vector3 = -actor.global_basis.z
	var choice: int = 0
	var score: float = INF
	for index: int in range(_pips.size()):
		if _pips[index].disabled:
			continue
		var mark: Node3D = _areas[index]
		if _units[index] != null:
			mark = _units[index]
		if mark == null:
			continue
		var span: Vector3 = mark.global_position - from
		span.y = 0.0
		var reach: float = span.length()
		var aligned: float = span.normalized().dot(way) if reach > 0.01 else 1.0
		var worth: float = reach * (FACING_BIAS - aligned)
		if worth < score:
			score = worth
			choice = index
	return choice

# The unit an entry stands for, or null.
func _at(index: int) -> Entity:
	return _units[index] if index < _units.size() else null

# The area an entry stands for, or null.
func _area_at(index: int) -> BattleArea:
	return _areas[index] if index < _areas.size() else null

# Announces the hover for one entry, which lights the stage and leans the camera.
func _call_hover(index: int) -> void:
	hovered.emit(_at(index), _area_at(index))
	pass

# Tints the rows, marking which one the cursor is on.
func _paint() -> void:
	for index: int in range(_pips.size()):
		_pips[index].add_theme_color_override(&"font_color",
				CURSOR_TINT if index == _cursor else PLAIN_TINT)
	pass
