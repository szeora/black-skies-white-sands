class_name BattleCamera
extends Camera3D

# The battle's one camera, always tied to a character: close over an acting ally's shoulder while
# their command screen is up, the screen just right of them, in the closest shot that keeps every
# enemy and their plate whole and clear of it (RoomShot, worked out again only when what it
# depends on changes); closer still behind their shoulder while they aim an action, as if helping
# them sight it, the aimed one straight ahead; right behind an ally running in to strike, and
# behind what a ranged action looses as it flies (`chase()`); over the shoulder of whoever acts
# while an action plays; in front of an acting foe with the party still in view; out wide for the
# walk-on; and, once the fight is over, in front of the winners, low and drifting slowly round
# them while they strike their poses. It leans toward whatever is aimed at, pushes in on a fall
# and shakes on a critical.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Shot { FIELD, SHOULDER, VICTORY }

# -------------------------------------------------------------------------------------------------

const EASE: float = 5.0
const CHASE_EASE: float = 10.0
const SHAKE_FALL: float = 1.2
const SHAKE_RATE: float = 30.0
const SHAKE_MOST: float = 0.15
const FOE_SHARE: float = 0.3
const NEAR_HALF: float = 0.5
const BLOCK_WIDE: float = 1.6
const BLOCK_LIFT: float = 0.6
const MARK_SHARE: float = 0.3
const ENTER_REACH: float = 24.0
const PUNCH_TIME: float = 0.5
const PUNCH_SHARE: float = 0.35
const GROUND_CLEARANCE: float = 1.0
const BODY_HALF: float = 0.5
const VICTORY_MARGIN: float = 1.5
const VICTORY_NEAREST: float = 4.0
const VICTORY_FARTHEST: float = 14.0
const VICTORY_HIGH: float = 1.5
const VICTORY_AIM: float = 1.0
const VICTORY_ASIDE: float = 0.3
const VICTORY_DRIFT: float = 0.25
const VICTORY_SETTLE: float = 4.0

# -------------------------------------------------------------------------------------------------

@export var focus: Vector3 = Vector3.ZERO
@export var yaw: float = -0.7
@export var pitch: float = 0.42
@export var distance: float = 50.0
@export var near_limit: float = 8.0
@export var far_limit: float = 64.0

# -------------------------------------------------------------------------------------------------

@export var over_back: float = 6.5
@export var over_high: float = 2.25
@export var over_side: float = 2.75
@export var over_ahead: float = 10.0
@export var over_aim: float = 1.5
@export var front_away: float = 16.0
@export var front_behind: float = 12.0
@export var front_high: float = 7.0

# -------------------------------------------------------------------------------------------------

@export var room_side: float = 1.75
@export var room_side_grow: float = 0.15
@export var room_high: float = 1.9
@export var room_high_grow: float = 0.25
@export var board_aside: float = 0.45
@export var board_rise: float = 1.55
@export var board_ahead: float = 0.6
@export var board_turn: float = 16.0

# -------------------------------------------------------------------------------------------------

@export var aim_back: float = 3.75
@export var aim_side: float = 1.75
@export var aim_high: float = 2.1
@export var aim_chest: float = 1.1

# -------------------------------------------------------------------------------------------------

@export var chase_back: float = 5.0
@export var chase_side: float = 1.0
@export var chase_high: float = 2.0
@export var shot_back: float = 2.5
@export var shot_high: float = 0.5

# -------------------------------------------------------------------------------------------------

var shot: Shot = Shot.FIELD
var subject: Entity = null
var toward: Vector3 = Vector3.INF
var marked: Vector3 = Vector3.INF
var browsing: bool = false
var aiming: bool = false

var _eye: Vector3 = Vector3.ZERO
var _aim: Vector3 = Vector3.ZERO
var _power: float = 0.0
var _clock: float = 0.0
var _punch_at: Vector3 = Vector3.INF
var _punch: float = 0.0
var _room: RoomShot = RoomShot.new()
var _room_used: Vector2 = Vector2.ZERO
var _room_key: int = 0
var _chased: Node3D = null
var _chase_at: Vector3 = Vector3.INF
var _chase_way: Vector3 = Vector3.FORWARD
var _rally: Vector3 = Vector3.ZERO
var _rally_way: Vector3 = Vector3.FORWARD
var _rally_reach: float = VICTORY_NEAREST
var _rally_clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Rides one unit's shoulder, leaning toward what they are aimed at.
func follow(unit: Entity, at: Vector3 = Vector3.INF) -> void:
	if unit == null or not unit.alive():
		frame_field()
		return
	shot = Shot.SHOULDER
	subject = unit
	toward = _local(at) if at.is_finite() else Vector3.INF
	pass

# Snaps the camera to the world camera's seat, so a fight opens from where the party stood.
func enter_from(seat: Transform3D) -> void:
	var stage: Node3D = _stage()
	_eye = stage.to_local(seat.origin) if stage != null else seat.origin
	var ahead: Vector3 = seat.origin - seat.basis.z * ENTER_REACH
	_aim = stage.to_local(ahead) if stage != null else ahead
	_place()
	pass

# Puts the camera at its goal at once rather than easing there.
func snap() -> void:
	var goal: PackedVector3Array = _goal()
	_eye = _punched(goal[0])
	_aim = goal[1]
	_place()
	pass

# Makes room for the command screen while it is up for an acting ally, framing the closest shot
# that keeps the enemies clear of it; or lets it go.
func browse(on: bool) -> void:
	browsing = on
	pass

# Draws in close behind the ally's shoulder while they aim an action, looking straight at whatever
# they aim at (follow() says what); or lets it go.
func take_aim(on: bool) -> void:
	aiming = on
	pass

# Rides right behind something as it moves toward a point, looking at that point past it: an
# ally running in to strike, or what a ranged action has loosed. It lets go with nothing to chase,
# or by itself once what it chased is gone.
func chase(what: Node3D, at: Vector3 = Vector3.INF) -> void:
	_chased = what
	_chase_at = _local(at) if at.is_finite() else Vector3.INF
	pass

# Whether the camera is riding behind something.
func chasing() -> bool:
	return is_instance_valid(_chased)

# How much of the command screen is in use, in its own pixels, so the shot keeps that much of it
# clear of the enemies.
func make_room(used: Vector2) -> void:
	_room_used = used
	pass

# Where the command screen stands, in the world: its top left corner, its right along x and its
# up along y, facing the camera along z.
func board_frame() -> Transform3D:
	_refresh_room()
	var stage: Node3D = _stage()
	return stage.global_transform * _room.board if stage != null else _room.board

# How many metres one of the command screen's pixels spans where it stands.
func board_metres() -> float:
	_refresh_room()
	return _room.metres

# Whether the room shot found a frame that keeps every enemy clear of the command screen.
func room_fits() -> bool:
	_refresh_room()
	return _room.fits

# Leans the shot toward a point, for whatever is being hovered.
func mark(point: Vector3) -> void:
	marked = _local(point) if point.is_finite() else Vector3.INF
	pass

# Pulls back to the wide shot of the whole court.
func frame_field(at: Vector3 = Vector3.ZERO) -> void:
	shot = Shot.FIELD
	subject = null
	toward = Vector3.INF
	focus = Vector3(at.x, 0.0, at.z)
	pass

# Cuts to the closing shot of a fight: in front of where the winners gather (`spots`, their feet
# in the world, facing `facing`, the way their line faces), as far out as frames them all with
# room either side, a little aside and a little above them, looking at their middles; it then
# drifts slowly round them. Framed on where they gather, not on where the last blow left them, so
# a winner still walking there walks into the shot rather than out of it. Returns where the
# camera sits, in the world, for them to turn and face.
func frame_victory(spots: PackedVector3Array, facing: Vector3) -> Vector3:
	var stage: Node3D = _stage()
	if spots.is_empty() or stage == null:
		frame_field()
		return global_position
	var middle: Vector3 = Vector3.ZERO
	for at: Vector3 in spots:
		middle += _local(at)
	middle /= float(spots.size())
	var way: Vector3 = _flat(stage.global_basis.inverse() * facing)
	_rally_way = way.normalized() if way.length() > 0.01 else Vector3.RIGHT
	var across: Vector3 = _rally_way.cross(Vector3.UP)
	var half: float = 0.0
	for at: Vector3 in spots:
		half = maxf(half, absf((_local(at) - middle).dot(across)))
	var view: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() \
			else Vector2(16.0, 9.0)
	var wide: float = atan(tan(deg_to_rad(fov) * 0.5) * view.x / maxf(view.y, 1.0))
	_rally = middle
	_rally_reach = clampf((half + VICTORY_MARGIN) / tan(wide), VICTORY_NEAREST,
			VICTORY_FARTHEST)
	_rally_clock = 0.0
	shot = Shot.VICTORY
	subject = null
	toward = Vector3.INF
	chase(null)
	snap()
	return stage.to_global(_victory_shot()[0])

# Pushes the shot in toward a point for a moment, which is what a kill gets.
func punch(point: Vector3, time: float = PUNCH_TIME) -> void:
	if not point.is_finite():
		return
	_punch_at = _local(point)
	_punch = maxf(_punch, time)
	pass

# Shakes the camera, unless the player has turned shake off.
func jolt(power: float) -> void:
	if not Settings.screen_shake:
		return
	_power = minf(_power + power, SHAKE_MOST)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Puts the camera at its goal at once rather than easing in from nowhere.
func _ready() -> void:
	snap()
	pass

# Eases the seat and the aim toward their goals, and runs the shake and the punch down.
func _process(delta: float) -> void:
	var glide: float = clampf((CHASE_EASE if chasing() else EASE) * delta, 0.0, 1.0)
	var goal: PackedVector3Array = _goal()
	_eye = _eye.lerp(_punched(goal[0]), glide)
	_aim = _aim.lerp(goal[1], glide)
	_power = maxf(_power - SHAKE_FALL * delta, 0.0)
	_punch = maxf(_punch - delta, 0.0)
	_rally_clock += delta
	_clock += delta * SHAKE_RATE
	_place()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The seat and the aim the camera eases toward, before the shake and the punch: the aiming shot
# while an ally aims, the room shot while their command screen is up, the plain shot otherwise.
func _goal() -> PackedVector3Array:
	if chasing():
		return _chase_shot()
	if shot == Shot.VICTORY:
		return _victory_shot()
	if aiming and _over_ally():
		return _aim_shot()
	if _making_room():
		return _room_shot()
	var aim: Vector3 = _aim_goal()
	return PackedVector3Array([_seat_goal(aim), aim])

# Whether the shot makes room for the command screen: over an ally's shoulder with it up.
func _making_room() -> bool:
	return browsing and _over_ally()

# Whether the shot rides an ally's shoulder.
func _over_ally() -> bool:
	return shot == Shot.SHOULDER and is_instance_valid(subject) \
			and subject.team == Entity.Team.ALLY

# The shot behind what is being chased: a body from `chase_back` behind, `chase_side` to its right
# and `chase_high` up; anything else (a bolt in flight) from `shot_back` behind and `shot_high`
# over it; both looking at the chest of where it is headed. The way it is headed is kept once it
# is all but there, so the shot does not spin as it arrives.
func _chase_shot() -> PackedVector3Array:
	var here: Vector3 = _local(_chased.global_position)
	var at: Vector3 = _chase_at if _chase_at.is_finite() else here + _chase_way * over_ahead
	var way: Vector3 = _flat(at - here)
	if way.length() > 0.5:
		_chase_way = way.normalized()
	var body: bool = _chased is Entity
	var seat: Vector3 = here - _chase_way * (chase_back if body else shot_back) \
			+ Vector3.UP * (chase_high + _lift(_chased as Entity) if body else shot_high)
	if body:
		seat += _chase_way.cross(Vector3.UP) * chase_side
	return PackedVector3Array([seat, Vector3(at.x, at.y + (aim_chest if body else 0.0), at.z)])

# The closing shot: `_rally_reach` out in front of the winners and `VICTORY_ASIDE` of it to one
# side, `VICTORY_HIGH` over their feet, looking `VICTORY_AIM` over them; it swings round them by
# up to `VICTORY_DRIFT` of a radian, easing to a stop over `VICTORY_SETTLE` seconds, so the shot is
# never quite still.
func _victory_shot() -> PackedVector3Array:
	var swing: float = VICTORY_DRIFT * (1.0 - exp(-_rally_clock / VICTORY_SETTLE)) \
			- VICTORY_DRIFT * 0.5
	var way: Vector3 = (_rally_way + _rally_way.cross(Vector3.UP) * VICTORY_ASIDE) \
			.normalized().rotated(Vector3.UP, swing)
	var seat: Vector3 = _rally + way * _rally_reach + Vector3.UP * VICTORY_HIGH
	return PackedVector3Array([seat, _rally + Vector3.UP * VICTORY_AIM])

# The shot while an ally aims: `aim_back` behind them, `aim_side` to their right and `aim_high`
# up, looking straight at the chest of whatever they aim at, so it stands in the middle of the
# frame just past their shoulder.
func _aim_shot() -> PackedVector3Array:
	var here: Vector3 = _local(subject.global_position)
	var at: Vector3 = toward if toward.is_finite() else here + _facing(subject) * over_ahead
	var way: Vector3 = _flat(at - here)
	if way.length() < 0.01:
		way = _facing(subject)
	way = way.normalized()
	var seat: Vector3 = here - way * aim_back + way.cross(Vector3.UP) * aim_side \
			+ Vector3.UP * (aim_high + _lift(subject))
	return PackedVector3Array([seat, Vector3(at.x, at.y + aim_chest, at.z)])

# The room shot's seat and aim, worked out again only when something it depends on has changed:
# the ally, what they face, how much of the screen is in use, the lens, the window, and where
# each enemy and ally stands and how big their plates are.
func _room_shot() -> PackedVector3Array:
	_refresh_room()
	return PackedVector3Array([_room.seat, _room.aim])

# Hands the room shot what it frames and solves it, when that has changed since the last solve.
func _refresh_room() -> void:
	if not _making_room():
		return
	var here: Vector3 = _local(subject.global_position)
	var way: Vector3 = _flat(toward - here) if toward.is_finite() else _facing(subject)
	if way.length() < 0.01:
		way = _facing(subject)
	var view: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() \
			else _room.frame
	var feet: PackedVector3Array = []
	var heights: PackedFloat32Array = []
	var halves: PackedFloat32Array = []
	var labels: PackedVector2Array = []
	var mates: PackedVector3Array = []
	var stage: Battle = _stage() as Battle
	if stage != null:
		for one: Entity in stage.units():
			if one == subject or not one.alive() or not one.visible:
				continue
			var at: Vector3 = _local(one.global_position)
			if not one.hostile(subject):
				mates.append(at + Vector3.UP * one.height() * RoomShot.CHEST_SHARE)
				continue
			feet.append(at)
			heights.append(one.height())
			halves.append(BODY_HALF * one.stature())
			labels.append(one.view.label_extent() if one.view != null else Vector2.ZERO)
	var key: int = hash([subject.get_instance_id(), here.snapped(Vector3.ONE * 0.05),
			way.normalized().snapped(Vector3.ONE * 0.01), _room_used, view, fov, feet, labels,
			mates])
	if key == _room_key:
		return
	_room_key = key
	_room.here = here
	_room.stature = subject.height()
	_room.way = way.normalized()
	_room.foe_feet = feet
	_room.foe_heights = heights
	_room.foe_halves = halves
	_room.foe_labels = labels
	_room.mates = mates
	_room.board_used = _room_used
	_room.frame = view
	_room.fov = fov
	_room.side = room_side
	_room.side_grow = room_side_grow
	_room.high = room_high
	_room.high_grow = room_high_grow
	_room.board_aside = board_aside
	_room.board_rise = board_rise
	_room.board_ahead = board_ahead
	_room.board_turn = board_turn
	_room.solve()
	pass

# A seat pulled part of the way toward a punched-at point.
func _punched(seat: Vector3) -> Vector3:
	if _punch <= 0.0 or not _punch_at.is_finite():
		return seat
	var share: float = PUNCH_SHARE * clampf(_punch / PUNCH_TIME, 0.0, 1.0)
	return seat.lerp(Vector3(_punch_at.x, seat.y, _punch_at.z), share)

# The seat itself: over an ally's shoulder, in front of a foe, or out on the wide shot. The aim
# is passed in because _process needs it too, and working it out twice a frame is wasted.
func _seat_goal(aim: Vector3) -> Vector3:
	if shot == Shot.SHOULDER and is_instance_valid(subject):
		var here: Vector3 = _local(subject.global_position)
		var way: Vector3 = _flat(aim - here)
		if way.length() < 0.01:
			way = _facing(subject)
		way = way.normalized()
		if subject.team != Entity.Team.ALLY:
			var span: float = _flat(toward - here).length() if toward.is_finite() \
					else front_away
			var back: float = clampf(span + front_behind, front_away, far_limit)
			var seat: Vector3 = here + way * back + Vector3.UP * front_high \
					+ way.cross(Vector3.UP) * over_side
			seat.y += _clearance(subject, seat, here)
			return seat
		return here - way * over_back + Vector3.UP * (over_high + _lift(subject)) \
				+ way.cross(Vector3.UP) * over_side
	var away: float = clampf(distance, near_limit, far_limit)
	return focus + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * away

# What the camera looks at: the subject, leaned toward their target and the hovered mark.
func _aim_goal() -> Vector3:
	var goal: Vector3 = focus
	if shot == Shot.SHOULDER and is_instance_valid(subject):
		var here: Vector3 = _local(subject.global_position) + Vector3.UP * over_aim
		if subject.team != Entity.Team.ALLY:
			goal = here.lerp(Vector3(toward.x, here.y, toward.z), FOE_SHARE) \
					if toward.is_finite() else here
		else:
			var aimed_at: Vector3 = toward if toward.is_finite() \
					else here + _facing(subject) * over_ahead
			var ahead: Vector3 = _flat(aimed_at - here)
			if ahead.length() < 0.01:
				ahead = _facing(subject)
			goal = here + ahead.normalized() * over_ahead
	if marked.is_finite():
		goal = goal.lerp(Vector3(marked.x, goal.y, marked.z), MARK_SHARE)
	return goal

# How much higher than a body on its own feet a unit's head is carried, which the shots over
# its shoulder rise by: a rider's seat on their mount, and nothing for anyone on foot.
func _lift(unit: Entity) -> float:
	if unit == null or not is_instance_valid(unit) or unit.view == null:
		return 0.0
	return unit.view.body.lift()

# How far to lift the shot so a taller body between camera and subject does not block it.
func _clearance(body: Entity, eye: Vector3, aim: Vector3) -> float:
	var stage: Battle = _stage() as Battle
	if stage == null:
		return 0.0
	var from: Vector2 = Vector2(eye.x, eye.z)
	var span: Vector2 = Vector2(aim.x, aim.z) - from
	var reach: float = span.length()
	if reach < 0.01:
		return 0.0
	var way: Vector2 = span / reach
	var lift: float = 0.0
	for one: Entity in stage.units():
		if one == body or not one.visible:
			continue
		var at: Vector3 = _local(one.global_position)
		var along: float = (Vector2(at.x, at.z) - from).dot(way)
		if along <= reach * NEAR_HALF or along >= reach:
			continue
		var aside: float = (Vector2(at.x, at.z) - from - way * along).length()
		if aside > BLOCK_WIDE * one.stature():
			continue
		lift = maxf(lift, maxf(one.height() - body.height(), 0.0) + BLOCK_LIFT)
	return lift

# A direction with its height dropped.
func _flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)

# The direction a unit is facing.
func _facing(unit: Entity) -> Vector3:
	return Vector3(-sin(unit.rotation.y), 0.0, -cos(unit.rotation.y))

# A world point in the battle stage's own space, since the stage is rotated to the world.
func _local(point: Vector3) -> Vector3:
	var stage: Node3D = _stage()
	return stage.to_local(point) if stage != null else point

# Puts the camera at its eased seat with the shake applied, never under the ground nor under
# any water there, looking at its eased aim. A fight on the dunes can put a seat inside a rise
# behind the party, or out over a pool beside it.
func _place() -> void:
	var shake: Vector3 = Vector3(sin(_clock * 1.7), cos(_clock * 2.3), sin(_clock * 1.3)) * _power
	position = _eye + shake
	if is_inside_tree():
		var floor_height: float = GroundRay.point_below(get_world_3d(), global_position).y
		var water: Vector2 = WaterBody.deepest_at(get_tree(), global_position.x,
				global_position.z)
		if water.y > 0.0:
			floor_height = maxf(floor_height, water.x)
		if global_position.y < floor_height + GROUND_CLEARANCE:
			global_position.y = floor_height + GROUND_CLEARANCE
	var stage: Node3D = _stage()
	var aim: Vector3 = _aim + shake * 0.5
	look_at(stage.to_global(aim) if stage != null else aim, Vector3.UP)
	pass

# The battle node this camera sits under.
func _stage() -> Node3D:
	return get_parent_node_3d()
