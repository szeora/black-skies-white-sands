@tool
class_name TowerBuilding
extends Node3D

# The Tower as a building standing in the world, walked into and up without a scene changing, as
# Elden Ring's towers are: a square of stone `FLOORS` storeys high, `STOREY` metres from floor to
# floor so every hall has a high ceiling, and a roof deck behind a parapet over the last. The
# ground floor's south wall has the doorway; every storey has a staircase up along one wall,
# east and west by turns, so each flight lands at the foot of none and the next starts across the
# hall; a shaft runs down the middle for the lift (TowerLift). It is a placeholder for Roberto's
# own meshes, assembled from KayKit's CC0 dungeon kit (assets/models/buildings/kaykit, the
# stairs stretched to a slope that can be walked). It builds itself as it enters the tree, in the
# editor too: one MultiMesh for every piece of the kit it uses, lights for every hall, and one
# body of boxes on the World layer to walk on, in the group `stone`; none of it is saved into the
# scene. Its numbers say where each floor stands (`floor_height()`), whether a point is inside
# (`holds()`), and which ground of a floor is solid (`walkable()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MODULE: float = 4.0
const SIDE: int = 5
const FLOORS: int = 11
const STOREY: float = 8.0
const HALF: float = MODULE * SIDE * 0.5
const SLAB: float = 0.3
const TILE_TOP: float = 0.05
const STAIR_COLUMN: float = 8.0
const STAIR_REACH: float = 6.0
const STAIR_WIDTH: float = 4.0
const STAIR_PIECE_RISE: float = 4.0
const STAIR_PIECE_RUN: float = 6.0
const RAMP_THICK: float = 0.4
const SHAFT_HALF: float = 2.0
const DOOR_WIDE: float = 2.4
const DOOR_HIGH: float = 3.2
const RAIL_HIGH: float = 1.1
const PARAPET_HIGH: float = 1.4
const WALL_THICK: float = 1.0
const LAMP_HIGH: float = 5.0
const LAMP_REACH: float = 14.0
const LAMP_ENERGY: float = 1.25
const LAMP_TINT: Color = Color(1.0, 0.78, 0.55)
const KIT: String = "res://assets/models/buildings/kaykit/%s"
const WALL: String = "wall.gltf.glb"
const WINDOW: String = "wall_window_open.gltf.glb"
const ARCHED: String = "wall_archedwindow_open.gltf.glb"
const DOORWAY: String = "wall_doorway.glb"
const CORNER: String = "pillar.gltf.glb"
const TILE: String = "floor_tile_large.gltf.glb"
const STAIRS: String = "stairs.gltf.glb"
const RAIL: String = "barrier.gltf.glb"
const PARAPET: String = "barrier_column.gltf.glb"
const TORCH: String = "torch_mounted.gltf.glb"
const BANNER: String = "banner_patternA_blue.gltf.glb"
const STONE: StringName = &"stone"

# -------------------------------------------------------------------------------------------------

var body: StaticBody3D = null

var _placed: Dictionary[String, Array] = {}
var _parts: Array[Node] = []

# =================================================================================================
# METHODS
# =================================================================================================

# How high a floor stands over the building's foot, the ground floor 0 and the roof `FLOORS`.
static func floor_height(index: int) -> float:
	return float(index) * STOREY

# Which side a storey's staircase runs up along: 1 the east wall, -1 the west, by turns.
static func stair_side(index: int) -> int:
	return 1 if index % 2 == 0 else -1

# Where a storey's staircase starts and ends on the building's own floor plan, its foot first:
# up from the south on the east side, from the north on the west.
static func stair_ends(index: int) -> PackedVector2Array:
	var x: float = STAIR_COLUMN * float(stair_side(index))
	var rise: float = -1.0 if stair_side(index) > 0 else 1.0
	return PackedVector2Array([Vector2(x, -rise * STAIR_REACH), Vector2(x, rise * STAIR_REACH)])

# Which floor a height over the building's foot stands on: the nearest at or under it.
static func floor_at(height: float) -> int:
	return clampi(floori((height + 0.5) / STOREY), 0, FLOORS)

# Whether a point (in the building's own frame) stands inside its walls, from its foot to its
# roof.
static func holds(local: Vector3) -> bool:
	var inner: float = HALF - WALL_THICK * 0.5
	return absf(local.x) < inner and absf(local.z) < inner and local.y > -1.0 \
			and local.y < floor_height(FLOORS) + PARAPET_HIGH

# Whether a spot of a floor's plan has solid floor under it: inside the walls, off the lift's
# shaft (but on the ground floor, where the lift rests), off the hole the staircase from below
# comes up through, and off the staircase itself, with a margin round each.
static func walkable(index: int, spot: Vector2, margin: float = 0.5) -> bool:
	var inner: float = HALF - WALL_THICK * 0.5 - margin
	if absf(spot.x) > inner or absf(spot.y) > inner:
		return false
	if absf(spot.x) < SHAFT_HALF + margin and absf(spot.y) < SHAFT_HALF + margin:
		return false
	for storey: int in [index - 1, index]:
		if storey < 0 or storey >= FLOORS:
			continue
		var column: float = STAIR_COLUMN * float(stair_side(storey))
		if absf(spot.x - column) < STAIR_WIDTH * 0.5 + margin \
				and absf(spot.y) < STAIR_REACH + margin:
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

# Lays every piece, then draws each kind of piece as one MultiMesh and stands the body to walk on.
func _build() -> void:
	for part: Node in _parts:
		if is_instance_valid(part):
			part.queue_free()
	_parts.clear()
	_placed.clear()
	body = StaticBody3D.new()
	body.name = "Stone"
	body.collision_layer = PhysicsLayers.WORLD
	body.collision_mask = 0
	body.add_to_group(STONE)
	_attach(body)
	for index: int in range(FLOORS + 1):
		_lay_floor(index)
		if index < FLOORS:
			_lay_walls(index)
			_lay_stairs(index)
			_light_hall(index)
	_lay_parapet()
	for file: String in _placed:
		_draw_piece(file, _placed[file])
	pass

# Lays one floor's tiles and their slabs, leaving the lift's shaft and the hole the staircase
# from below comes up through; and the rails round both.
func _lay_floor(index: int) -> void:
	var height: float = floor_height(index)
	for row: int in range(SIDE):
		for column: int in range(SIDE):
			var spot: Vector2 = Vector2(_cell(column), _cell(row))
			if absf(spot.x) < SHAFT_HALF and absf(spot.y) < SHAFT_HALF:
				continue
			if index > 0 and _in_hole(index, spot):
				continue
			_place(TILE, Transform3D(Basis.IDENTITY, Vector3(spot.x, height, spot.y)))
			_box(Vector3(MODULE, SLAB, MODULE), Vector3(spot.x, height + TILE_TOP - SLAB * 0.5,
					spot.y))
	if index == 0:
		return
	for side: Vector3 in [Vector3(0.0, 0.0, -SHAFT_HALF), Vector3(SHAFT_HALF, 0.0, 0.0),
			Vector3(-SHAFT_HALF, 0.0, 0.0)]:
		_rail(Vector3(side.x, height, side.z), absf(side.x) > 0.0)
	var below: int = index - 1
	var column: float = STAIR_COLUMN * float(stair_side(below))
	var inner: float = column - STAIR_WIDTH * 0.5 * signf(column)
	for along: float in [-MODULE, 0.0, MODULE]:
		_rail(Vector3(inner, height, along), true)
	var landing: Vector2 = stair_ends(below)[1]
	_rail(Vector3(column, height, -signf(landing.y) * STAIR_REACH), false)
	pass

# Lays one storey's walls, two rows of the kit's 4 m walls on every side, with a pillar at every
# corner: windows in the upper row, a few in the lower above the ground floor, and the doorway in
# the middle of the ground floor's south wall. The body takes a box per side, the doorway's left
# open under its lintel.
func _lay_walls(index: int) -> void:
	var height: float = floor_height(index)
	for row: int in range(2):
		var level: float = height + float(row) * MODULE
		for side: int in range(4):
			var turn: float = PI * 0.5 * float(side)
			for segment: int in range(SIDE):
				var along: float = _cell(segment)
				var piece: String = WALL
				if row == 1 and absf(along) == MODULE:
					piece = ARCHED
				elif row == 0 and index > 0 and absf(along) == MODULE * 2.0:
					piece = WINDOW
				if index == 0 and row == 0 and side == 2 and along == 0.0:
					piece = DOORWAY
				var place: Vector3 = Vector3(along, level, -HALF).rotated(Vector3.UP, turn)
				_place(piece, Transform3D(Basis(Vector3.UP, turn), place))
			_place(CORNER, Transform3D(Basis.IDENTITY, Vector3(HALF, level, HALF).rotated(
					Vector3.UP, turn)))
	for side: int in range(4):
		var turn: float = PI * 0.5 * float(side)
		var facing: Basis = Basis(Vector3.UP, turn)
		if index == 0 and side == 2:
			var flank: float = (HALF * 2.0 + WALL_THICK - DOOR_WIDE) * 0.5
			for hand: float in [-1.0, 1.0]:
				var middle: float = hand * (DOOR_WIDE * 0.5 + flank * 0.5)
				_box(Vector3(flank, STOREY, WALL_THICK), facing * Vector3(middle, height
						+ STOREY * 0.5, -HALF), facing)
			_box(Vector3(DOOR_WIDE, STOREY - DOOR_HIGH, WALL_THICK), facing * Vector3(0.0,
					height + (STOREY + DOOR_HIGH) * 0.5, -HALF), facing)
			continue
		_box(Vector3(HALF * 2.0 + WALL_THICK, STOREY, WALL_THICK), facing * Vector3(0.0,
				height + STOREY * 0.5, -HALF), facing)
	for spot: Vector3 in [Vector3(-MODULE, LAMP_HIGH, -HALF + 0.5),
			Vector3(MODULE, LAMP_HIGH, HALF - 0.5)]:
		var facing: float = 0.0 if spot.z < 0.0 else PI
		_place(TORCH, Transform3D(Basis(Vector3.UP, facing), Vector3(spot.x, height + spot.y,
				spot.z)))
	_place(BANNER, Transform3D(Basis.IDENTITY, Vector3(0.0, height + MODULE * 0.75,
			-HALF + 0.5)))
	pass

# Lays one storey's staircase, two of the kit's flights stretched to `STAIR_PIECE_RUN` so the
# slope can be walked, and a ramp in the body under them from the floor to the floor above.
func _lay_stairs(index: int) -> void:
	var ends: PackedVector2Array = stair_ends(index)
	var height: float = floor_height(index)
	var up_north: bool = ends[1].y < ends[0].y
	var turn: float = 0.0 if up_north else PI
	var stretch: Basis = Basis(Vector3.UP, turn) * Basis.from_scale(Vector3(STAIR_WIDTH / 5.0, 1.0,
			STAIR_PIECE_RUN / MODULE))
	for flight: int in range(2):
		var foot: float = ends[0].y + (ends[1].y - ends[0].y) * 0.5 * float(flight)
		var origin: float = foot - (STAIR_PIECE_RUN if up_north else -STAIR_PIECE_RUN)
		_place(STAIRS, Transform3D(stretch, Vector3(ends[0].x, height + STAIR_PIECE_RISE
				* float(flight), origin)))
	var run: float = absf(ends[1].y - ends[0].y)
	var slope: float = atan2(STOREY, run)
	var tilt: Basis = Basis(Vector3.RIGHT, slope if up_north else -slope)
	var middle: Vector3 = Vector3(ends[0].x, height + STOREY * 0.5 + TILE_TOP,
			(ends[0].y + ends[1].y) * 0.5) - tilt.y * RAMP_THICK * 0.5
	_box(Vector3(STAIR_WIDTH, RAMP_THICK, sqrt(run * run + STOREY * STOREY)), middle, tilt)
	pass

# Lights one hall: two warm lamps over the floor, no shadows, where the torches hang.
func _light_hall(index: int) -> void:
	for along: float in [-MODULE, MODULE]:
		var lamp: OmniLight3D = OmniLight3D.new()
		lamp.light_color = LAMP_TINT
		lamp.light_energy = LAMP_ENERGY
		lamp.omni_range = LAMP_REACH
		lamp.shadow_enabled = false
		lamp.position = Vector3(along, floor_height(index) + LAMP_HIGH, along * 1.5)
		_attach(lamp)
	pass

# Stands the parapet round the roof: the kit's crenellated barriers along every side.
func _lay_parapet() -> void:
	var height: float = floor_height(FLOORS)
	for side: int in range(4):
		var turn: float = PI * 0.5 * float(side)
		var facing: Basis = Basis(Vector3.UP, turn)
		for segment: int in range(SIDE):
			_place(PARAPET, Transform3D(facing, facing * Vector3(_cell(segment), height, -HALF)))
		_box(Vector3(HALF * 2.0 + WALL_THICK, PARAPET_HIGH, WALL_THICK), facing * Vector3(0.0,
				height + PARAPET_HIGH * 0.5, -HALF), facing)
	pass

# Stands a rail along one edge of a hole, 4 m long, across the plan's x or along its z.
func _rail(at: Vector3, along_z: bool) -> void:
	var facing: Basis = Basis(Vector3.UP, PI * 0.5) if along_z else Basis.IDENTITY
	_place(RAIL, Transform3D(facing, at))
	_box(Vector3(MODULE, RAIL_HIGH, 0.3), at + Vector3.UP * RAIL_HIGH * 0.5, facing)
	pass

# Whether a spot of a floor's plan lies in the hole the staircase from the floor below comes up
# through.
func _in_hole(index: int, spot: Vector2) -> bool:
	var column: float = STAIR_COLUMN * float(stair_side(index - 1))
	return absf(spot.x - column) < 0.1 and absf(spot.y) < STAIR_REACH

# The middle of one cell of the plan along a side, counting from the west or the north.
func _cell(index: int) -> float:
	return (float(index) - float(SIDE - 1) * 0.5) * MODULE

# Notes one piece of the kit placed at a transform, to draw with its kind.
func _place(file: String, where: Transform3D) -> void:
	if not _placed.has(file):
		_placed[file] = []
	_placed[file].append(where)
	pass

# Adds one box to the body, at a middle and turned as given.
func _box(size: Vector3, middle: Vector3, facing: Basis = Basis.IDENTITY) -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var hull: CollisionShape3D = CollisionShape3D.new()
	hull.shape = shape
	hull.transform = Transform3D(facing, middle)
	body.add_child(hull, false, Node.INTERNAL_MODE_BACK)
	pass

# Draws every placement of one piece of the kit as a MultiMesh a mesh of the piece (a doorway's
# door leaf left out, so the way stands open), each at its placement times where the mesh sits
# in the piece.
func _draw_piece(file: String, placements: Array) -> void:
	var figure: Node3D = (load(KIT % file) as PackedScene).instantiate() as Node3D
	for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		if String(part.name).ends_with("_door"):
			continue
		var within: Transform3D = figure.global_transform.affine_inverse() \
				* part.global_transform if figure.is_inside_tree() else _local_of(part, figure)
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
