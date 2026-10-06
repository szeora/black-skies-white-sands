class_name TowerLift
extends AnimatableBody3D

# The Tower's lift, as Elden Ring's are: a round platform of stone riding the shaft down the
# middle of the building (TowerBuilding) from the ground floor to the roof, a ring of light round
# its rim while it moves, carrying whoever stands on it — wide enough for the whole party, who
# ride it with the leader, each at a seat round its rim (`seats()`), and slow enough to talk on
# the way (Roberto, October 2026: elevator talk). It stands at one floor (`stop`) until it is
# sent to another (`send()`): from its own deck, where the leader picks the floor, or called from
# the edge of the shaft on the floor they stand on. It eases in and out of every ride, and says
# when it has arrived. Its body moves on the physics step, so a walker standing on it rides it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal arrived(index: int)

# -------------------------------------------------------------------------------------------------

const SPEED: float = 6.0
const EASE_REACH: float = 3.0
const DECK: float = TowerBuilding.SHAFT_RADIUS - 0.3
const THICK: float = 0.4
const DECK_HIGH: float = 2.0
const RING_TINT: Color = Color(0.5, 0.78, 1.0)
const RING_GLOW: float = 3.0
const RING_REST: float = 0.4
const PAVING: Color = Color(0.72, 0.7, 0.66)
const SEAT_REACH: float = DECK - 2.1
const SEAT_FROM: float = deg_to_rad(60.0)
const DOOR_OUT: float = TowerBuilding.SHAFT_OUTER + 1.2
const DOOR_IN: float = TowerBuilding.SHAFT_RADIUS - 1.5
const ROUND_REACH: float = TowerBuilding.SHAFT_OUTER + 1.6
const ROUND_STEP: float = deg_to_rad(50.0)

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

# Whether the lift is riding up.
func rising() -> bool:
	return _height_of(_goal) > _height

# The way aboard from a spot to a seat, in the lift's own frame: from anywhere off the deck, round
# the outside of the shaft as far as its doorway (+z), out in front of it, through it, then to
# the seat; from on the deck, straight to the seat.
func way_aboard(from: Vector3, seat: Vector3) -> PackedVector3Array:
	var local: Vector3 = to_local(from)
	var plan: Vector2 = Vector2(local.x, local.z)
	var way: PackedVector3Array = PackedVector3Array()
	if plan.length() > DECK - 0.5:
		var turn: float = atan2(plan.x, plan.y)
		while absf(turn) > ROUND_STEP:
			turn -= signf(turn) * ROUND_STEP
			way.append(Vector3(sin(turn), 0.0, cos(turn)) * ROUND_REACH)
		if absf(atan2(plan.x, plan.y)) > TowerBuilding.SHAFT_DOOR or plan.length() > DOOR_OUT:
			way.append(Vector3(0.0, 0.0, DOOR_OUT))
		way.append(Vector3(0.0, 0.0, DOOR_IN))
	way.append(seat)
	return way

# Where a number of riders stand round the deck, in the lift's own frame, well in from its wall,
# spread evenly over all of it but the side its doorway opens on (+z), so nobody stands in the way
# out.
func seats(count: int) -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for index: int in range(count):
		var turn: float = lerpf(SEAT_FROM, TAU - SEAT_FROM,
				(float(index) + 0.5) / float(maxi(count, 1)))
		found.append(Vector3(sin(turn), 0.0, cos(turn)) * SEAT_REACH)
	return found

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

# Builds its platform: a disc of the building's paving, a ring of light round it, a body to
# stand on and a deck that knows who stands there; it rides on the physics step.
func _ready() -> void:
	sync_to_physics = true
	collision_layer = PhysicsLayers.WORLD
	collision_mask = 0
	add_to_group(TowerBuilding.STONE)
	var stone: MeshInstance3D = MeshInstance3D.new()
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = DECK
	disc.bottom_radius = DECK
	disc.height = THICK
	disc.radial_segments = 48
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = PAVING
	paint.roughness = 0.7
	disc.material = paint
	stone.mesh = disc
	stone.position.y = -THICK * 0.5
	add_child(stone)
	var ring: MeshInstance3D = MeshInstance3D.new()
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = DECK - 0.15
	torus.outer_radius = DECK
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
	var slab: CylinderShape3D = CylinderShape3D.new()
	slab.radius = DECK
	slab.height = THICK
	hull.shape = slab
	hull.position.y = -THICK * 0.5
	add_child(hull)
	deck = Area3D.new()
	deck.collision_layer = 0
	deck.collision_mask = PhysicsLayers.COMMANDER
	var room: CollisionShape3D = CollisionShape3D.new()
	var space: CylinderShape3D = CylinderShape3D.new()
	space.radius = DECK - 0.2
	space.height = DECK_HIGH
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
