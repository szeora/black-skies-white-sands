class_name Follower
extends Walker

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GRIP: float = 6.0
const SPEED_EDGE: float = 1.25
const SETTLE: float = 0.6
const REST: float = 0.25
const PERSONAL: float = 1.2
const YIELD_SHARE: float = 0.5
const YIELD_STIR: float = 0.15
const GROUND_LIFT: float = 1.5
const GROUND_DROP: float = 2.5
const GROUND_FLAT: float = 0.7
const FIT_STEPS: int = 8
const FIT_LIFT: float = 0.05
const FIT_SIGHT: float = 1.0
const WAYS: int = 12
const PROBE: float = 1.6
const PROBE_LIFT: float = 0.6
const FOOTING_NEAR: float = 0.6
const FOOTING_FAR: float = 1.2
const CLIMB_MOST: float = 0.45
const STALL_PACE: float = 0.2
const STALL_TIME: float = 0.4
const DETOUR_TIME: float = 1.0
const KEEP_CLEAR: float = 2.0
const BACKWARD: float = -0.2
const DANGER_WEIGHT: float = 2.0
const GIVE_UP: float = -0.5
const LOST: float = 28.0
const JUMP_LAG: float = 0.12
const LINGER_AFTER: float = 5.0
const LINGER_REACH: float = 9.0
const FACE_RATE: float = 1.5
const GAZE_SWING: float = 1.2
const RESTING_ANYWAY: Array[StringName] = [&"wait"]
const REIN: float = 2.5
const MOUNT_ROOM: float = 1.75
const SHIFT_AFTER: float = 0.5
const SHIFT_BACK: float = 2.0
const SEAT_NEAR: float = 0.6
const LEG_NEAR: float = 0.7
const FIGHT_REACH: float = 12.0
const SWING_REACH: float = 1.75
const STAND_OFF: float = 3.5
const RUN_FROM: float = 4.0
const BURST_MOST: int = 3
const BREATH: Vector2 = Vector2(1.0, 2.0)
const DODGE_BASE: float = 0.3
const DODGE_STEP: float = 0.05
const DODGE_MOST: float = 0.7
const DODGE_REST: float = 3.0
const REACTION: float = 0.2

# -------------------------------------------------------------------------------------------------

signal dodged()

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body

var called: Summon = null
var leader: PlayerBody = null
var place: int = 1
var lingering: bool = false
var fights: bool = true

var _walking: bool = false
var _stalled: float = 0.0
var _detour: float = 0.0
var _detour_side: float = 1.0
var _still: float = 0.0
var _gaze: float = 0.0
var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var _hurried: float = 0.0
var _eased: float = 0.0
var _paused: float = 0.0
var _ride: TowerLift = null
var _seat: Vector3 = Vector3.ZERO
var _way: PackedVector3Array = PackedVector3Array()
var _leg: int = 0
var _echo_ticks: PackedInt64Array = PackedInt64Array()
var _echo_actions: Array[StringName] = []
var _echo_ways: PackedVector3Array = PackedVector3Array()
var _burst_left: int = 0
var _was_swinging: bool = false
var _breath: float = 0.0
var _dodge_rest: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Seats a companion behind the leader at its place in the trail, paints its body and gives it
# its charges of stamina.
func setup(one: Character, ahead: PlayerBody, spot: int) -> void:
	record = one
	leader = ahead
	place = spot
	_rolls.seed = hash(String(one.id) if one != null else "") + spot
	if not leader.jumped.is_connected(_on_leader_jumped):
		leader.jumped.connect(_on_leader_jumped)
	if not leader.dashed.is_connected(_on_leader_dashed):
		leader.dashed.connect(_on_leader_dashed)
	rotation.y = ahead.rotation.y
	global_position = _fitting(ahead.slot_for(spot))
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	body.dress(one)
	if one != null:
		stamina.set_charges(one.vitals().energy)
	pass

# Stands the follower at its place behind the leader at once, on the ground there.
func rejoin() -> void:
	global_position = _fitting(leader.slot_for(place))
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	_linger(false)
	pass

# Takes a seat on the Tower's lift, a spot in its own frame: the follower walks there the way the
# lift gives it (in through its doorway), and waits, lingering and facing its middle, until let
# go.
func take_seat(ride: TowerLift, seat: Vector3) -> void:
	_ride = ride
	_seat = seat
	_way = ride.way_aboard(global_position, seat)
	_leg = 0
	_linger(false)
	pass

# Lets go of its seat, to follow the leader again from where it stands.
func leave_seat() -> void:
	_ride = null
	pass

# Whether the follower has a seat and stands at it.
func at_seat() -> bool:
	return _ride != null and Walker.flat(_ride.to_global(_seat) - global_position).length() \
			< SEAT_NEAR

# Puts the follower at its seat at once, for one that could not walk there in time.
func sit_at_once() -> void:
	if _ride == null:
		return
	global_position = _ride.to_global(_seat)
	reset_physics_interpolation()
	velocity = Vector3.ZERO
	pass

# Holds the follower still for a time, wherever the leader goes, as it gets off or on its mount.
func pause(time: float) -> void:
	_paused = maxf(_paused, time)
	pass

# Makes this follower a called creature instead of a companion: nobody to talk with, wearing
# the characters' model in the creature's own colour, at its size.
func call_as(kit: Summon) -> void:
	called = kit
	record = null
	body.flat = true
	body.wear(load(Avatar.FEMALE_MODEL) as PackedScene)
	body.set_tint(kit.tint)
	body.scale = Vector3.ONE * kit.stature
	pass

# The push away from anyone standing too close, so the party does not pile up; a mount is given
# more room than a person.
func crowd_push() -> Vector3:
	var push: Vector3 = Vector3.ZERO
	for one: Node3D in _neighbours():
		var offset: Vector3 = Walker.flat(global_position - one.global_position)
		var span: float = offset.length()
		var room: float = PERSONAL * (MOUNT_ROOM if riding() or (one is Walker
				and (one as Walker).riding()) else 1.0)
		if span >= room:
			continue
		if span <= 0.01:
			push += heading
			continue
		push += offset.normalized() * (1.0 - span / room)
	return push

# A blow is coming at the companion, landing in so long. It may dash out of its way, but not
# as a rule (Roberto, November 2026: never unkillable dodgers): only one it faces, so it saw
# it wind up; only with a charge of Energy to pay for the dash, and not while it is held in a
# swing or reeling; no oftener than every `DODGE_REST`; and then only by chance, better the
# more Dexterity it has (`DODGE_BASE` and `DODGE_STEP` a point, `DODGE_MOST` at most). It
# dashes aside a reaction's time after the wind-up begins.
func sense_blow(from: Node3D, lands_in: float) -> void:
	if record == null or down or lingering or committed() or _dodge_rest > 0.0 \
			or not stamina.affords(1.0):
		return
	var toward: Vector3 = Walker.flat(from.global_position - global_position)
	if toward.length() < 0.01 or heading.dot(toward.normalized()) < 0.0:
		return
	var chance: float = minf(DODGE_BASE + DODGE_STEP * float(record.attributes().dexterity),
			DODGE_MOST)
	if _rolls.randf() > chance:
		return
	_dodge_rest = DODGE_REST
	var aside: Vector3 = toward.normalized().cross(Vector3.UP) \
			* (1.0 if _rolls.randf() < 0.5 else -1.0)
	_echo_ticks.append(Engine.get_physics_frames() + roundi(minf(REACTION, lands_in * 0.5)
			* float(Engine.physics_ticks_per_second)))
	_echo_actions.append(MotionInput.DASH)
	_echo_ways.append(aside)
	dodged.emit()
	pass

# A follower's mount answers the rein more readily than the leader's, since it has a place in
# the trail to keep and others to keep clear of.
func rein() -> float:
	return REIN

# =================================================================================================
# HOOKS
# =================================================================================================

# Walks toward its place behind the leader with a dead band, so a follower stops rather than
# jitters, steering round whatever is in the way; one left hopelessly far behind catches up at
# its place at once. Once the leader has stood still a while (`LINGER_AFTER`) and the follower
# has come to rest, it lingers: it stays where it is, whatever the leader does, in poses of its
# own (arms folded, squatting, on guard…) looking a way of its own, until the leader walks off
# further than `LINGER_REACH`, and then it runs after them. A swimmer never lingers: it treads
# water and keeps with the leader, and cannot be talked to until it stands again.
func _physics_process(delta: float) -> void:
	if leader == null:
		return
	if down:
		_echo_ticks.clear()
		_echo_actions.clear()
		_echo_ways.clear()
		move(Vector3.ZERO, GRIP, delta)
		return
	_play_echoes()
	input.held_crouch = false
	if _paused > 0.0:
		_paused -= delta
		move(Vector3.ZERO, GRIP, delta)
		return
	if _ride != null:
		_keep_seat(delta)
		return
	_breath = maxf(_breath - delta, 0.0)
	_dodge_rest = maxf(_dodge_rest - delta, 0.0)
	var foe: Foe = _foe_to_fight()
	if foe != null:
		_linger(false)
		_fight(foe, delta)
		return
	var slot: Vector3 = leader.slot_for(place)
	if indoors:
		slot = _fitting(slot)
	var gap: float = Walker.flat(leader.global_position - global_position).length()
	if gap > LOST:
		global_position = _fitting(slot)
		reset_physics_interpolation()
		velocity = Vector3.ZERO
		_linger(false)
		return
	_still = _still + delta if Walker.flat(leader.velocity).length() < STIR else 0.0
	if lingering and (gap > LINGER_REACH or swimming):
		_linger(false)
	elif not lingering and not _walking and not swimming and _still > LINGER_AFTER:
		_linger(true)
	if lingering:
		move(Vector3.ZERO, GRIP, delta)
		_keep_to_itself(delta)
		return
	var away: Vector3 = Walker.flat(slot - global_position)
	var want: Vector3 = Vector3.ZERO
	if away.length() >= SETTLE:
		_walking = true
	elif away.length() <= REST:
		_walking = false
	if _walking:
		want = _steer(_around(away.normalized(), delta)) * minf(away.length() * GRIP,
				maxf(leader.pace(), leader.speed * gait()) * SPEED_EDGE)
	var push: Vector3 = crowd_push()
	if push.length() > YIELD_STIR:
		want += push.normalized() * leader.speed * YIELD_SHARE
	running = leader.running and _walking
	input.held_crouch = leader.sliding or leader.legs() is MotionCrouch
	_keep_pace(delta)
	move(want, GRIP, delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A follower with a beast's shape takes it to keep up once the leader has run a moment, and its
# own again a while after they stop (Wild Shape: the beast outruns the party's pace).
func _keep_pace(delta: float) -> void:
	if shape_kept == null or riding():
		return
	_hurried = _hurried + delta if leader.running else 0.0
	_eased = _eased + delta if not leader.running else 0.0
	if not shaped() and _hurried > SHIFT_AFTER and not swimming:
		take_shape(shape_kept)
	elif shaped() and _eased > SHIFT_BACK and not swimming:
		take_shape(null)
	pass

# Jumps a beat after the leader does, the further back in the trail the later, so the party
# springs up one after another.
func _on_leader_jumped() -> void:
	_echo(MotionInput.JUMP, Vector3.ZERO)
	pass

# Dashes a beat after the leader does, the same way, so the party keeps its shape through it.
func _on_leader_dashed(way: Vector3) -> void:
	_echo(MotionInput.DASH, way)
	pass

# Notes a press of the leader's to make its own a beat later, counted in physics ticks.
func _echo(action: StringName, way: Vector3) -> void:
	_echo_ticks.append(Engine.get_physics_frames()
			+ roundi(JUMP_LAG * float(place) * float(Engine.physics_ticks_per_second)))
	_echo_actions.append(action)
	_echo_ways.append(way)
	pass

# Presses whatever presses have come due (the leader's, a beat late, and its own dodges), on
# its own stamina; a follower that lingers lets them go by.
func _play_echoes() -> void:
	for index: int in range(_echo_ticks.size() - 1, -1, -1):
		if _echo_ticks[index] > Engine.get_physics_frames():
			continue
		if not lingering:
			press(_echo_actions[index], _echo_ways[index])
		_echo_ticks.remove_at(index)
		_echo_actions.remove_at(index)
		_echo_ways.remove_at(index)
	pass

# The foe a companion fights, if any: the one the leader is locked on, or the nearest foe of a
# pack that has come to blows, no further than `FIGHT_REACH` from the leader, so it never runs
# off after one. A creature that was called fights nothing yet, nor a companion told not to
# (`fights`).
func _foe_to_fight() -> Foe:
	if record == null or called != null or not fights:
		return null
	var aimed: Foe = leader.lock.target
	if aimed != null and is_instance_valid(aimed) and aimed.lockable():
		return aimed
	var found: Foe = null
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group(Foe.GROUP):
		var foe: Foe = node as Foe
		if foe == null or not foe.lockable() or not foe.fighting() \
				or foe.gap_to(leader) > FIGHT_REACH:
			continue
		var gap: float = foe.gap_to(self)
		if gap < nearest:
			nearest = gap
			found = foe
	return found

# Fights a foe by pressing what a player presses, through the same machines: it runs in to
# arm's length round whatever is in the way, turns to the foe and swings a burst of one to three
# of the combo, chaining them in their recoveries, then stands off a breath before the next.
func _fight(foe: Foe, delta: float) -> void:
	var toward: Vector3 = Walker.flat(foe.figure().global_position - global_position)
	var gap: float = toward.length()
	var way: Vector3 = toward.normalized() if gap > 0.01 else heading
	var swing: ActionAttack = actions.current_state as ActionAttack
	var want: Vector3 = Vector3.ZERO
	if swing == null and _was_swinging:
		_was_swinging = false
		if _burst_left <= 0:
			_breath = _rolls.randf_range(BREATH.x, BREATH.y)
	if _breath > 0.0 and swing == null:
		if gap < STAND_OFF:
			want = -way * leader.speed
	elif gap > SWING_REACH and swing == null:
		want = _steer(_around(way, delta)) * leader.speed * (RUN_SCALE if gap > RUN_FROM
				else 1.0)
	elif not input.buffer.has(MotionInput.ATTACK):
		if swing == null:
			face(way)
			if _burst_left <= 0:
				_burst_left = _rolls.randi_range(1, BURST_MOST)
			press(MotionInput.ATTACK)
			_burst_left -= 1
		elif swing.recovering() and _burst_left > 0:
			press(MotionInput.ATTACK)
			_burst_left -= 1
	_was_swinging = _was_swinging or swing != null
	running = gap > RUN_FROM and swing == null
	move(want, GRIP, delta)
	pass

# Starts or stops lingering: the follower's one pose of its own (Character.linger()), held on a
# loop for as long as it waits, and a way of its own to look; or none.
func _linger(on: bool) -> void:
	if on == lingering:
		return
	lingering = on
	if not on:
		body.rest(&"")
		return
	body.rest(record.linger() if record != null else RESTING_ANYWAY[0])
	_gaze = rotation.y + _rolls.randf_range(-GAZE_SWING, GAZE_SWING)
	pass

# Walks to its seat on the lift leg by leg of the way aboard and, once there, lingers at it facing
# its middle, riding along until let go.
func _keep_seat(delta: float) -> void:
	var away: Vector3 = Walker.flat(_ride.to_global(_way[_leg]) - global_position)
	while _leg < _way.size() - 1 and away.length() < LEG_NEAR:
		_leg += 1
		away = Walker.flat(_ride.to_global(_way[_leg]) - global_position)
	if not lingering and _leg == _way.size() - 1 and away.length() <= REST:
		_walking = false
		_linger(true)
		var inward: Vector3 = Walker.flat(_ride.global_position - global_position)
		_gaze = atan2(-inward.x, -inward.z)
	if lingering:
		move(Vector3.ZERO, GRIP, delta)
		_keep_to_itself(delta)
		return
	_walking = true
	running = false
	move(_steer(_around(away.normalized(), delta)) * minf(away.length() * GRIP,
			leader.speed * SPEED_EDGE), GRIP, delta)
	pass

# Keeps a lingering follower to itself, turning slowly toward the way it has chosen to look.
func _keep_to_itself(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _gaze, minf(FACE_RATE * delta, 1.0))
	heading = Walker.flat(-global_basis.z).normalized()
	pass

# The goal turned aside while a follower is detouring round something it walked into: stalled
# against it for a moment, it follows along it to whichever side is clearer, then tries again.
func _around(goal: Vector3, delta: float) -> Vector3:
	var pace: float = Walker.flat(velocity).length()
	_stalled = _stalled + delta if pace < STALL_PACE else 0.0
	if _stalled > STALL_TIME and _detour <= 0.0:
		var left: Vector3 = goal.rotated(Vector3.UP, PI * 0.5)
		_detour_side = 1.0 if _danger(left) <= _danger(-left) else -1.0
		_detour = DETOUR_TIME
		_stalled = 0.0
	if _detour <= 0.0:
		return goal
	_detour -= delta
	return goal.rotated(Vector3.UP, PI * 0.5 * _detour_side)

# The heading to walk toward a goal by, keeping clear of what is in the way (context steering):
# each of a dozen headings scores how far it leads toward the goal, less how much stands in its
# way, and the best one wins; none, when every heading forward is blocked.
func _steer(goal: Vector3) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var best_score: float = -INF
	for index: int in range(WAYS):
		var turn: float = TAU * float(index) / float(WAYS)
		var way: Vector3 = Vector3(cos(turn), 0.0, sin(turn))
		var interest: float = way.dot(goal)
		if interest < BACKWARD:
			continue
		var score: float = interest - _danger(way) * DANGER_WEIGHT
		if score > best_score:
			best_score = score
			best = way
	return best if best_score > GIVE_UP else Vector3.ZERO

# How much stands in the way of walking a heading, from 0 (clear) to 1: a wall or prop close
# ahead, ground that rises too sharply to climb or is too steep to stand on a step or two away,
# or someone of the party standing that way.
func _danger(way: Vector3) -> float:
	var danger: float = 0.0
	var from: Vector3 = global_position + Vector3.UP * PROBE_LIFT
	var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(), from, from + way * PROBE,
			PhysicsLayers.WORLD | PhysicsLayers.BARRIERS, get_rid())
	if hit != null:
		danger = 1.0 - from.distance_to(hit.get_position()) / PROBE
	if not swimming:
		for ahead: float in [FOOTING_NEAR, FOOTING_FAR]:
			if not _can_step(global_position + way * ahead, ahead):
				danger = maxf(danger, 1.0)
	for one: Node3D in _neighbours():
		var off: Vector3 = Walker.flat(one.global_position - global_position)
		var span: float = off.length()
		if span < KEEP_CLEAR and span > 0.01:
			danger = maxf(danger, maxf(way.dot(off / span), 0.0) * (1.0 - span / KEEP_CLEAR))
	return danger

# Whether the ground at a spot so far ahead can be walked onto from here: there is ground, it is
# not too steep to stand on, and it rises no more than a walker climbs over that distance.
func _can_step(spot: Vector3, ahead: float) -> bool:
	var floor_there: Vector3 = _floor_under(spot)
	if not floor_there.is_finite():
		return false
	return floor_there.y - global_position.y <= CLIMB_MOST * ahead + 0.1

# The leader and the other followers, whoever this one has to make room for.
func _neighbours() -> Array[Node3D]:
	var found: Array[Node3D] = []
	if is_instance_valid(leader):
		found.append(leader)
	for kin: Node in get_parent().get_children():
		var other: Follower = kin as Follower
		if other != null and other != self:
			found.append(other)
	return found

# Where the follower is set down for a place it is put at outright (its place behind the leader
# when the trail forms, after the lift, or when it was left hopelessly behind): on the floor there
# if its body fits there and the leader can see it from where they stand, else at the first spot
# that does toward or past the leader, leaving them personal room. The Tower's walls are
# shells, so a body set down inside one touches nothing, could never get out, and only the
# leader's line of sight tells it is there.
func _fitting(spot: Vector3) -> Vector3:
	var feet: CollisionShape3D = get_node(^"Feet") as CollisionShape3D
	var world: World3D = get_world_3d()
	var eye: Vector3 = leader.global_position + Vector3.UP * FIT_SIGHT
	for step: int in range(FIT_STEPS * 2 + 1):
		var toward: Vector3 = spot.lerp(leader.global_position, float(step) / float(FIT_STEPS))
		if Walker.flat(toward - leader.global_position).length() < PERSONAL:
			continue
		var floor_there: Vector3 = _grounded(toward, leader.global_position)
		var stood: Transform3D = Transform3D(Basis.IDENTITY, floor_there + feet.position
				+ Vector3.UP * FIT_LIFT)
		if not SpaceQuery.overlaps(world, feet.shape, stood, PhysicsLayers.WORLD, get_rid()) \
				and not SpaceQuery.blocked(world, eye, floor_there + Vector3.UP * FIT_SIGHT,
						PhysicsLayers.WORLD, get_rid(), leader.get_rid()):
			return floor_there
	return leader.global_position

# The spot on the floor under a place, falling back to the leader's ground.
func _grounded(at: Vector3, fallback: Vector3) -> Vector3:
	var floor_there: Vector3 = _floor_under(Vector3(at.x, fallback.y, at.z))
	if floor_there.is_finite():
		return floor_there
	floor_there = _floor_under(fallback)
	return floor_there if floor_there.is_finite() else fallback

# Where the floor below a point is, ignoring anything too steep to stand on; not finite
# (`Vector3.INF`) where there is none.
func _floor_under(at: Vector3) -> Vector3:
	var from: Vector3 = at + Vector3.UP * GROUND_LIFT
	var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(), from,
			from + Vector3.DOWN * (GROUND_LIFT + GROUND_DROP), Walker.FLOOR_MASK)
	if hit == null or hit.get_normal().y < GROUND_FLAT:
		return Vector3.INF
	return hit.get_position()
