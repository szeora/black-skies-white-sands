class_name TowerShaft
extends Node3D

# The doors and levers of the Tower's lift shaft (TowerBuilding walls it in, TowerLift rides it):
# on every floor and the roof a gate across the shaft's doorway, shut while the lift rides and
# open only where it stands, so whoever rides it is walled in all the way (and the camera with
# them, rather than reaching out and back at every floor it passes); and beside every doorway a
# lever that calls the lift to that floor (Tower.interact()). Placeholders: a bronze grille and a
# bronze lever.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GATE_SIZE: Vector3 = Vector3(3.6, TowerBuilding.SHAFT_DOOR_HIGH, 0.2)
const GATE_REACH: float = TowerBuilding.SHAFT_RADIUS + 0.1
const GATE_TIME: float = 0.5
const LEVER_TURN: float = TowerBuilding.SHAFT_DOOR + deg_to_rad(14.0)
const LEVER_REACH: float = TowerBuilding.SHAFT_OUTER + 0.6
const LEVER_HIGH: float = 1.0
const PULL: float = deg_to_rad(40.0)
const PULL_TIME: float = 0.25
const BRONZE: Color = Color(0.42, 0.32, 0.2)

# -------------------------------------------------------------------------------------------------

var _gates: Array[StaticBody3D] = []
var _handles: Array[Node3D] = []
var _open: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# Where a floor's lever stands on the building's plan: beside the shaft's doorway, the same on
# every floor.
static func lever_spot() -> Vector2:
	return TowerBuilding.plan_at(LEVER_TURN, LEVER_REACH)

# Opens the gate of the floor the lift stands at, and shuts every other.
func open_at(index: int) -> void:
	for floor_index: int in range(_gates.size()):
		_slide(floor_index, floor_index == index)
	_open = index
	pass

# Shuts every gate, as the lift sets off.
func close_all() -> void:
	open_at(-1)
	pass

# Which floor's gate stands open; -1 for none.
func open_floor() -> int:
	return _open

# Throws a floor's lever and lets it back.
func pull(index: int) -> void:
	if index < 0 or index >= _handles.size():
		return
	var handle: Node3D = _handles[index]
	var throw: Tween = handle.create_tween()
	throw.tween_property(handle, "rotation:x", -PULL, PULL_TIME).set_trans(Tween.TRANS_SINE)
	throw.tween_property(handle, "rotation:x", PULL, PULL_TIME * 2.0).set_trans(Tween.TRANS_SINE)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds a gate and a lever on every floor and the roof, every gate shut.
func _ready() -> void:
	var bronze: StandardMaterial3D = StandardMaterial3D.new()
	bronze.albedo_color = BRONZE
	bronze.metallic = 0.6
	bronze.roughness = 0.45
	for index: int in range(TowerBuilding.FLOORS + 1):
		_gates.append(_make_gate(index, bronze))
		_handles.append(_make_lever(index, bronze))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A gate across one floor's shaft doorway: a flat slab as wide as the doorway, set into the round
# wall so its ends never show through it, that shuts it and slides up into the lintel to open
# it, solid to walkers and to the camera's arm.
func _make_gate(index: int, paint: StandardMaterial3D) -> StaticBody3D:
	var gate: StaticBody3D = StaticBody3D.new()
	gate.name = "Gate%d" % index
	gate.collision_layer = PhysicsLayers.WORLD
	gate.collision_mask = 0
	gate.add_to_group(TowerBuilding.STONE)
	gate.position = Vector3(0.0, _shut_height(index), GATE_REACH)
	var drawn: MeshInstance3D = MeshInstance3D.new()
	var slab: BoxMesh = BoxMesh.new()
	slab.size = GATE_SIZE
	slab.material = paint
	drawn.mesh = slab
	gate.add_child(drawn)
	var hull: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = GATE_SIZE
	hull.shape = box
	gate.add_child(hull)
	add_child(gate)
	return gate

# A lever beside one floor's shaft doorway: a block on the floor and a handle on it that tips
# when thrown. Returns the handle.
func _make_lever(index: int, paint: StandardMaterial3D) -> Node3D:
	var spot: Vector2 = lever_spot()
	var stand: Node3D = Node3D.new()
	stand.name = "Lever%d" % index
	stand.position = Vector3(spot.x, TowerBuilding.floor_height(index), spot.y)
	stand.rotation.y = LEVER_TURN
	add_child(stand)
	var block: MeshInstance3D = MeshInstance3D.new()
	var base: BoxMesh = BoxMesh.new()
	base.size = Vector3(0.4, LEVER_HIGH, 0.4)
	base.material = paint
	block.mesh = base
	block.position.y = LEVER_HIGH * 0.5
	stand.add_child(block)
	var handle: Node3D = Node3D.new()
	handle.position.y = LEVER_HIGH
	handle.rotation.x = PULL
	stand.add_child(handle)
	var stick: MeshInstance3D = MeshInstance3D.new()
	var rod: CylinderMesh = CylinderMesh.new()
	rod.top_radius = 0.05
	rod.bottom_radius = 0.05
	rod.height = 0.8
	rod.material = paint
	stick.mesh = rod
	stick.position.y = 0.4
	handle.add_child(stick)
	return handle

# Slides one floor's gate open or shut.
func _slide(index: int, open: bool) -> void:
	var gate: StaticBody3D = _gates[index]
	var goal: float = _shut_height(index) + (TowerBuilding.SHAFT_DOOR_HIGH if open else 0.0)
	if is_equal_approx(gate.position.y, goal):
		return
	gate.create_tween().tween_property(gate, "position:y", goal, GATE_TIME) \
			.set_trans(Tween.TRANS_SINE)
	pass

# How high a floor's gate stands while shut: its foot on the floor.
func _shut_height(index: int) -> float:
	return TowerBuilding.floor_height(index) + GATE_SIZE.y * 0.5
