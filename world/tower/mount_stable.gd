class_name MountStable
extends Node3D

# Keeps the party's mounts while their riders are inside the Tower, as a stable would. A rider
# coming up to the Tower climbs down at the foot of its stepped base, wherever they reach it
# (Walker.alight()), and the mount walks off to a hitching spot of its own out on the sand, to one
# side of the nearest door, out of the way in, and waits. A rider
# coming out has their mount come round the tower to them at a trot, and climbs back on
# (Walker.board()); a mount the stable does not hold yet (a journey begun inside, or loaded
# there) comes from beside the door they came out of. Only a rider who left their mount at a door
# or never had it out is brought one: whoever got down outside by choice walks on. It stands at
# the Tower's middle and reads its plan off TowerBuilding; the world hands it the leader and the
# trail to watch (`setup()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ALIGHT_TIME: float = 0.75
const BOARD_TIME: float = 0.75
const ALIGHT_REACH: float = TowerBuilding.PLATFORM \
		+ TowerBuilding.STEP_DEPTH * float(TowerBuilding.STEPS - 1) + 1.0
const CLEAR_OF_BASE: float = ALIGHT_REACH + 1.5
const HITCH_REACH: float = ALIGHT_REACH + 3.0
const HITCH_FIRST: float = deg_to_rad(12.0)
const HITCH_STEP: float = deg_to_rad(6.0)
const HITCH_SPOTS: int = 16
const RING_PULL: float = 0.5
const WALK: float = 2.0
const TROT: float = 8.0
const REACHED: float = 0.6
const TURN_RATE: float = 6.0
const TURN_STEP: float = 0.02
const GIVE_UP: float = 12.0
const GROUND_PROBE: float = 3.0

# -------------------------------------------------------------------------------------------------

var leader: PlayerBody = null
var trail: FollowerGroup = null

var _hitched: Dictionary[int, Creature] = {}
var _spots: Dictionary[Creature, Vector3] = {}
var _waiting: Dictionary[int, bool] = {}
var _called: Dictionary[int, float] = {}
var _settling: Dictionary[Creature, float] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Hands the stable the leader and the trail whose mounts it keeps.
func setup(body: PlayerBody, followers: FollowerGroup) -> void:
	leader = body
	trail = followers
	pass

# The mount a rider left with the stable, waiting or coming to them; null for none.
func mount_of(rider: Walker) -> Creature:
	return _hitched.get(rider.get_instance_id()) as Creature

# Where a mount left with the stable waits, in the world; the stable's middle for none.
func spot_of(horse: Creature) -> Vector3:
	return to_global(_spots.get(horse, Vector3.ZERO) as Vector3)

# =================================================================================================
# HOOKS
# =================================================================================================

# Watches every rider: one riding up to the foot of the Tower's base, or found riding on it or
# inside, gets down and leaves the mount; one inside with a mount to come back to is noted as
# waiting for it; one out again, clear of the base, and waiting has it brought (and sent back to
# its spot should they go in again first). Mounts left meanwhile walk to their spots; any whose
# rider has left the party (and whose body is gone, so riders are known by their instance's id)
# go.
func _physics_process(delta: float) -> void:
	if leader == null:
		return
	for key: int in _waiting.keys() + _hitched.keys():
		if not is_instance_id_valid(key):
			_let_go(key)
	for rider: Walker in _riders():
		var key: int = rider.get_instance_id()
		var plan: Vector2 = _plan(rider.global_position)
		var inside: bool = plan.length() < TowerBuilding.INNER
		if rider.riding():
			if rider.mount_kept != null and plan.length() < ALIGHT_REACH:
				_take(rider, plan)
			elif _waiting.has(key):
				_let_go(key)
			continue
		if rider.mount_kept == null:
			continue
		if inside:
			_waiting[key] = true
			_called.erase(key)
		elif _waiting.has(key) and plan.length() > CLEAR_OF_BASE:
			_bring(rider, delta)
	for key: int in _hitched.keys():
		var horse: Creature = _hitched[key]
		if _called.has(key):
			continue
		if _settling.get(horse, 0.0) > 0.0:
			_settling[horse] -= delta
			continue
		_walk(horse, _spots[horse], WALK, delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The leader and the people of the trail.
func _riders() -> Array[Walker]:
	var found: Array[Walker] = [leader]
	if trail != null:
		for one: Follower in trail.walkers():
			found.append(one)
	return found

# Takes a rider's mount at a doorway: they climb down, held still while they do, and the mount
# is given a hitching spot by the nearest door to walk to.
func _take(rider: Walker, plan: Vector2) -> void:
	var horse: Creature = rider.alight(ALIGHT_TIME)
	if horse == null:
		return
	horse.top_level = false
	horse.reparent(self)
	_settling[horse] = ALIGHT_TIME
	_hold(rider, ALIGHT_TIME)
	_hitched[rider.get_instance_id()] = horse
	_spots[horse] = _free_spot(_nearest_door(TowerBuilding.angle_of(plan)))
	_waiting[rider.get_instance_id()] = true
	pass

# Brings a waiting rider their mount, from its spot or from beside the door nearest them, at a
# trot round the tower; once it stands beside them, or has tried too long, they climb on.
func _bring(rider: Walker, delta: float) -> void:
	var key: int = rider.get_instance_id()
	var horse: Creature = _hitched.get(key) as Creature
	if horse == null:
		horse = _new_mount(rider)
	_called[key] = _called.get(key, 0.0) + delta
	var aside: Vector3 = rider.global_basis.x.normalized() * Avatar.SADDLE_ASIDE
	var beside: Vector3 = to_local(rider.global_position + aside)
	_walk(horse, beside, TROT, delta)
	var gap: float = Walker.flat(horse.position - beside).length()
	if gap > REACHED and _called[key] < GIVE_UP:
		return
	horse.position = beside
	horse.global_basis = rider.global_basis.orthonormalized()
	_hitched.erase(key)
	_spots.erase(horse)
	_settling.erase(horse)
	_waiting.erase(key)
	_called.erase(key)
	rider.board(horse, BOARD_TIME)
	_hold(rider, BOARD_TIME)
	pass

# A rider's mount standing ready at a hitching spot by the door nearest them, for one the stable
# holds none for.
func _new_mount(rider: Walker) -> Creature:
	var horse: Creature = Creature.new()
	horse.name = "Hitched"
	add_child(horse)
	horse.wear(rider.mount_kept)
	var spot: Vector3 = _free_spot(_nearest_door(TowerBuilding.angle_of(_plan(
			rider.global_position))))
	horse.position = spot
	_hitched[rider.get_instance_id()] = horse
	_spots[horse] = spot
	return horse

# Lets the mount of a rider (known by their instance's id) go: it was ridden off by choice, or its
# rider left the party.
func _let_go(key: int) -> void:
	var horse: Creature = _hitched.get(key) as Creature
	if horse != null and is_instance_valid(horse):
		_spots.erase(horse)
		_settling.erase(horse)
		horse.queue_free()
	_hitched.erase(key)
	_waiting.erase(key)
	_called.erase(key)
	pass

# Holds a rider still while they climb down or on: the leader by a hold of its own, a follower by
# a pause.
func _hold(rider: Walker, time: float) -> void:
	if rider is PlayerBody:
		var body: PlayerBody = rider as PlayerBody
		body.freeze(PlayerBody.Hold.DOOR)
		get_tree().create_timer(time).timeout.connect(func() -> void:
				if is_instance_valid(body):
					body.thaw(PlayerBody.Hold.DOOR))
	elif rider is Follower:
		(rider as Follower).pause(time)
	pass

# Walks a mount a step toward a spot of the stable's own frame at a speed: round the tower along
# the ring of hitching spots while the spot lies round the far side (out onto the ring and along
# it at once, pulled back onto it the further it strays, with no edge to flick across), so it
# never cuts through the building, then straight there; on the ground under it, turning smoothly to
# face its way, and only on a real step (a step of a hair's width points any way).
func _walk(horse: Creature, goal: Vector3, speed: float, delta: float) -> void:
	var from: Vector2 = Vector2(horse.position.x, horse.position.z)
	var to: Vector2 = Vector2(goal.x, goal.z)
	var turn: float = angle_difference(TowerBuilding.angle_of(from), TowerBuilding.angle_of(to))
	var way: Vector2 = to - from
	if absf(turn) * HITCH_REACH > TowerBuilding.RADIUS * 0.5 and to.length() > 1.0:
		var outward: Vector2 = from.normalized()
		var along: Vector2 = Vector2(outward.y, -outward.x) * signf(turn)
		var back_on: float = clampf((HITCH_REACH - from.length()) * RING_PULL, -1.0, 1.0)
		way = (along + outward * back_on).normalized() * speed
	if way.length() < 0.05:
		return
	var stride: float = minf(speed * delta, way.length())
	var step: Vector2 = from + way.normalized() * stride
	var ground: float = _ground_at(step)
	horse.position = Vector3(step.x, ground, step.y)
	if stride > TURN_STEP:
		var facing: float = atan2(-way.x, -way.y)
		horse.rotation.y = lerp_angle(horse.rotation.y, facing, minf(TURN_RATE * delta, 1.0))
	pass

# The height of whatever a mount stands on at a spot of the stable's frame: the Tower's steps
# and floor, or the sand.
func _ground_at(spot: Vector2) -> float:
	var top: Vector3 = to_global(Vector3(spot.x, TowerBuilding.PLINTH + GROUND_PROBE, spot.y))
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(top,
			top + Vector3.DOWN * GROUND_PROBE * 3.0)
	query.collision_mask = Walker.FLOOR_MASK
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return 0.0
	return to_local(hit.get("position") as Vector3).y

# The first hitching spot by a door no mount holds: on the ring of spots, to either side of the
# door by turns, a step further out each pair, never in its way.
func _free_spot(door: float) -> Vector3:
	var spot: Vector3 = Vector3.ZERO
	for index: int in range(HITCH_SPOTS):
		var side: float = 1.0 if index % 2 == 0 else -1.0
		@warning_ignore("integer_division")
		var turn: float = door + side * (HITCH_FIRST + HITCH_STEP * float(index / 2))
		var plan: Vector2 = TowerBuilding.plan_at(turn, HITCH_REACH)
		spot = Vector3(plan.x, _ground_at(plan), plan.y)
		var taken: bool = false
		for other: Vector3 in _spots.values():
			taken = taken or Walker.flat(other - spot).length() < 1.0
		if not taken:
			return spot
	return spot

# The doorway nearest an angle round the tower.
func _nearest_door(turn: float) -> float:
	var best: float = 0.0
	var least: float = INF
	for door: float in TowerBuilding.door_angles():
		var gap: float = absf(angle_difference(turn, door))
		if gap < least:
			least = gap
			best = door
	return best

# A point of the world on the stable's (the Tower's) own plan.
func _plan(point: Vector3) -> Vector2:
	var local: Vector3 = to_local(point)
	return Vector2(local.x, local.z)
