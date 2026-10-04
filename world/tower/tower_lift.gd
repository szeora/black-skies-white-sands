class_name TowerLift
extends AnimatableBody3D

# The Tower's lift, as Elden Ring's are: a platform of stone riding the shaft down the middle of
# the building (TowerBuilding) from the ground floor to the roof, a ring of light round its rim
# while it moves, carrying whoever stands on it. It stands at one floor (`stop`) until it is
# sent to another (`send()`): from its own deck, where the leader picks the floor, or called from
# the edge of the shaft on the floor they stand on. It eases in and out of every ride, and says
# when it has arrived. Its body moves on the physics step, so a walker standing on it rides it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal arrived(index: int)

# -------------------------------------------------------------------------------------------------

const SPEED: float = 6.0
const EASE_REACH: float = 2.0
const SIDE: float = 3.8
const THICK: float = 0.3
const DECK_HIGH: float = 2.0
const RING_TINT: Color = Color(0.5, 0.78, 1.0)
const RING_GLOW: float = 3.0
const RING_REST: float = 0.4
const TILE: String = "res://assets/models/buildings/kaykit/floor_tile_large.gltf.glb"

# -------------------------------------------------------------------------------------------------

var stop: int = 0
var deck: Area3D = null

var _goal: int = 0
var _height: float = 0.0
var _ring: StandardMaterial3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# Sends the lift to a floor, the roof at most; nothing while it is already there.
func send(index: int) -> void:
	_goal = clampi(index, 0, TowerBuilding.FLOORS)
	pass

# Whether the lift is riding between floors.
func moving() -> bool:
	return not is_equal_approx(_height, _height_of(_goal))

# Whether a body stands on the lift's deck.
func carries(body: Node3D) -> bool:
	return deck != null and deck.overlaps_body(body)

# Puts the lift at a floor at once, standing.
func place_at(index: int) -> void:
	stop = clampi(index, 0, TowerBuilding.FLOORS)
	_goal = stop
	_height = _height_of(stop)
	position.y = _height
	reset_physics_interpolation()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds its platform: a tile of the kit's stone, a ring of light round it, a body to stand on
# and a deck that knows who stands there; it rides on the physics step.
func _ready() -> void:
	sync_to_physics = true
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	add_to_group(TowerBuilding.STONE)
	var stone: Node3D = (load(TILE) as PackedScene).instantiate() as Node3D
	stone.scale = Vector3(SIDE / TowerBuilding.MODULE, 1.0, SIDE / TowerBuilding.MODULE)
	add_child(stone)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = SIDE * 0.5 - 0.15
	torus.outer_radius = SIDE * 0.5
	ring.mesh = torus
	_ring = StandardMaterial3D.new()
	_ring.albedo_color = RING_TINT
	_ring.emission_enabled = true
	_ring.emission = RING_TINT
	_ring.emission_energy_multiplier = RING_REST
	ring.material_override = _ring
	ring.position.y = 0.08
	add_child(ring)
	var hull: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(SIDE, THICK, SIDE)
	hull.shape = box
	hull.position.y = TowerBuilding.TILE_TOP - THICK * 0.5
	add_child(hull)
	deck = Area3D.new()
	deck.collision_layer = 0
	deck.collision_mask = PhysicsLayers.COMMANDER
	var room: CollisionShape3D = CollisionShape3D.new()
	var space: BoxShape3D = BoxShape3D.new()
	space.size = Vector3(SIDE - 0.4, DECK_HIGH, SIDE - 0.4)
	room.shape = space
	room.position.y = DECK_HIGH * 0.5
	deck.add_child(room)
	add_child(deck)
	pass

# Rides toward the floor it was sent to, easing in and out, the ring brightening while it
# moves, and says when it gets there. It counts its own height: a body synced to physics reads
# back the old position until the step has moved it.
func _physics_process(delta: float) -> void:
	var goal: float = _height_of(_goal)
	var gap: float = goal - _height
	if is_zero_approx(gap):
		return
	var pace: float = SPEED * clampf(absf(gap) / EASE_REACH, 0.15, 1.0)
	_height = move_toward(_height, goal, pace * delta)
	if is_equal_approx(_height, goal):
		_height = goal
	position.y = _height
	_ring.emission_energy_multiplier = RING_GLOW
	if _height == goal:
		stop = _goal
		_ring.emission_energy_multiplier = RING_REST
		arrived.emit(stop)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How high the lift stands at a floor, over the building's foot.
func _height_of(index: int) -> float:
	return TowerBuilding.floor_height(index)
