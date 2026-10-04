class_name BattleSite
extends RefCounted

# Where a fight met in the world is staged. The fight is never given flattened ground: its court
# (Battle.FOOTPRINT) lies over the land as it is, so a site is good when the whole court stands
# dry, clear of props, within COURT_RELIEF of its own level and nowhere steeper than STAGE_STEEP.
# This works that out for the Overworld, which asks for a bearing and a spot when a pack touches
# the party, and for the probes, which ask the same questions of the whole map.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const COURT_SIZE: Vector2 = Vector2(Battle.FOOTPRINT.x, Battle.FOOTPRINT.z)
const COURT_RELIEF: float = 1.5
const STAGE_STEEP: float = 35.0
const SHORE_MARGIN: float = 0.3
const CLEAR_STEP: float = 4.0
const CLEAR_RINGS: int = 12
const CLEAR_WAYS: int = 8
const CLEAR_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.BARRIERS | PhysicsLayers.ROAMERS
const CLEAR_HIGH: float = 64.0
const APPROACH_STEP: float = PI / 16.0
const APPROACH_STEPS: int = 4

# -------------------------------------------------------------------------------------------------

var terrain: Terrain = null
var waters: Array[WaterBody] = []
var space: World3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# A site finder over a terrain, the waters a court must keep clear of, and the physics world the
# props stand in.
static func over(land: Terrain, wet: Array[WaterBody], world: World3D) -> BattleSite:
	var made: BattleSite = BattleSite.new()
	made.terrain = land
	made.waters = wet
	made.space = world
	return made

# Whether a point falls inside a court staged at a spot on a bearing.
static func covers(arena: Vector3, bearing: float, point: Vector3) -> bool:
	var local: Vector3 = Basis(Vector3.UP, bearing).inverse() * (point - arena)
	return absf(local.x) <= Battle.FOOTPRINT.x * 0.5 and absf(local.z) <= Battle.FOOTPRINT.z * 0.5

# The bearing a fight at a spot is staged on: the court turned so the side coming from `from`
# faces the way it came (`fallback` when the two stand together), or as little off that as the
# ground allows, a sixteenth of a turn at a time out to an eighth either way; the gentlest dry
# bearing when none is gentle enough.
func bearing_toward(at: Vector3, from: Vector3, fallback: float) -> float:
	var way: Vector3 = Walker.flat(at - from)
	var straight: float = atan2(-way.z, way.x) if way.length() > 0.01 else fallback
	var best: float = straight
	var least: float = INF
	for step: int in range(APPROACH_STEPS * 2 + 1):
		@warning_ignore("integer_division")
		var turn: float = straight + APPROACH_STEP * float((step + 1) / 2) \
				* (1.0 if step % 2 == 1 else -1.0)
		var there: Vector3 = staged(at, turn)
		if not is_dry(there, turn):
			continue
		var rough: float = roughness(there, turn)
		if rough <= 1.0:
			return turn
		if rough < least:
			least = rough
			best = turn
	return best

# The nearest ground a court can stand on, searched in rings outward: the first spot dry, clear
# and gentle enough, else the gentlest dry and clear one seen, else the spot itself. Only a pack
# standing somewhere no court fits needs it; the spot a pack stands on is otherwise the fight's.
func clearing(near: Vector3, yaw: float) -> Vector3:
	var gentlest: Vector3 = Vector3.INF
	var least: float = INF
	for ring: int in range(CLEAR_RINGS + 1):
		var ways: int = CLEAR_WAYS if ring > 0 else 1
		for way: int in range(ways):
			var turn: float = TAU * float(way) / float(ways)
			var at: Vector3 = staged(near + Vector3(cos(turn), 0.0, sin(turn)) * CLEAR_STEP
					* float(ring), yaw)
			if not is_dry(at, yaw) or not blockers(at, yaw).is_empty():
				continue
			var rough: float = roughness(at, yaw)
			if rough <= 1.0:
				return at
			if rough < least:
				least = rough
				gentlest = at
	return gentlest if gentlest.is_finite() else staged(near, yaw)

# Whether a court at a spot stands clear of every water by a margin. Only the court: everyone
# walks on from where they stood, so no lane beyond it is ever walked.
func is_dry(at: Vector3, yaw: float) -> bool:
	for body: WaterBody in waters:
		if not body.is_dry(at, yaw, COURT_SIZE, SHORE_MARGIN):
			return false
	return true

# The same spot raised or lowered to the mean height of the ground its court would cover.
func staged(at: Vector3, yaw: float) -> Vector3:
	return Vector3(at.x, terrain.mean_height(at, yaw, COURT_SIZE), at.z)

# How rough the ground under a court at this spot is, as a share of what a fight tolerates: at or
# under 1 its relief and its slopes are both within their limits.
func roughness(at: Vector3, yaw: float) -> float:
	var relief: float = terrain.unevenness(at, yaw, COURT_SIZE, at.y) / COURT_RELIEF
	var steep: float = terrain.steepest_under(at, yaw, COURT_SIZE) / STAGE_STEEP
	return maxf(relief, steep)

# Everything standing where a court would go.
func blockers(at: Vector3, yaw: float) -> Array[Node3D]:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(Battle.FOOTPRINT.x, CLEAR_HIGH, Battle.FOOTPRINT.z)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	query.collision_mask = CLEAR_MASK
	var found: Array[Node3D] = []
	for hit: Dictionary in space.direct_space_state.intersect_shape(query, 32):
		var thing: Node3D = hit.get("collider") as Node3D
		if thing != null and not found.has(thing):
			found.append(thing)
	return found
