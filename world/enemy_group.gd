class_name EnemyGroup
extends Node3D

# A band of foes out in the world (GAME.md, Encounters). This node is the band's home and what
# its foes share, and never moves: every foe is a body of its own (Foe) that walks, turns and
# fights for itself, so one of them turning swings nobody else. The band decides what they do
# together: it wanders round home or walks a patrol route of Marker3D waypoints, its first foe
# leading and the rest keeping places behind it; it sees in a cone ahead of its leader, past
# nothing solid, and hears whoever of the party moves loudly near it; once it has noticed them
# it runs them down, shouting other bands near awake, and gives up when they have been out of
# sight and hearing a while or it has strayed too far from home. Fought by a touch (the fight
# of turns) touching starts the fight; fought with blows it comes to blows instead
# (`fighting()`), and from then each foe fights on its own.
#
# A band can lie in wait instead (`dormant`), the way the reference project's golems do: each of
# its foes lies as a boulder (`guise`) among the rocks round it, neither moving nor seen on the
# map, with only a slow breath to give it away. When the party comes within `rouse_range` the
# boulders shake and rise, which nothing interrupts, and the foes stand up where they lay and run
# the party down. Once it has walked home again it lies back down.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal engaged(group: EnemyGroup)
signal fallen(group: EnemyGroup)

# -------------------------------------------------------------------------------------------------

enum Mood { CALM, ALERT, CHASE, RETURN, DORMANT, ROUSING, FALLEN }

const FOE: String = "res://world/foe.tscn"
const GROUP: StringName = &"bands"
const ENGAGE: float = 8.0
const SPACING: float = 2.0
const ROW_GAP: float = 2.0
const ARRIVE: float = 0.6
const PAUSE_SHORTEST: float = 1.5
const PAUSE_LONGEST: float = 4.0
const WAYPOINT_PREFIX: String = "Waypoint"
const GUISE_SUNK: float = 0.25
const RISE: float = 0.7
const SHAKE: float = 0.12
const BREATH: float = 0.025
const BREATH_RATE: float = 1.3
const EYES: float = 1.5
const SIGHT_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.GROUND
const AWAKE: float = 96.0

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var encounter: Encounter = null
@export var sight_range: float = 20.0
@export var sight_angle: float = 160.0
@export var hearing: float = 1.0
@export var shout_range: float = 24.0
@export var touch_range: float = 1.6
@export var wander_radius: float = 8.0
@export var walk_speed: float = 1.5
@export var chase_speed: float = 5.5
@export var leash: float = 32.0
@export var alert_time: float = 0.75
@export var lost_time: float = 3.0

@export_group("Lying in wait")
@export var dormant: bool = false
@export var guise: PackedScene = null
@export var guise_size: float = 1.4
@export var rouse_range: float = 7.0
@export var rouse_time: float = 1.25

# -------------------------------------------------------------------------------------------------

var quarry: PlayerBody = null
var ground: Terrain = null
var walkable: Callable = Callable()
var figures: Array[Avatar] = []
var foes: Array[Foe] = []
var hittable: bool = false
var mood: Mood = Mood.CALM
var home: Vector3 = Vector3.ZERO
var march_to: Vector3 = Vector3.INF
var march_pace: float = 0.0
var look_to: Vector3 = Vector3.INF
var rolls: RandomNumberGenerator = RandomNumberGenerator.new()

var _goal: Vector3 = Vector3.INF
var _pause: float = 0.0
var _clock: float = 0.0
var _unseen: float = 0.0
var _route: PackedVector3Array = PackedVector3Array()
var _leg: int = 0
var _guises: Array[MeshInstance3D] = []
var _rests: Array[Transform3D] = []
var _rousing: float = 0.0
var _held: bool = false
var _turn: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Names the player body this band watches for, the ground it walks on, and a test for where it
# may walk.
func watch(target: PlayerBody, floor_under: Terrain = null, may_walk: Callable = Callable()) \
		-> void:
	quarry = target
	ground = floor_under
	walkable = may_walk
	pass

# The foe the rest of the band keeps behind: the first still standing, or none.
func leader() -> Foe:
	return foes[0] if not foes.is_empty() else null

# Where the band is: where its leader stands, or its home with nobody left.
func where() -> Vector3:
	var first: Foe = leader()
	return first.global_position if first != null else home

# The way the band faces on the level: the way its leader does.
func facing() -> Vector3:
	var first: Foe = leader()
	var turn: float = first.rotation.y if first != null else rotation.y
	return Vector3(-sin(turn), 0.0, -cos(turn))

# The flat distance from the band to a point, ignoring height.
func gap_to(point: Vector3) -> float:
	return Walker.flat(point - where()).length()

# Whether the band can see a point: in range, inside its cone of sight, with nothing solid
# between its leader's eyes and it.
func sees(point: Vector3) -> bool:
	var way: Vector3 = Walker.flat(point - where())
	var gap: float = way.length()
	if gap > sight_range or gap < 0.01:
		return false
	if facing().angle_to(way.normalized()) > deg_to_rad(sight_angle) * 0.5:
		return false
	return not SpaceQuery.blocked(get_world_3d(), where() + Vector3.UP * EYES,
			point + Vector3.UP * EYES, SIGHT_MASK)

# Whether the band can hear a walker: near enough for how loudly it moves.
func hears(one: Walker) -> bool:
	return one.loudness() * hearing >= gap_to(one.global_position)

# Everyone of the party a band may notice or fight: the walkers with a Character behind them,
# on their feet and in the world.
func party() -> Array[Walker]:
	var found: Array[Walker] = []
	for node: Node in get_tree().get_nodes_in_group(Walker.GROUP):
		var one: Walker = node as Walker
		if one != null and one.record != null and not one.down and one.is_visible_in_tree():
			found.append(one)
	return found

# Where each foe stands, in the encounter's order (its Nightmares, then its villains), which is
# where each walks on to the battlefield from.
func spots() -> PackedVector3Array:
	var found: PackedVector3Array = PackedVector3Array()
	for foe: Foe in foes:
		found.append(foe.global_position)
	return found

# Where a foe of the band belongs while the band keeps together: the leader where the band is
# marching (or where it stands), each of the rest at its place in the wedge behind the leader,
# turned the way the band last marched: never as the leader happens to face, so a leader
# turning to look at something swings nobody round it.
func slot_of(foe: Foe) -> Vector3:
	var index: int = foes.find(foe)
	var first: Foe = leader()
	if index <= 0 or first == null:
		return march_to if march_to.is_finite() else foe.global_position
	return first.global_position + _slot(index, foes.size(), null).rotated(Vector3.UP, _turn)

# Sets the band down on the ground where it stands, each foe under its own feet.
func settle(floor_under: Terrain) -> void:
	ground = floor_under
	global_position = floor_under.ground_at(global_position)
	home = global_position
	for foe: Foe in foes:
		foe.global_position = floor_under.ground_at(foe.global_position)
		foe.reset_physics_interpolation()
	if mood == Mood.DORMANT:
		_disguise()
	pass

# Says whether the party fights this band where it stands, with blows (the action RPG), or by
# touching it, which starts a fight of turns. Fought with blows, its foes can be struck and
# strike back, and it falls once they all have.
func set_hittable(on: bool) -> void:
	hittable = on
	pass

# Whether the band has come to blows with the party: fought with blows (not by a touch),
# running them down, and within `ENGAGE` of one of them. From then each of its foes leaves its
# place to fight on its own (Foe); it is a band on the march again only once it loses them or
# gives up.
func fighting() -> bool:
	if not hittable or mood != Mood.CHASE or _held:
		return false
	for one: Walker in party():
		if gap_to(one.global_position) <= ENGAGE:
			return true
	return false

# Whether the band's foes have anything to do: something of the party is near, or the band is
# no longer calm. A band far from everyone stands still, costing nothing.
func awake() -> bool:
	return mood != Mood.CALM or (quarry != null
			and gap_to(quarry.global_position) <= AWAKE)

# Holds the band where it stands, or lets it go on: held, it neither wanders, notices, chases
# nor touches the party; only a band lying in wait goes on breathing. The pause overlay holds
# every band (Roberto, October 2026: opening it should feel a pause, though the world's air
# goes on moving).
func hold(on: bool) -> void:
	_held = on
	pass

# Whether the band is held where it stands.
func held() -> bool:
	return _held

# Sends the band back to calm at home, as after a fight elsewhere.
func calm() -> void:
	mood = Mood.RETURN
	_unseen = 0.0
	pass

# The band has noticed the party: it turns to them and stops a beat before it runs. Seen,
# heard, struck or shouted awake, it is the same.
func notice() -> void:
	if mood != Mood.CALM and mood != Mood.RETURN:
		return
	mood = Mood.ALERT
	_clock = 0.0
	_unseen = 0.0
	march_to = Vector3.INF
	for foe: Foe in foes:
		foe.body.react(&"grim")
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands one foe for every foe of the encounter, each a body of its own at its place in the
# wedge, learns the band's route, and seeds its luck.
func _ready() -> void:
	add_to_group(GROUP)
	home = global_position
	_turn = rotation.y
	rolls.seed = hash(String(key))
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
		var foe: Foe = (load(FOE) as PackedScene).instantiate() as Foe
		foe.name = "Foe%d" % (index + 1)
		add_child(foe)
		foe.global_position = global_position + _slot(index, roll.size(), roll[index]) \
				.rotated(Vector3.UP, rotation.y)
		foe.rotation.y = 0.0
		foe.setup(roll[index], self)
		foe.struck.connect(_on_foe_struck)
		foe.fell.connect(_on_foe_fell)
		foes.append(foe)
		figures.append(foe.body)
	if dormant:
		_make_guises()
		_disguise()
	pass

# Decides what the band does together: wandering or patrolling, going to look at a noise,
# noticing, running the party down, heading home; where its leader is to march and how fast
# (`march_to`, `march_pace`) and where its foes are to look (`look_to`), which each foe then
# does on its own feet; and starts the fight of turns on touching the party, where a touch is
# how it is fought. Held, it only breathes where it lies in wait; fallen, it does nothing more.
func _physics_process(delta: float) -> void:
	if quarry == null or mood == Mood.FALLEN:
		return
	var standing: bool = hittable and not _held and mood != Mood.DORMANT \
			and mood != Mood.ROUSING
	for foe: Foe in foes:
		foe.set_hittable(standing)
	if _held:
		march_to = Vector3.INF
		if mood == Mood.DORMANT:
			_breathe()
		return
	var target: Vector3 = quarry.global_position
	var seen: bool = false
	var heard: Vector3 = Vector3.INF
	if quarry.touchable() and awake():
		for one: Walker in party():
			seen = seen or sees(one.global_position)
			if hittable and hears(one):
				heard = one.global_position
		if not hittable:
			seen = sees(target)
	look_to = Vector3.INF
	match mood:
		Mood.DORMANT:
			_breathe()
			if quarry.touchable() and gap_to(target) <= rouse_range:
				_rouse()
		Mood.ROUSING:
			_rousing += delta
			_shake()
			if _rousing >= rouse_time:
				_stand_up()
		Mood.CALM:
			if seen:
				notice()
			elif heard.is_finite():
				_goal = heard
				_pause = 0.0
				_roam(delta)
			else:
				_roam(delta)
		Mood.ALERT:
			look_to = target
			_clock += delta
			if _clock >= alert_time:
				mood = Mood.CHASE
				_shout()
		Mood.CHASE:
			_unseen = 0.0 if seen or heard.is_finite() else _unseen + delta
			look_to = target
			if _unseen > lost_time or gap_to(home) > leash or not quarry.touchable():
				mood = Mood.RETURN
			elif fighting():
				march_to = Vector3.INF
			else:
				_march(target, chase_speed)
		Mood.RETURN:
			if seen and gap_to(home) < leash * 0.5:
				notice()
			elif _march(home, walk_speed):
				mood = Mood.CALM
				march_to = Vector3.INF
				if dormant:
					_disguise()
	if not hittable and quarry.touchable() and _touching(target):
		engaged.emit(self)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Rouses every calm band within a shout of this one, as it sets off after the party.
func _shout() -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var other: EnemyGroup = node as EnemyGroup
		if other != null and other != self and other.hittable and not other.dormant \
				and other.gap_to(where()) <= shout_range:
			other.notice()
	pass

# Walks the patrol route leg by leg, or wanders to a spot near home and waits there a while;
# or to where a noise came from.
func _roam(delta: float) -> void:
	if _pause > 0.0:
		_pause -= delta
		march_to = Vector3.INF
		return
	if not _goal.is_finite():
		_goal = _next_goal()
	if _march(_goal, walk_speed):
		_goal = Vector3.INF
		march_to = Vector3.INF
		_pause = rolls.randf_range(PAUSE_SHORTEST, PAUSE_LONGEST)
	pass

# The next place to walk: the next waypoint of the route, or a spot within the wander radius.
func _next_goal() -> Vector3:
	if not _route.is_empty():
		_leg = (_leg + 1) % _route.size()
		return _route[_leg]
	var turn: float = rolls.randf() * TAU
	var far: float = sqrt(rolls.randf()) * wander_radius
	return home + Vector3(cos(turn), 0.0, sin(turn)) * far

# Sends the band's leader toward a point at a pace, the rest keeping behind it, and says whether
# the band has arrived. A point the band may not walk to counts as arrived at.
func _march(point: Vector3, pace: float) -> bool:
	if gap_to(point) <= ARRIVE or (walkable.is_valid() and not walkable.call(point)
			and mood != Mood.CHASE):
		return true
	march_to = point
	march_pace = pace
	var way: Vector3 = Walker.flat(point - where())
	if way.length() > 0.5:
		_turn = atan2(-way.x, -way.z)
	return false

# Whether any foe of the band stands within touching distance of a point.
func _touching(point: Vector3) -> bool:
	for foe: Foe in foes:
		if Walker.flat(point - foe.global_position).length() <= touch_range:
			return true
	return false

# One of the band was struck: a band that had not noticed the party has now.
func _on_foe_struck(_foe: Foe, _hit: HitBox) -> void:
	notice()
	pass

# One of the band fell: it is out of the band (and its boulder with it, for a band that lies in
# wait), the next of them leads; and once they all have, the band has fallen and says so.
func _on_foe_fell(lost: Foe) -> void:
	var index: int = foes.find(lost)
	if index < 0:
		return
	foes.remove_at(index)
	figures.remove_at(index)
	if index < _guises.size():
		_guises[index].queue_free()
		_guises.remove_at(index)
		_rests.remove_at(index)
	if not foes.is_empty():
		return
	mood = Mood.FALLEN
	fallen.emit(self)
	pass

# -------------------------------------------------------------------------------------------------

# Makes one boulder for every foe to lie as, each turned its own way by the pack's luck, sized by
# how big the foe stands, and wearing the ground's own stone (white limestone outside the desert).
func _make_guises() -> void:
	var mesh: Mesh = PropMesh.mesh_in(guise)
	if mesh == null:
		return
	var paint: ShaderMaterial = RockMaterial.stone_paint(null, 0.6)
	var region: float = ground.region_at(global_position.x, global_position.z) \
			if ground != null else 1.0
	paint.set_shader_parameter(&"pale", 1.0 if region < 0.8 else 0.0)
	var normal: Texture2D = PropMesh.normal_in(mesh)
	paint.set_shader_parameter(&"surface_on", normal != null)
	paint.set_shader_parameter(&"surface_normal", normal)
	var box: AABB = mesh.get_aabb()
	for index: int in range(figures.size()):
		var rock: MeshInstance3D = MeshInstance3D.new()
		rock.name = "Guise%d" % (index + 1)
		rock.mesh = mesh
		rock.material_override = paint
		rock.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(rock)
		var size: float = guise_size * figures[index].scale.x \
				/ maxf(maxf(box.size.x, box.size.z), 0.01)
		var turned: Basis = Basis(Vector3.UP, rolls.randf() * TAU) \
				* Basis(Vector3.RIGHT, rolls.randf_range(-0.2, 0.2))
		_rests.append(Transform3D(turned.scaled(Vector3.ONE * size), Vector3.ZERO))
		_guises.append(rock)
	pass

# Lays the band down as rocks at its places round home, each sunk into the ground under it, the
# foes themselves hidden and still.
func _disguise() -> void:
	if _guises.is_empty():
		return
	mood = Mood.DORMANT
	_rousing = 0.0
	march_to = Vector3.INF
	for index: int in range(foes.size()):
		var foe: Foe = foes[index]
		var foot: Vector3 = home + _slot(index, foes.size(), null).rotated(Vector3.UP,
				rotation.y)
		if ground != null:
			foot = ground.ground_at(foot)
		foe.global_position = foot
		foe.velocity = Vector3.ZERO
		foe.reset_physics_interpolation()
		foe.hide()
		var rest: Transform3D = _rests[index]
		var box: AABB = _guises[index].mesh.get_aabb()
		var lift: float = -box.position.y * rest.basis.get_scale().y - box.size.y \
				* rest.basis.get_scale().y * GUISE_SUNK
		_rests[index] = Transform3D(rest.basis, to_local(foot) + Vector3.UP * lift)
		_guises[index].transform = _rests[index]
		_guises[index].show()
	pass

# The only tell a pack lying in wait gives: each rock swells and settles, slowly, out of step.
func _breathe() -> void:
	var clock: float = float(Time.get_ticks_msec()) / 1000.0
	for index: int in range(_guises.size()):
		var rest: Transform3D = _rests[index]
		var swell: float = 1.0 + BREATH * sin(clock * BREATH_RATE + float(index) * 2.1)
		_guises[index].transform = Transform3D(rest.basis.scaled(Vector3(1.0, swell, 1.0)),
				rest.origin)
	pass

# The party came too near: the rocks begin to shake and rise.
func _rouse() -> void:
	mood = Mood.ROUSING
	_rousing = 0.0
	AudioManager.play_sound(&"raise")
	pass

# Shakes every rock harder and lifts it higher as the rising goes on.
func _shake() -> void:
	var share: float = clampf(_rousing / maxf(rouse_time, 0.01), 0.0, 1.0)
	for index: int in range(_guises.size()):
		var jolt: Vector3 = Vector3(rolls.randf() - 0.5, 0.0, rolls.randf() - 0.5) * SHAKE \
				* share
		_guises[index].transform = Transform3D(_rests[index].basis,
				_rests[index].origin + jolt + Vector3.UP * RISE * share * share)
	pass

# The rising is over: the rocks are gone, the foes stand where they lay, and they run the party
# down.
func _stand_up() -> void:
	for index: int in range(foes.size()):
		_guises[index].hide()
		foes[index].show()
		foes[index].body.react(&"grim")
	mood = Mood.CHASE
	_unseen = 0.0
	pass

# Where one foe walks in the pack's own frame: the leader at the front, the rest in a loose wedge
# behind it, spaced by how big each stands.
func _slot(index: int, count: int, one: Resource) -> Vector3:
	if index == 0 or count <= 1:
		return Vector3.ZERO
	var beast: Nightmare = one as Nightmare
	if beast == null and encounter != null and index < encounter.foes.size():
		beast = encounter.foes[index]
	var wide: float = SPACING * (beast.stature if beast != null else 1.0)
	@warning_ignore("integer_division")
	var row: int = (index + 1) / 2
	var side: float = -1.0 if index % 2 == 1 else 1.0
	return Vector3(side * wide * 0.75, 0.0, float(row) * ROW_GAP)
