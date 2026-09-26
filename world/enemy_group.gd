class_name EnemyGroup
extends Node3D

# A pack of foes out in the world (GAME.md, Encounters). It travels together, the way the party
# does: it wanders round where it was placed, or walks a patrol route when it has Marker3D
# waypoints for children. It sees in a cone in front of it and nothing behind it, so the party
# can walk up on it unseen; once it has noticed the party it runs at them, and gives up when they
# have been out of sight a while or it has strayed too far from home. Touching starts the fight,
# and who was caught unaware decides the ambush: a pack that never noticed the party is ambushed
# by it, and a pack that ran the party down ambushes them.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal engaged(group: EnemyGroup, ambush: BattleRequest.Ambush)

# -------------------------------------------------------------------------------------------------

enum Mood { CALM, ALERT, CHASE, RETURN }

const FIGURE: PackedScene = preload("res://characters/avatar.tscn")
const SPACING: float = 2.0
const ROW_GAP: float = 2.0
const TURN_RATE: float = 6.0
const ARRIVE: float = 0.6
const PAUSE_SHORTEST: float = 1.5
const PAUSE_LONGEST: float = 4.0
const WAYPOINT_PREFIX: String = "Waypoint"

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var encounter: Encounter = null
@export var sight_range: float = 12.0
@export var sight_angle: float = 120.0
@export var touch_range: float = 1.6
@export var wander_radius: float = 8.0
@export var walk_speed: float = 1.5
@export var chase_speed: float = 5.5
@export var leash: float = 32.0
@export var alert_time: float = 0.75
@export var lost_time: float = 3.0

# -------------------------------------------------------------------------------------------------

var quarry: PlayerBody = null
var ground: Terrain = null
var walkable: Callable = Callable()
var figures: Array[Avatar] = []
var mood: Mood = Mood.CALM
var home: Vector3 = Vector3.ZERO

var _goal: Vector3 = Vector3.INF
var _pause: float = 0.0
var _clock: float = 0.0
var _unseen: float = 0.0
var _heading: float = 0.0
var _route: PackedVector3Array = PackedVector3Array()
var _leg: int = 0
var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()

# =================================================================================================
# METHODS
# =================================================================================================

# Names the player body this pack watches for, the ground it walks on, and a test for where it
# may walk.
func watch(target: PlayerBody, floor_under: Terrain = null, may_walk: Callable = Callable()) \
		-> void:
	quarry = target
	ground = floor_under
	walkable = may_walk
	pass

# The flat distance from the pack to a point, ignoring height.
func gap_to(point: Vector3) -> float:
	return Walker.flat(point - global_position).length()

# Whether the pack can see a point: in range, inside its cone of sight.
func sees(point: Vector3) -> bool:
	var way: Vector3 = Walker.flat(point - global_position)
	var gap: float = way.length()
	if gap > sight_range or gap < 0.01:
		return false
	var facing: Vector3 = Vector3(-sin(_heading), 0.0, -cos(_heading))
	return facing.angle_to(way.normalized()) <= deg_to_rad(sight_angle) * 0.5

# Who is caught unaware if the pack and the party touch now: the pack while it has not noticed
# them, the party while the pack is running them down, and nobody in between.
func ambush_now() -> BattleRequest.Ambush:
	match mood:
		Mood.CALM, Mood.RETURN:
			return BattleRequest.Ambush.PARTY
		Mood.CHASE:
			return BattleRequest.Ambush.FOES
	return BattleRequest.Ambush.NONE

# Where each foe stands, in the encounter's order (its Nightmares, then its villains), which is
# where each walks on to the battlefield from.
func spots() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for figure: Avatar in figures:
		found.append(figure.global_position)
	return found

# Sets the pack down on the ground where it stands, each figure under its own feet.
func settle(floor_under: Terrain) -> void:
	ground = floor_under
	global_position = floor_under.ground_at(global_position)
	for figure: Avatar in figures:
		figure.global_position = floor_under.ground_at(figure.global_position)
		figure.reset_physics_interpolation()
	reset_physics_interpolation()
	pass

# Sends the pack back to calm at home, as after a fight elsewhere.
func calm() -> void:
	mood = Mood.RETURN
	_unseen = 0.0
	pass

# Fades every figure together.
func set_alpha(alpha: float) -> void:
	for figure: Avatar in figures:
		figure.set_alpha(alpha)
	pass

# How faded the pack is, 1.0 being solid.
func faded() -> float:
	return figures[0].faded() if not figures.is_empty() else 1.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands one figure for every foe of the encounter, learns its route, and seeds its wandering.
func _ready() -> void:
	home = global_position
	_heading = rotation.y
	_rolls.seed = hash(String(key))
	for child: Node in get_children():
		var mark: Marker3D = child as Marker3D
		if mark != null and String(mark.name).begins_with(WAYPOINT_PREFIX):
			_route.append(mark.global_position)
	if encounter == null:
		return
	var roll: Array[Resource] = []
	for one: Nightmare in encounter.foes:
		roll.append(one)
	for one: Character in encounter.villains:
		roll.append(one)
	for index: int in range(roll.size()):
		var figure: Avatar = FIGURE.instantiate() as Avatar
		figure.name = "Figure%d" % (index + 1)
		add_child(figure)
		figure.position = _slot(index, roll.size(), roll[index])
		var beast: Nightmare = roll[index] as Nightmare
		if beast != null:
			figure.set_tint(beast.tint)
			figure.scale = Vector3.ONE * beast.stature
		else:
			figure.dress(roll[index] as Character)
		figures.append(figure)
	pass

# Wanders, patrols, notices, chases or heads home, and starts the fight on touching the party.
func _physics_process(delta: float) -> void:
	if quarry == null:
		return
	var target: Vector3 = quarry.global_position
	var seen: bool = quarry.touchable() and sees(target)
	match mood:
		Mood.CALM:
			if seen:
				_notice()
			else:
				_roam(delta)
		Mood.ALERT:
			_face(target, delta)
			_clock += delta
			if _clock >= alert_time:
				mood = Mood.CHASE
		Mood.CHASE:
			_unseen = 0.0 if seen else _unseen + delta
			if _unseen > lost_time or gap_to(home) > leash or not quarry.touchable():
				mood = Mood.RETURN
			else:
				_walk_to(target, chase_speed, delta)
		Mood.RETURN:
			if seen and gap_to(home) < leash * 0.5:
				_notice()
			elif _walk_to(home, walk_speed, delta):
				mood = Mood.CALM
	if quarry.touchable() and _touching(target):
		engaged.emit(self, ambush_now())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The pack has seen the party: it turns to them and stops a beat before it runs.
func _notice() -> void:
	mood = Mood.ALERT
	_clock = 0.0
	_unseen = 0.0
	for figure: Avatar in figures:
		figure.react(&"grim")
	pass

# Walks the patrol route leg by leg, or wanders to a spot near home and waits there a while.
func _roam(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		return
	if not _goal.is_finite():
		_goal = _next_goal()
	if _walk_to(_goal, walk_speed, delta):
		_goal = Vector3.INF
		_pause = _rolls.randf_range(PAUSE_SHORTEST, PAUSE_LONGEST)
	pass

# The next place to walk: the next waypoint of the route, or a spot within the wander radius.
func _next_goal() -> Vector3:
	if not _route.is_empty():
		_leg = (_leg + 1) % _route.size()
		return _route[_leg]
	var turn: float = _rolls.randf() * TAU
	var far: float = sqrt(_rolls.randf()) * wander_radius
	return home + Vector3(cos(turn), 0.0, sin(turn)) * far

# Takes one step toward a point at a pace, turning to face the way it goes and keeping to the
# ground, and says whether it has arrived. A step onto ground it may not walk is not taken.
func _walk_to(point: Vector3, pace: float, delta: float) -> bool:
	var way: Vector3 = Walker.flat(point - global_position)
	if way.length() <= ARRIVE:
		return true
	_face(point, delta)
	var step: Vector3 = way.normalized() * minf(pace * delta, way.length())
	var next: Vector3 = global_position + step
	if walkable.is_valid() and not walkable.call(next):
		_goal = Vector3.INF
		return true
	if ground != null:
		next = ground.ground_at(next)
	global_position = next
	for figure: Avatar in figures:
		if ground != null:
			figure.global_position.y = ground.ground_at(figure.global_position).y
	return false

# Eases the whole pack round to face a point.
func _face(point: Vector3, delta: float) -> void:
	var way: Vector3 = Walker.flat(point - global_position)
	if way.length() < 0.01:
		return
	_heading = lerp_angle(_heading, atan2(-way.x, -way.z), minf(TURN_RATE * delta, 1.0))
	rotation.y = _heading
	pass

# Whether any figure of the pack stands within touching distance of a point.
func _touching(point: Vector3) -> bool:
	for figure: Avatar in figures:
		if Walker.flat(point - figure.global_position).length() <= touch_range:
			return true
	return gap_to(point) <= touch_range

# Where one foe walks in the pack's own frame: the leader at the front, the rest in a loose wedge
# behind it, spaced by how big each stands.
func _slot(index: int, count: int, one: Resource) -> Vector3:
	if index == 0 or count <= 1:
		return Vector3.ZERO
	var beast: Nightmare = one as Nightmare
	var wide: float = SPACING * (beast.stature if beast != null else 1.0)
	var row: int = int((index + 1) / 2)
	var side: float = -1.0 if index % 2 == 1 else 1.0
	return Vector3(side * wide * 0.75, 0.0, float(row) * ROW_GAP)
