@tool
class_name TowerBuilding
extends Node3D

# The Tower as a building standing in the world, walked into and up without a scene changing, as
# Elden Ring's towers are: a round tower of white stone `RADIUS` across its wall, `FLOORS`
# storeys high (the ground floor, which is floor 0, and Floors 1 to 10 over it), with a roof deck
# behind a parapet over the last. The ground floor stands higher than the rest (`GROUND_STOREY`
# to every other's `STOREY`) and is a Greek one, after Roberto's brief: a stepped base all round
# (the crepidoma), a ring of fluted Doric columns on it carrying an entablature over a covered
# walk, and a doorway on each of the four sides. Inside, a staircase climbs along the wall from
# every floor to the next, the flights winding round the tower one after another (`stair_span()`),
# and a shaft runs down the middle for the lift (TowerLift). Floor 1 is parted into rooms for its
# keepers (`room_spans()`). Every floor has an underside, so looking up shows the ceiling rather
# than the floor above. It is a placeholder for Roberto's own meshes, generated here, CC0 by
# construction. It builds itself as it enters the tree, in the editor too: a few meshes of stone,
# the columns as one MultiMesh, lights for every hall, and one body on the World layer to walk on,
# in the group `stone`, everything drawn hanging under it so hiding it (as a fight staged over it
# does) hides the building; none of it is saved into the scene. Its static numbers are the plan
# the rest asks: where a floor stands (`floor_height()`), whether a point is inside (`holds()`),
# which ground of a floor is solid (`walkable()`), and which room a spot is in (`room_of()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RADIUS: float = 20.0
const WALL_THICK: float = 1.5
const INNER: float = RADIUS - WALL_THICK
const FLOORS: int = 11
const GROUND_STOREY: float = 16.0
const STOREY: float = 12.0
const SLAB: float = 0.5
const STEPS: int = 3
const STEP_RISE: float = 0.4
const STEP_DEPTH: float = 1.0
const PLINTH: float = STEP_RISE * STEPS
const PLATFORM: float = 25.5
const FOUNDATION: float = -1.0
const SHAFT_RADIUS: float = 3.2
const SHAFT_OUTER: float = SHAFT_RADIUS + 0.4
const SHAFT_DOOR: float = deg_to_rad(20.0)
const SHAFT_DOOR_HIGH: float = 3.0
const SHAFT_CAP: float = 6.5
const STAIR_INNER: float = 14.5
const STAIR_SLOPE: float = deg_to_rad(34.0)
const STAIR_RISE: float = 0.3
const STAIR_THICK: float = 0.5
const FIRST_STAIR: float = deg_to_rad(50.0)
const LANDING: float = deg_to_rad(15.0)
const DOORS: int = 4
const DOOR_HIGH: float = 7.0
const SEGMENTS: int = 48
const WINDOW_EVERY: int = 4
const WINDOW_AT: int = 2
const WINDOW_SILL: float = 3.0
const WINDOW_HIGH: float = 5.0
const RAIL_HIGH: float = 1.1
const RAIL_THICK: float = 0.3
const PARAPET_HIGH: float = 1.4
const BAND: Vector2 = Vector2(0.35, 0.6)
const COLUMNS: int = 24
const COLONNADE: float = 23.0
const COLUMN_FOOT: float = 1.0
const COLUMN_NECK: float = 0.82
const FLUTES: int = 20
const FLUTE_DEPTH: float = 0.07
const ENTABLATURE: float = 2.4
const ROOMS_FLOOR: int = 1
const ROOM_NAMES: Array[StringName] = [&"smith", &"merchant", &"mirror"]
const ROOM_INNER: float = 8.0
const ROOM_DOOR: Vector2 = Vector2(3.0, 4.0)
const ROOM_MARGIN: float = deg_to_rad(6.0)
const PARTITION: float = 0.5
const ARC_STEP: float = deg_to_rad(7.5)
const LAMP_REACH: float = 20.0
const LAMP_ENERGY: float = 1.1
const LAMP_TINT: Color = Color(1.0, 0.8, 0.58)
const MARBLE: Color = Color(0.87, 0.86, 0.84)
const PAVING: Color = Color(0.72, 0.7, 0.66)
const KIT: String = "res://assets/models/buildings/kaykit/%s"
const TORCH: String = "torch_mounted.gltf.glb"
const BANNER: String = "banner_patternA_blue.gltf.glb"
const STONE: StringName = &"stone"

# -------------------------------------------------------------------------------------------------

var body: StaticBody3D = null

var _stone: SurfaceTool = null
var _paving: SurfaceTool = null
var _faces: PackedVector3Array = PackedVector3Array()
var _placed: Dictionary[String, Array] = {}
var _parts: Array[Node] = []

# =================================================================================================
# METHODS
# =================================================================================================

# How high a floor stands over the building's foot (the top of its paving), the ground floor 0
# on its stepped base and the roof `FLOORS`.
static func floor_height(index: int) -> float:
	if index <= 0:
		return PLINTH
	return PLINTH + GROUND_STOREY + float(index - 1) * STOREY

# How high one storey is, from its floor to the floor over it.
static func storey_height(index: int) -> float:
	return GROUND_STOREY if index <= 0 else STOREY

# Which floor a height over the building's foot stands on: the nearest at or under it.
static func floor_at(height: float) -> int:
	if height < floor_height(1) - 0.5:
		return 0
	return clampi(1 + floori((height - floor_height(1) + 0.5) / STOREY), 1, FLOORS)

# The angles a storey's flight runs between round the tower, its foot first, in radians from the
# south (+z) toward the east (+x): the ground floor's starts midway between the south and the
# east doors (well over the east one by the time it passes), and each
# next one a landing past where the last came up, so the stairs wind round the whole tower.
static func stair_span(index: int) -> Vector2:
	var start: float = FIRST_STAIR
	for storey: int in range(index + 1):
		var sweep: float = storey_height(storey) / tan(STAIR_SLOPE) / _stair_middle()
		if storey == index:
			return Vector2(start, start + sweep)
		start += sweep + LANDING
	return Vector2(start, start)

# Where along a storey's flight a share of the way up stands, in the building's own frame, on the
# middle of the flight.
static func stair_point(index: int, share: float) -> Vector3:
	var span: Vector2 = stair_span(index)
	var turn: float = lerpf(span.x, span.y, share)
	var plan: Vector2 = plan_at(turn, _stair_middle())
	return Vector3(plan.x, floor_height(index) + storey_height(index) * share, plan.y)

# The spot of the plan at an angle (from the south toward the east) and a distance out.
static func plan_at(turn: float, reach: float) -> Vector2:
	return Vector2(sin(turn), cos(turn)) * reach

# The angle of a spot of the plan, from the south toward the east, in [0, TAU).
static func angle_of(spot: Vector2) -> float:
	return fposmod(atan2(spot.x, spot.y), TAU)

# Whether an angle falls within a span of angles, round the circle as often as it takes.
static func within_span(turn: float, span: Vector2, slack: float = 0.0) -> bool:
	return fposmod(turn - (span.x - slack), TAU) <= span.y - span.x + slack * 2.0

# The angles the doorways open at: the south, the east, the north and the west.
static func door_angles() -> PackedFloat32Array:
	var found: PackedFloat32Array = []
	for index: int in range(DOORS):
		found.append(TAU * float(index) / float(DOORS))
	return found

# The spans of Floor 1's rooms, one for each of `ROOM_NAMES`: the arc round the tower that the
# stairs leave free on that floor, shared out evenly.
static func room_spans() -> Array[Vector2]:
	var start: float = stair_span(ROOMS_FLOOR).y + ROOM_MARGIN
	var end: float = stair_span(ROOMS_FLOOR - 1).x + TAU - ROOM_MARGIN
	var share: float = (end - start) / float(ROOM_NAMES.size())
	var found: Array[Vector2] = []
	for index: int in range(ROOM_NAMES.size()):
		found.append(Vector2(start + share * float(index), start + share * float(index + 1)))
	return found

# The room a spot of a floor's plan is in, as one of `ROOM_NAMES`, or empty for none.
static func room_of(index: int, spot: Vector2) -> StringName:
	if index != ROOMS_FLOOR or spot.length() < ROOM_INNER or spot.length() > INNER:
		return &""
	var spans: Array[Vector2] = room_spans()
	for room: int in range(spans.size()):
		if within_span(angle_of(spot), spans[room]):
			return ROOM_NAMES[room]
	return &""

# The middle of a room of Floor 1 on the plan, a distance out from the shaft.
static func room_middle(room: StringName, reach: float) -> Vector2:
	var spans: Array[Vector2] = room_spans()
	var span: Vector2 = spans[maxi(ROOM_NAMES.find(room), 0)]
	return plan_at((span.x + span.y) * 0.5, reach)

# Whether a point (in the building's own frame) stands inside its walls, from its foot to its
# roof.
static func holds(local: Vector3) -> bool:
	return Vector2(local.x, local.z).length() < INNER and local.y > FOUNDATION \
			and local.y < floor_height(FLOORS) + PARAPET_HIGH

# Whether a spot of a floor's plan has solid floor under it: inside the walls, off the lift's
# shaft (on the ground floor too, where the lift rests), off the hole the flight from below comes
# up through, off this floor's own flight and clear of Floor 1's partitions, with a margin round
# each.
static func walkable(index: int, spot: Vector2, margin: float = 0.5) -> bool:
	var reach: float = spot.length()
	if reach > INNER - margin or reach < SHAFT_OUTER + margin:
		return false
	var turn: float = angle_of(spot)
	if reach > STAIR_INNER - margin:
		for storey: int in [index - 1, index]:
			if storey >= 0 and storey < FLOORS \
					and within_span(turn, stair_span(storey), margin / STAIR_INNER):
				return false
	if index == ROOMS_FLOOR and reach > ROOM_INNER - PARTITION - margin:
		for span: Vector2 in room_spans():
			if not within_span(turn, span, (PARTITION + margin) / reach):
				continue
			if reach < ROOM_INNER + PARTITION + margin:
				return false
			for edge: float in [span.x, span.y]:
				if absf(angle_difference(turn, edge)) * reach < PARTITION + margin:
					return false
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the whole building, in the editor as in the game.
func _ready() -> void:
	_build()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lays every part of the building into its meshes and its body, then draws them.
func _build() -> void:
	for part: Node in _parts:
		if is_instance_valid(part):
			part.queue_free()
	_parts.clear()
	_placed.clear()
	_faces = PackedVector3Array()
	body = StaticBody3D.new()
	body.name = "Stone"
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	body.add_to_group(STONE)
	_attach(body)
	_stone = _tool()
	_paving = _tool()
	_lay_base()
	_lay_colonnade()
	for index: int in range(FLOORS + 1):
		_lay_floor(index)
		_lay_shaft(index)
		if index < FLOORS:
			_lay_walls(index)
			_lay_stairs(index)
			_light_hall(index)
	_lay_rooms()
	_lay_parapet()
	_draw(_stone, MARBLE, "Walls")
	_draw(_paving, PAVING, "Paving")
	var hull: CollisionShape3D = CollisionShape3D.new()
	var shape: ConcavePolygonShape3D = ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(_faces)
	hull.shape = shape
	body.add_child(hull, false, Node.INTERNAL_MODE_BACK)
	for file: String in _placed:
		_draw_piece(file, _placed[file])
	pass

# Lays the stepped base all round the tower, its top the ground floor, each step reaching down
# into the sand so it never stands on air; and the pit the lift rests in. The steps are walked as
# one slope through their edges, running on under the sand so no lip is left where the sand lies
# lower than the foot of it.
func _lay_base() -> void:
	for step: int in range(STEPS - 1):
		var near: float = PLATFORM + STEP_DEPTH * float(step)
		var top: float = STEP_RISE * float(STEPS - 1 - step)
		_ring(near, near + STEP_DEPTH, Vector2(FOUNDATION, FOUNDATION), Vector2(top, top),
				_stone, false)
	var foot: float = PLATFORM + STEP_DEPTH * float(STEPS + 1)
	var buried: float = PLINTH - (foot - PLATFORM) * STEP_RISE / STEP_DEPTH
	for piece: int in range(SEGMENTS):
		var from: float = TAU * (float(piece) + 0.5) / float(SEGMENTS)
		var to: float = TAU * (float(piece) + 1.5) / float(SEGMENTS)
		var low: Vector3 = Vector3(0.0, buried, foot)
		var high: Vector3 = Vector3(0.0, PLINTH, PLATFORM)
		_collide_quad(_spun(low, from), _spun(low, to), _spun(high, to), _spun(high, from))
	_sector(0.0, SHAFT_RADIUS, 0.0, TAU, Vector2(FOUNDATION, FOUNDATION),
			Vector2(PLINTH - 0.45, PLINTH - 0.45), _paving)
	pass

# Stands the ring of fluted Doric columns on the base, carrying the entablature (architrave,
# frieze with its triglyphs, cornice) and the roof of the walk between them and the wall.
func _lay_colonnade() -> void:
	var standing: float = GROUND_STOREY - ENTABLATURE
	var placings: Array = []
	for index: int in range(COLUMNS):
		var turn: float = TAU * (float(index) + 0.5) / float(COLUMNS)
		var plan: Vector2 = plan_at(turn, COLONNADE)
		placings.append(Transform3D(Basis(Vector3.UP, turn), Vector3(plan.x, PLINTH, plan.y)))
		var hull: CollisionShape3D = CollisionShape3D.new()
		var round_shape: CylinderShape3D = CylinderShape3D.new()
		round_shape.radius = COLUMN_FOOT
		round_shape.height = standing
		hull.shape = round_shape
		hull.position = Vector3(plan.x, PLINTH + standing * 0.5, plan.y)
		body.add_child(hull, false, Node.INTERNAL_MODE_BACK)
	var column: MultiMesh = MultiMesh.new()
	column.transform_format = MultiMesh.TRANSFORM_3D
	column.mesh = _column_mesh(standing)
	column.instance_count = placings.size()
	for index: int in range(placings.size()):
		column.set_instance_transform(index, placings[index] as Transform3D)
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.name = "Columns"
	drawn.multimesh = column
	_attach(drawn)
	var base: float = PLINTH + standing
	_ring(COLONNADE - 1.1, COLONNADE + 1.1, Vector2(base, base), Vector2(base + 1.0, base + 1.0),
			_stone)
	_ring(COLONNADE - 1.0, COLONNADE + 1.0, Vector2(base + 1.0, base + 1.0),
			Vector2(base + 1.9, base + 1.9), _stone)
	for index: int in range(COLUMNS * 2):
		var turn: float = TAU * (float(index) + 1.0) / float(COLUMNS * 2)
		var across: float = 0.4 / (COLONNADE + 1.0)
		_sector(COLONNADE + 1.0, COLONNADE + 1.12, turn - across, turn + across,
				Vector2(base + 1.0, base + 1.0), Vector2(base + 1.9, base + 1.9), _stone, false)
	var cornice: float = floor_height(1)
	_ring(RADIUS, COLONNADE + 1.5, Vector2(cornice - 0.5, cornice - 0.5),
			Vector2(cornice, cornice), _stone)
	pass

# Lays one floor's paving and its slab, open over the lift's shaft and over the flight that comes
# up from below; the ground floor's reaching out across the base to the columns; and the rails
# round the hole.
func _lay_floor(index: int) -> void:
	var top: float = floor_height(index)
	var under: float = FOUNDATION if index == 0 else top - SLAB
	var heights: Array[Vector2] = [Vector2(under, under), Vector2(top, top)]
	_ring(SHAFT_RADIUS, STAIR_INNER, heights[0], heights[1], _paving)
	if index == 0:
		_ring(STAIR_INNER, PLATFORM, heights[0], heights[1], _paving)
		return
	var hole: Vector2 = stair_span(index - 1)
	_sector(STAIR_INNER, INNER, hole.y, hole.x + TAU, heights[0], heights[1], _paving)
	if index == FLOORS:
		_ring(INNER, RADIUS, heights[0], heights[1], _paving)
	_sector(STAIR_INNER - RAIL_THICK, STAIR_INNER, hole.x, hole.y, Vector2(top, top),
			Vector2(top + RAIL_HIGH, top + RAIL_HIGH), _stone)
	_slab_between(plan_at(hole.x, STAIR_INNER), plan_at(hole.x, INNER), RAIL_THICK,
			Vector2(top, top + RAIL_HIGH), _stone)
	pass

# Lays one storey's round wall from its floor to the floor over it, one piece a segment of the
# circle: the ground floor's open in its four doorways under their lintels, every other storey's
# with a window in every `WINDOW_EVERY`th; and a band round the outside where each floor meets
# the wall above the colonnade.
func _lay_walls(index: int) -> void:
	var low: float = floor_height(index)
	var high: float = floor_height(index + 1)
	var span: float = TAU / float(SEGMENTS)
	for piece: int in range(SEGMENTS):
		var from: float = span * float(piece)
		var to: float = from + span
		if index == 0 and _in_doorway(from + span * 0.5):
			_sector(INNER, RADIUS, from, to, Vector2(low + DOOR_HIGH, low + DOOR_HIGH),
					Vector2(high, high), _stone)
			continue
		if index > 0 and piece % WINDOW_EVERY == WINDOW_AT:
			var sill: float = low + WINDOW_SILL
			_sector(INNER, RADIUS, from, to, Vector2(low, low), Vector2(sill, sill), _stone)
			_sector(INNER, RADIUS, from, to, Vector2(sill + WINDOW_HIGH, sill + WINDOW_HIGH),
					Vector2(high, high), _stone)
			continue
		_sector(INNER, RADIUS, from, to, Vector2(low, low), Vector2(high, high), _stone)
	if index >= 2:
		_ring(RADIUS, RADIUS + BAND.x, Vector2(low - BAND.y * 0.5, low - BAND.y * 0.5),
				Vector2(low + BAND.y * 0.5, low + BAND.y * 0.5), _stone)
	for turn: float in _lamp_angles(index):
		var spot: Vector2 = plan_at(turn, INNER - 0.05)
		_place(TORCH, Transform3D(Basis(Vector3.UP, turn + PI), Vector3(spot.x,
				low + storey_height(index) * 0.4, spot.y)))
	if index == 0:
		for turn: float in door_angles():
			var between: float = turn + TAU / float(DOORS * 2)
			var spot: Vector2 = plan_at(between, INNER - 0.1)
			_place(BANNER, Transform3D(Basis(Vector3.UP, between + PI), Vector3(spot.x,
					low + GROUND_STOREY * 0.55, spot.y)))
	pass

# Walls the lift's shaft in round one storey, from its floor to the slab of the floor over it,
# open only in its doorway facing south (where TowerShaft hangs a gate and stands a lever) under a
# lintel; on the roof, a small round house over the shaft with the same doorway and a cap on it.
func _lay_shaft(index: int) -> void:
	var low: float = floor_height(index)
	var high: float = floor_height(index + 1) - SLAB if index < FLOORS else low + SHAFT_CAP
	var door: float = low + SHAFT_DOOR_HIGH
	_sector(SHAFT_RADIUS, SHAFT_OUTER, SHAFT_DOOR, TAU - SHAFT_DOOR, Vector2(low, low),
			Vector2(high, high), _stone)
	_sector(SHAFT_RADIUS, SHAFT_OUTER, -SHAFT_DOOR, SHAFT_DOOR, Vector2(door, door),
			Vector2(high, high), _stone)
	if index == FLOORS:
		_sector(0.0, SHAFT_OUTER + 0.3, 0.0, TAU, Vector2(high, high), Vector2(high + 0.4,
				high + 0.4), _stone)
	pass

# Lays one storey's flight along the wall: a slab of stone climbing from its floor to the floor
# over it, which is what is walked, its steps drawn on it, and a parapet along its open side.
func _lay_stairs(index: int) -> void:
	var span: Vector2 = stair_span(index)
	var low: float = floor_height(index)
	var rise: float = storey_height(index)
	var count: int = maxi(roundi(rise / STAIR_RISE), 1)
	var pieces: int = ceili((span.y - span.x) / deg_to_rad(2.0))
	for piece: int in range(pieces):
		var from: float = lerpf(span.x, span.y, float(piece) / float(pieces))
		var to: float = lerpf(span.x, span.y, float(piece + 1) / float(pieces))
		var top: Vector2 = Vector2(lerpf(low, low + rise, float(piece) / float(pieces)),
				lerpf(low, low + rise, float(piece + 1) / float(pieces)))
		_sector(STAIR_INNER, INNER, from, to, top - Vector2.ONE * STAIR_THICK, top, _stone)
		_sector(STAIR_INNER, STAIR_INNER + RAIL_THICK, from, to, top, top
				+ Vector2.ONE * RAIL_HIGH, _stone)
	for step: int in range(count):
		var from: float = lerpf(span.x, span.y, float(step) / float(count))
		var to: float = lerpf(span.x, span.y, float(step + 1) / float(count))
		var tread: float = low + rise * (float(step) + 0.5) / float(count)
		_sector(STAIR_INNER + RAIL_THICK, INNER, from, to, Vector2(tread - STAIR_RISE,
				tread - STAIR_RISE), Vector2(tread, tread), _paving, false)
	pass

# Parts Floor 1 into its rooms: a wall out from the hall to the tower's wall at either side of
# each, and a wall across its front with a doorway in its middle.
func _lay_rooms() -> void:
	var low: float = floor_height(ROOMS_FLOOR)
	var high: float = floor_height(ROOMS_FLOOR + 1) - SLAB
	var heights: Vector2 = Vector2(low, high)
	var spans: Array[Vector2] = room_spans()
	var edges: PackedFloat32Array = [spans[0].x]
	for span: Vector2 in spans:
		edges.append(span.y)
	for edge: float in edges:
		_slab_between(plan_at(edge, ROOM_INNER), plan_at(edge, INNER), PARTITION, heights,
				_stone)
	for span: Vector2 in spans:
		var middle: float = (span.x + span.y) * 0.5
		var gap: float = ROOM_DOOR.x * 0.5 / ROOM_INNER
		var near: float = ROOM_INNER - PARTITION * 0.5
		var far: float = ROOM_INNER + PARTITION * 0.5
		_sector(near, far, span.x, middle - gap, Vector2(low, low), Vector2(high, high), _stone)
		_sector(near, far, middle + gap, span.y, Vector2(low, low), Vector2(high, high), _stone)
		_sector(near, far, middle - gap, middle + gap, Vector2(low + ROOM_DOOR.y,
				low + ROOM_DOOR.y), Vector2(high, high), _stone)
	pass

# Stands the parapet round the roof, with a cap over it.
func _lay_parapet() -> void:
	var top: float = floor_height(FLOORS)
	_ring(INNER, RADIUS, Vector2(top, top), Vector2(top + PARAPET_HIGH, top + PARAPET_HIGH),
			_stone)
	_ring(INNER - 0.2, RADIUS + 0.3, Vector2(top + PARAPET_HIGH, top + PARAPET_HIGH),
			Vector2(top + PARAPET_HIGH + 0.3, top + PARAPET_HIGH + 0.3), _stone)
	pass

# Lights one hall: warm lamps round it where the torches hang, no shadows.
func _light_hall(index: int) -> void:
	for turn: float in _lamp_angles(index):
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = LAMP_TINT
		lamp.light_energy = LAMP_ENERGY
		lamp.omni_range = LAMP_REACH
		lamp.shadow_enabled = false
		var spot: Vector2 = plan_at(turn, INNER * 0.55)
		lamp.position = Vector3(spot.x, floor_height(index) + storey_height(index) * 0.55, spot.y)
		_attach(lamp)
	pass

# The angles one hall's lamps hang at: four in the ground floor's, between its doorways, and
# three in every other's, turned a little from the floor under it.
func _lamp_angles(index: int) -> PackedFloat32Array:
	var found: PackedFloat32Array = []
	var count: int = DOORS if index == 0 else 3
	var turn: float = TAU / float(DOORS * 2) if index == 0 else deg_to_rad(40.0) * float(index)
	for lamp: int in range(count):
		found.append(turn + TAU * float(lamp) / float(count))
	return found

# Whether an angle of the ground floor's wall falls in one of its doorways.
func _in_doorway(turn: float) -> bool:
	for door: float in door_angles():
		if absf(angle_difference(turn, door)) < TAU / float(SEGMENTS):
			return true
	return false

# -------------------------------------------------------------------------------------------------

# A fluted Doric column of a height standing on its foot: a shaft narrowing from `COLUMN_FOOT` to
# `COLUMN_NECK` under shallow flutes meeting at sharp edges, the flared echinus of its capital
# and the square abacus on it.
func _column_mesh(height: float) -> ArrayMesh:
	var made: SurfaceTool = _tool()
	var capital: float = 0.95
	var shaft: float = height - capital
	var around: int = FLUTES * 4
	var rings: int = 16
	var spots: Array[PackedVector3Array] = []
	for ring: int in range(rings + 1):
		var share: float = float(ring) / float(rings)
		var reach: float = lerpf(COLUMN_FOOT, COLUMN_NECK, share) + 0.03 * sin(PI * share)
		var circle: PackedVector3Array = []
		for step: int in range(around + 1):
			var turn: float = TAU * float(step) / float(around)
			var fluted: float = 1.0 - FLUTE_DEPTH * sin(PI * fposmod(turn * FLUTES / TAU, 1.0))
			circle.append(Vector3(sin(turn) * reach * fluted, shaft * share, cos(turn) * reach
					* fluted))
		spots.append(circle)
	for ring: int in range(rings):
		for step: int in range(around):
			_smooth_quad(made, spots[ring][step], spots[ring][step + 1], spots[ring + 1][step + 1],
					spots[ring + 1][step])
	var flare: Array[PackedVector3Array] = []
	for ring: int in range(5):
		var share: float = float(ring) / 4.0
		var reach: float = COLUMN_NECK * (1.0 + 0.32 * (1.0 - (1.0 - share) * (1.0 - share)))
		var circle: PackedVector3Array = []
		for step: int in range(around + 1):
			var turn: float = TAU * float(step) / float(around)
			circle.append(Vector3(sin(turn) * reach, shaft + 0.5 * share, cos(turn) * reach))
		flare.append(circle)
	for ring: int in range(4):
		for step: int in range(around):
			_smooth_quad(made, flare[ring][step], flare[ring][step + 1], flare[ring + 1][step + 1],
					flare[ring + 1][step])
	var half: float = COLUMN_NECK * 1.4
	_box_into(made, Vector3(-half, shaft + 0.5, -half), Vector3(half, height, half))
	made.generate_normals()
	var mesh: ArrayMesh = made.commit()
	mesh.surface_set_material(0, _paint(MARBLE))
	return mesh

# -------------------------------------------------------------------------------------------------

# Lays a whole ring between two radii, from one height to another, into a drawing; its pieces
# turned half a piece off the four ways, so no seam between two of its triangles lies along the
# axes where the doorways are and things are set down (a ray straight down a seam can slip
# through it).
func _ring(near: float, far: float, low: Vector2, high: Vector2, paint: SurfaceTool,
		solid: bool = true) -> void:
	_sector(near, far, ARC_STEP * 0.5, TAU + ARC_STEP * 0.5, low, high, paint, solid)
	pass

# Lays a solid between two radii and two angles of the plan, its foot and its top each given at
# either end of the arc (so a flight can climb), into a drawing and, unless told otherwise, into
# the body. Its round faces are shaded smooth.
func _sector(near: float, far: float, from: float, to: float, low: Vector2, high: Vector2,
		paint: SurfaceTool, solid: bool = true) -> void:
	var pieces: int = maxi(ceili((to - from) / ARC_STEP), 1)
	var whole: bool = is_equal_approx(to - from, TAU)
	for piece: int in range(pieces):
		var share: Vector2 = Vector2(float(piece), float(piece + 1)) / float(pieces)
		var turns: Vector2 = Vector2(lerpf(from, to, share.x), lerpf(from, to, share.y))
		var foot: Vector2 = Vector2(lerpf(low.x, low.y, share.x), lerpf(low.x, low.y, share.y))
		var head: Vector2 = Vector2(lerpf(high.x, high.y, share.x), lerpf(high.x, high.y,
				share.y))
		var corners: PackedVector3Array = []
		for reach: float in [near, far]:
			for end: int in range(2):
				var plan: Vector2 = plan_at(turns[end], reach)
				corners.append(Vector3(plan.x, foot[end], plan.y))
				corners.append(Vector3(plan.x, head[end], plan.y))
		var inner_a: Vector3 = corners[0]
		var inner_a_top: Vector3 = corners[1]
		var inner_b: Vector3 = corners[2]
		var inner_b_top: Vector3 = corners[3]
		var outer_a: Vector3 = corners[4]
		var outer_a_top: Vector3 = corners[5]
		var outer_b: Vector3 = corners[6]
		var outer_b_top: Vector3 = corners[7]
		_face(paint, [inner_a_top, outer_a_top, outer_b_top, inner_b_top], Vector3.UP, solid)
		_face(paint, [inner_a, inner_b, outer_b, outer_a], Vector3.DOWN, solid)
		_round_face(paint, [outer_a, outer_b, outer_b_top, outer_a_top], turns, 1.0, solid)
		if near > 0.0:
			_round_face(paint, [inner_a, inner_a_top, inner_b_top, inner_b], turns, -1.0, solid)
		if piece == 0 and not whole:
			_face(paint, [inner_a, outer_a, outer_a_top, inner_a_top],
					-_tangent(turns.x), solid)
		if piece == pieces - 1 and not whole:
			_face(paint, [inner_b, inner_b_top, outer_b_top, outer_b], _tangent(turns.y), solid)
	pass

# Lays a straight wall of a thickness between two spots of the plan, from one height to another.
func _slab_between(from: Vector2, to: Vector2, thick: float, heights: Vector2,
		paint: SurfaceTool) -> void:
	var along: Vector2 = (to - from).normalized()
	var aside: Vector2 = Vector2(-along.y, along.x) * thick * 0.5
	var low: Vector3 = Vector3(0.0, heights.x, 0.0)
	var high: Vector3 = Vector3(0.0, heights.y, 0.0)
	var a: Vector3 = Vector3(from.x - aside.x, 0.0, from.y - aside.y)
	var b: Vector3 = Vector3(to.x - aside.x, 0.0, to.y - aside.y)
	var c: Vector3 = Vector3(to.x + aside.x, 0.0, to.y + aside.y)
	var d: Vector3 = Vector3(from.x + aside.x, 0.0, from.y + aside.y)
	var side: Vector3 = Vector3(aside.x, 0.0, aside.y).normalized()
	var ahead: Vector3 = Vector3(along.x, 0.0, along.y)
	_face(paint, [a + high, b + high, c + high, d + high], Vector3.UP, true)
	_face(paint, [a + low, d + low, c + low, b + low], Vector3.DOWN, true)
	_face(paint, [a + low, b + low, b + high, a + high], -side, true)
	_face(paint, [d + low, d + high, c + high, c + low], side, true)
	_face(paint, [a + low, a + high, d + high, d + low], -ahead, true)
	_face(paint, [b + low, c + low, c + high, b + high], ahead, true)
	pass

# Adds one flat four-cornered face, turned to face a way, to a drawing and perhaps to the body.
func _face(paint: SurfaceTool, corners: Array, facing: Vector3, solid: bool) -> void:
	var spots: PackedVector3Array = _wound(corners, facing)
	for index: int in [0, 1, 2, 0, 2, 3]:
		paint.set_normal(facing)
		paint.add_vertex(spots[index])
	if solid:
		_collide_quad(spots[0], spots[1], spots[2], spots[3])
	pass

# Adds one face of a round side, each corner shaded by the way the circle faces there, outward
# (`out` 1) or inward (-1).
func _round_face(paint: SurfaceTool, corners: Array, turns: Vector2, out: float,
		solid: bool) -> void:
	var middle: Vector3 = Vector3(sin((turns.x + turns.y) * 0.5), 0.0, cos((turns.x
			+ turns.y) * 0.5)) * out
	var spots: PackedVector3Array = _wound(corners, middle)
	for index: int in [0, 1, 2, 0, 2, 3]:
		var spot: Vector3 = spots[index]
		paint.set_normal(Vector3(spot.x, 0.0, spot.z).normalized() * out)
		paint.add_vertex(spot)
	if solid:
		_collide_quad(spots[0], spots[1], spots[2], spots[3])
	pass

# Adds a quad to a drawing shaded smooth (its normals worked out afterwards from its neighbours).
func _smooth_quad(paint: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var outward: Vector3 = Vector3((a + c).x, 0.0, (a + c).z).normalized()
	var spots: PackedVector3Array = _wound([a, b, c, d], outward)
	for index: int in [0, 1, 2, 0, 2, 3]:
		paint.add_vertex(spots[index])
	pass

# Adds a box between two corners to a drawing, every face flat.
func _box_into(paint: SurfaceTool, least: Vector3, most: Vector3) -> void:
	var corner: Callable = func(x: int, y: int, z: int) -> Vector3:
		return Vector3(most.x if x == 1 else least.x, most.y if y == 1 else least.y,
				most.z if z == 1 else least.z)
	var sides: Array = [[Vector3.UP, [corner.call(0, 1, 0), corner.call(1, 1, 0),
			corner.call(1, 1, 1), corner.call(0, 1, 1)]],
			[Vector3.DOWN, [corner.call(0, 0, 0), corner.call(0, 0, 1), corner.call(1, 0, 1),
			corner.call(1, 0, 0)]],
			[Vector3.RIGHT, [corner.call(1, 0, 0), corner.call(1, 0, 1), corner.call(1, 1, 1),
			corner.call(1, 1, 0)]],
			[Vector3.LEFT, [corner.call(0, 0, 0), corner.call(0, 1, 0), corner.call(0, 1, 1),
			corner.call(0, 0, 1)]],
			[Vector3.BACK, [corner.call(0, 0, 1), corner.call(0, 1, 1), corner.call(1, 1, 1),
			corner.call(1, 0, 1)]],
			[Vector3.FORWARD, [corner.call(0, 0, 0), corner.call(1, 0, 0), corner.call(1, 1, 0),
			corner.call(0, 1, 0)]]]
	for side: Array in sides:
		var spots: PackedVector3Array = _wound(side[1] as Array, side[0] as Vector3)
		for index: int in [0, 1, 2, 0, 2, 3]:
			paint.add_vertex(spots[index])
	pass

# Adds two triangles of a quad to the body's faces.
func _collide_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_faces.append_array(PackedVector3Array([a, b, c, a, c, d]))
	pass

# Orders a quad's corners so it faces the way asked for, by Godot's own winding: clockwise as
# seen from in front.
func _wound(corners: Array, facing: Vector3) -> PackedVector3Array:
	var spots: PackedVector3Array = PackedVector3Array(corners)
	var made: Vector3 = (spots[1] - spots[0]).cross(spots[2] - spots[0])
	if made.dot(facing) > 0.0:
		spots = PackedVector3Array([spots[0], spots[3], spots[2], spots[1]])
	return spots

# The way round the circle at an angle, toward growing angles.
func _tangent(turn: float) -> Vector3:
	return Vector3(cos(turn), 0.0, -sin(turn))

# Turns a point of the plan's south (+z) side round to an angle.
func _spun(spot: Vector3, turn: float) -> Vector3:
	return Vector3(sin(turn) * spot.z, spot.y, cos(turn) * spot.z)

# The middle of a flight across its width, from the shaft side to the wall.
static func _stair_middle() -> float:
	return (STAIR_INNER + INNER) * 0.5

# -------------------------------------------------------------------------------------------------

# A new drawing of triangles.
func _tool() -> SurfaceTool:
	var made: SurfaceTool = SurfaceTool.new()
	made.begin(Mesh.PRIMITIVE_TRIANGLES)
	return made

# A plain stone paint in a colour.
func _paint(tint: Color) -> StandardMaterial3D:
	var made: StandardMaterial3D = StandardMaterial3D.new()
	made.albedo_color = tint
	made.roughness = 0.7
	return made

# Finishes one drawing into a mesh in a paint, standing under the body.
func _draw(paint: SurfaceTool, tint: Color, called: String) -> void:
	var mesh: ArrayMesh = paint.commit()
	if mesh.get_surface_count() == 0:
		return
	mesh.surface_set_material(0, _paint(tint))
	var drawn: MeshInstance3D = MeshInstance3D.new()
	drawn.name = called
	drawn.mesh = mesh
	_attach(drawn)
	pass

# Notes one piece of the kit placed at a transform, to draw with its kind.
func _place(file: String, where: Transform3D) -> void:
	if not _placed.has(file):
		_placed[file] = []
	_placed[file].append(where)
	pass

# Draws every placement of one piece of the kit as a MultiMesh a mesh of the piece, each at its
# placement times where the mesh sits in the piece.
func _draw_piece(file: String, placements: Array) -> void:
	var figure: Node3D = (load(KIT % file) as PackedScene).instantiate() as Node3D
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var within: Transform3D = _local_of(part, figure)
		var many: MultiMesh = MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part.mesh
		many.instance_count = placements.size()
		for index: int in range(placements.size()):
			many.set_instance_transform(index, (placements[index] as Transform3D) * within)
		var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
		drawn.name = file.get_slice(".", 0).to_pascal_case()
		drawn.multimesh = many
		_attach(drawn)
	figure.free()
	pass

# Where a node of a piece sits within the piece, walking its parents up to the piece's root.
func _local_of(node: Node3D, root: Node3D) -> Transform3D:
	var where: Transform3D = node.transform
	var up: Node = node.get_parent()
	while up != null and up != root:
		var step: Node3D = up as Node3D
		if step != null:
			where = step.transform * where
		up = up.get_parent()
	return where

# Adds a built part as an internal child, so the editor never saves it into the scene: the body
# to the building and everything drawn or lit to the body, so hiding the body (as a fight staged
# over it does) hides the whole building.
func _attach(part: Node) -> void:
	if part == body:
		add_child(part, false, Node.INTERNAL_MODE_BACK)
	else:
		body.add_child(part, false, Node.INTERNAL_MODE_BACK)
	_parts.append(part)
	pass
