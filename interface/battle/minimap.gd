class_name BattleMinimap
extends Control

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal hovered(unit: Entity, area: BattleArea)
signal picked(unit: Entity, area: BattleArea)

# -------------------------------------------------------------------------------------------------

const BACK_TINT: Color = Palette.PANEL
const PLATE_TINT: Color = Color(0.24, 0.20, 0.32, 0.9)
const LINE_TINT: Color = Color(0.98, 0.97, 0.94, 0.8)
const LIT_TINT: Color = Color(1.0, 0.84, 0.40, 0.35)
const HOVER_TINT: Color = Color(1.0, 0.84, 0.40, 0.7)
const NOW_TINT: Color = Color(1.0, 1.0, 1.0)
const WATCH_TINT: Color = Palette.GOLD
const LIFE_TINT: Color = Color(0.86, 0.28, 0.30)
const ALLY_TINT: Color = Color(0.34, 0.46, 0.72, 0.35)
const FOE_TINT: Color = Color(0.68, 0.28, 0.30, 0.35)
const THREAT_TINT: Color = Color(1.0, 0.36, 0.30, 0.85)
const AID_TINT: Color = Color(0.98, 0.97, 0.94, 0.45)
const MARGIN: float = 10.0
const LINE_WIDTH: float = 2.0
const DOT_SIZE: float = 5.0
const RING_GAP: float = 3.5
const RING_WIDTH: float = 2.5
const HEAD_SIZE: float = 6.0

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _unit: Entity = null
var _area: BattleArea = null

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the mini-map to a battle.
func setup(battle: Battle) -> void:
	_battle = battle
	pass

# Where a world point falls on the mini-map.
func to_pixels(point: Vector3) -> Vector2:
	return _spot(point)

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts with nothing hovered.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	pass

# Redraws every frame while it is on screen, since units and hazards move under it constantly.
func _process(_delta: float) -> void:
	if _battle == null or not is_visible_in_tree():
		return
	queue_redraw()
	pass

# Hovering aims at whatever is under the mouse; clicking commits it.
func _gui_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion != null:
		_look(motion.position)
	var press: InputEventMouseButton = event as InputEventMouseButton
	if press != null and press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
		_look(press.position)
		picked.emit(_unit, _area)
		accept_event()
	pass

# Drops the hover when the mouse leaves the mini-map altogether.
func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and (_unit != null or _area != null):
		_unit = null
		_area = null
		hovered.emit(null, null)
	pass

# Paints the areas, an arrow from every foe to what it means to strike next, then a dot and a
# Life ring for every unit standing on them.
func _draw() -> void:
	if _battle == null:
		return
	draw_rect(Rect2(Vector2.ZERO, size), BACK_TINT)
	for area: BattleArea in _battle.formation.areas():
		var plate: Rect2 = _plate(area)
		draw_rect(plate, _shade(area))
		draw_rect(plate, THREAT_TINT if not area.threat.is_empty() else LINE_TINT, false,
				LINE_WIDTH)
	for unit: Entity in _battle.units():
		if unit.area != null and unit.declared != null and unit.declared.standing():
			_arrow(unit, unit.declared)
	var now: Entity = _battle.cycle.current
	for unit: Entity in _battle.units():
		if unit.area == null:
			continue
		var at: Vector2 = _spot(unit.global_position)
		var dot: float = DOT_SIZE * unit.stature()
		draw_circle(at, dot, unit.tint())
		var share: float = clampf(float(unit.life) / float(maxi(unit.vitals().life, 1)), 0.0, 1.0)
		draw_arc(at, dot + RING_GAP, -PI * 0.5, -PI * 0.5 + TAU * share, 24, LIFE_TINT, RING_WIDTH)
		if unit == _battle.controller.aimed or unit.glow() == BattleArea.Highlight.HOVER:
			draw_arc(at, dot + RING_GAP * 2.0, 0.0, TAU, 20, HOVER_TINT, RING_WIDTH)
		elif unit == now or unit == _battle.watched:
			draw_arc(at, dot + RING_GAP * 2.0, 0.0, TAU, 20,
					NOW_TINT if unit == now else WATCH_TINT, LINE_WIDTH)
		elif unit.threatened:
			draw_arc(at, dot + RING_GAP * 2.0, 0.0, TAU, 20, THREAT_TINT, LINE_WIDTH)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Works out what a point is over — a unit first, then an area — and announces a change.
func _look(at: Vector2) -> void:
	var found: Entity = null
	var under: BattleArea = null
	for unit: Entity in _battle.units():
		if unit.area == null:
			continue
		var reach: float = DOT_SIZE * unit.stature() + RING_GAP * 2.0
		if _spot(unit.global_position).distance_to(at) <= reach:
			found = unit
	for area: BattleArea in _battle.formation.areas():
		if _plate(area).has_point(at):
			under = area
	if found != null:
		under = found.area
	if found == _unit and under == _area:
		return
	_unit = found
	_area = under
	hovered.emit(_unit, _area)
	pass

# A line from a foe to the unit or the middle of the area it declared, ending in a head: red
# for harm, pale for anything else.
func _arrow(unit: Entity, aim: Intent) -> void:
	var from: Vector2 = _spot(unit.global_position)
	var to: Vector2 = _spot(aim.target.global_position if aim.target != null
			else aim.area.global_position)
	var way: Vector2 = to - from
	if way.length() <= HEAD_SIZE * 2.0:
		return
	var tip: Vector2 = to - way.normalized() * (DOT_SIZE + RING_GAP * 2.0)
	from += way.normalized() * DOT_SIZE * unit.stature()
	var shade: Color = THREAT_TINT if aim.harmful() else AID_TINT
	draw_line(from, tip, shade, LINE_WIDTH)
	var back: Vector2 = -way.normalized() * HEAD_SIZE
	draw_colored_polygon(PackedVector2Array([tip, tip + back.rotated(0.5),
			tip + back.rotated(-0.5)]), shade)
	pass

# An area's fill: its side, blended with any hazard and with whatever is lit or hovered.
func _shade(area: BattleArea) -> Color:
	var shade: Color = PLATE_TINT.blend(ALLY_TINT if area.camp == BattleArea.Team.ALLY else FOE_TINT)
	if area.hazard != null:
		shade = shade.blend(area.hazard.tint)
	if _battle.controller.spot == area:
		shade = shade.blend(HOVER_TINT)
	elif area.glow() != BattleArea.Highlight.NONE:
		shade = shade.blend(LIT_TINT)
	return shade

# The rectangle an area draws in, with the court turned upright.
func _plate(area: BattleArea) -> Rect2:
	var span: Vector2 = _scale()
	var middle: Vector2 = _spot(area.global_position)
	var paint: Vector2 = Vector2(area.size.y * span.x, area.size.x * span.y)
	return Rect2(middle - paint * 0.5, paint)

# Where a world point falls on the mini-map, with the party at the bottom.
func _spot(point: Vector3) -> Vector2:
	var here: Vector3 = _battle.formation.to_local(point)
	var span: Vector2 = _scale()
	return Vector2(size.x * 0.5 + here.z * span.x, size.y * 0.5 - here.x * span.y)

# Pixels per metre, from the court's footprint and the mini-map's own size.
func _scale() -> Vector2:
	var field: Vector3 = Battle.FOOTPRINT
	return Vector2((size.x - MARGIN * 2.0) / field.z, (size.y - MARGIN * 2.0) / field.x)
