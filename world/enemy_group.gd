class_name EnemyGroup
extends Node3D

# A pack of foes out in the world (GAME.md, Encounters). It travels together, the way the party
# does: it wanders round where it was placed, or walks a patrol route when it has Marker3D
# waypoints for children. It sees in a cone in front of it and nothing behind it, so the party can
# walk up on it unseen; once it has noticed the party it runs at them, and gives up when they have
# been out of sight a while or it has strayed too far from home. Touching starts the fight.
#
# A pack can lie in wait instead (`dormant`), the way the reference project's golems do: each of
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

const FIGURE: PackedScene = preload("res://characters/avatar.tscn")
const FOE: PackedScene = preload("res://world/foe.tscn")
const ENGAGE: float = 8.0
const SPACING: float = 2.0
const ROW_GAP: float = 2.0
const TURN_RATE: float = 6.0
const ARRIVE: float = 0.6
const PAUSE_SHORTEST: float = 1.5
const PAUSE_LONGEST: float = 4.0
const WAYPOINT_PREFIX: String = "Waypoint"
const GUISE_SUNK: float = 0.25
const RISE: float = 0.7
const SHAKE: float = 0.12
const BREATH: float = 0.025
const BREATH_RATE: float = 1.3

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

var _goal: Vector3 = Vector3.INF
var _pause: float = 0.0
var _clock: float = 0.0
var _unseen: float = 0.0
var _heading: float = 0.0
var _route: PackedVector3Array = PackedVector3Array()
var _leg: int = 0
var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var _guises: Array[MeshInstance3D] = []
var _rests: Array[Transform3D] = []
var _rousing: float = 0.0
var _held: bool = false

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
	if mood == Mood.DORMANT:
		_disguise()
	pass

# Says whether the party fights this pack where it stands, with blows (the action RPG), or by
# touching it, which starts a fight of turns. Fought with blows, its foes can be struck and
# strike back, it stops short of the party rather than touch them, and falls once they all
# have.
func set_hittable(on: bool) -> void:
	hittable = on
	pass

# Whether the pack has come to blows with the party: fought with blows (not by a touch),
# running them down, and within `ENGAGE` of them. From then it stands where it is and each of
# its foes leaves the wedge to fight on its own (Foe); it is a pack on the move again only once
# it loses them or gives up.
func fighting() -> bool:
	return hittable and mood == Mood.CHASE and not _held and quarry != null \
			and gap_to(quarry.global_position) <= ENGAGE

# Holds the pack where it stands, or lets it go on: held, it neither wanders, notices, chases
# nor touches the party, and its figures fall to their idling; only a pack lying in wait goes on
# breathing. The pause overlay holds every pack (Roberto, October 2026: opening it should feel a
# pause, though the world's air goes on moving).
func hold(on: bool) -> void:
	_held = on
	pass

# Whether the pack is held where it stands.
func held() -> bool:
	return _held

# Sends the pack back to calm at home, as after a fight elsewhere.
func calm() -> void:
	mood = Mood.RETURN
	_unseen = 0.0
	pass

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
		figure.add_to_group(Avatar.INTERESTS)
		var life: int = 0
		if beast != null:
			figure.dress_nightmare(beast)
			figure.scale = Vector3.ONE * beast.stature
			life = beast.life
		else:
			figure.dress(roll[index] as Character)
			life = (roll[index] as Character).vitals().life
		figures.append(figure)
		var foe: Foe = FOE.instantiate() as Foe
		figure.add_child(foe)
		foe.setup(life, beast.poise if beast != null else 0)
		foe.struck.connect(_on_foe_struck)
		foe.fell.connect(_on_foe_fell)
		foes.append(foe)
	if dormant:
		_make_guises()
		_disguise()
	pass

# Wanders, patrols, notices, chases or heads home, and starts the fight on touching the party
# (or, fought with blows, stops at arm's length of them and stands to be struck); held, it only
# breathes where it lies in wait; fallen, it does nothing more.
func _physics_process(delta: float) -> void:
	if quarry == null or mood == Mood.FALLEN:
		return
	var standing: bool = hittable and not _held and mood != Mood.DORMANT \
			and mood != Mood.ROUSING
	for foe: Foe in foes:
		foe.set_hittable(standing)
	if _held:
		if mood == Mood.DORMANT:
			_breathe()
		return
	var target: Vector3 = quarry.global_position
	var seen: bool = quarry.touchable() and sees(target)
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
			elif not fighting():
				_walk_to(target, chase_speed, delta)
		Mood.RETURN:
			if seen and gap_to(home) < leash * 0.5:
				_notice()
			elif _walk_to(home, walk_speed, delta):
				mood = Mood.CALM
				if dormant:
					_disguise()
	if not hittable and quarry.touchable() and _touching(target):
		engaged.emit(self)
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

# One of the pack was struck: a pack that had not seen the party has now.
func _on_foe_struck(_foe: Foe, _hit: HitBox) -> void:
	if mood == Mood.CALM or mood == Mood.RETURN:
		_notice()
	pass

# One of the pack fell: it is out of the pack (and its boulder with it, for a pack that lies in
# wait), the rest close up into the wedge again, the next of them at its front; and once they
# all have, the pack has fallen and says so.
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
	for place: int in range(foes.size()):
		foes[place].settle_at(_slot(place, foes.size(), null))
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
		var turned: Basis = Basis(Vector3.UP, _rolls.randf() * TAU) \
				* Basis(Vector3.RIGHT, _rolls.randf_range(-0.2, 0.2))
		_rests.append(Transform3D(turned.scaled(Vector3.ONE * size), Vector3.ZERO))
		_guises.append(rock)
	pass

# Lays the pack down as rocks where its foes stand, each sunk into the ground under it, the foes
# themselves hidden and still.
func _disguise() -> void:
	if _guises.is_empty():
		return
	mood = Mood.DORMANT
	_rousing = 0.0
	for index: int in range(figures.size()):
		var figure: Avatar = figures[index]
		figure.position = _slot(index, figures.size(), null)
		figure.hide()
		var foot: Vector3 = figure.global_position
		if ground != null:
			foot = ground.ground_at(foot)
			figure.global_position = foot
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
		var jolt: Vector3 = Vector3(_rolls.randf() - 0.5, 0.0, _rolls.randf() - 0.5) * SHAKE \
				* share
		_guises[index].transform = Transform3D(_rests[index].basis,
				_rests[index].origin + jolt + Vector3.UP * RISE * share * share)
	pass

# The rising is over: the rocks are gone, the foes stand where they lay, and they run the party
# down.
func _stand_up() -> void:
	for index: int in range(figures.size()):
		_guises[index].hide()
		figures[index].show()
		figures[index].react(&"grim")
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
