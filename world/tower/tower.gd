class_name Tower
extends Node3D

# The Tower standing in the world (GAME.md): the building (TowerBuilding) walked in through its
# doorways and up by its stairs or its lift (TowerLift), with no scene changing, the stable that
# keeps the party's mounts at its doors (MountStable), and what lives in it — the stations of the
# ground floor (choosing who marches, raising the tower, resting), the NPCs who keep it (the
# Healer below, the Smith and the Merchant on the floor above), and everyone on the roster who is
# not marching, in circles about its floors (Resident, TowerGathering). It knows what the leader
# stands by and says what interact would do there (`cue()`), and does it (`interact()`), asking
# its world through signals for whatever needs a panel or a talk: the world, which holds the
# panels, the talk and the party, answers them.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal station_used(kind: TowerStation.Kind)
signal lift_wanted(at: int)
signal talk_asked(resident: Resident)
signal lift_arrived(index: int)

# -------------------------------------------------------------------------------------------------

const RESIDENT: PackedScene = preload("res://world/tower/resident.tscn")
const ROAM_ODDS: float = 0.4
const POST_GAP: float = 2.0
const POST_CLEAR: float = 3.0
const LEVER_NEAR: float = 1.6
const ARRIVAL: float = TowerBuilding.INNER - 2.5

# -------------------------------------------------------------------------------------------------

@onready var building: TowerBuilding = %Building
@onready var lift: TowerLift = %Lift
@onready var stable: MountStable = %Stable
@onready var shaft: TowerShaft = %Shaft
@onready var stations: Node3D = %Stations
@onready var keepers: Node3D = %Keepers
@onready var folk: Node3D = %Folk
@onready var gatherings: Node3D = %Gatherings

var save_data: SaveData = null
var leader: PlayerBody = null

var _station: TowerStation = null
var _guest: Resident = null
var _cue: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Hands the tower the run and the leader, stands the lift at the ground floor, and seats the
# residents.
func setup(run: SaveData, body: PlayerBody) -> void:
	save_data = run
	leader = body
	lift.place_at(0)
	shaft.open_at(0)
	settle_folk()
	pass

# The NPCs who keep the tower, for the world's host to adopt.
func npcs() -> Array[Npc]:
	var found: Array[Npc] = []
	for child: Node in keepers.get_children():
		if child is Npc:
			found.append(child as Npc)
	return found

# Whether a point in the world stands inside the tower's walls.
func holds(point: Vector3) -> bool:
	return TowerBuilding.holds(to_local(point))

# Which floor of the tower a point in the world stands on, the ground floor 0.
func floor_of(point: Vector3) -> int:
	return TowerBuilding.floor_at(to_local(point).y)

# Where on a floor a spot of the building's plan stands, in the world.
func spot_on(index: int, plan: Vector2) -> Vector3:
	return to_global(Vector3(plan.x, TowerBuilding.floor_height(index), plan.y))

# A spot of the map moved out of the Tower's stone if it lies in it (its wall or a column, as a
# save from the first, smaller tower may), onto the covered walk outside; any other spot as it is.
func clear_of_stone(spot: Vector2) -> Vector2:
	var local: Vector3 = to_local(Vector3(spot.x, global_position.y, spot.y))
	var plan: Vector2 = Vector2(local.x, local.z)
	var reach: float = plan.length()
	var in_wall: bool = reach > TowerBuilding.INNER - 0.5 and reach < TowerBuilding.RADIUS + 0.5
	var in_column: bool = absf(reach - TowerBuilding.COLONNADE) < TowerBuilding.COLUMN_FOOT + 0.5
	if not in_wall and not in_column:
		return spot
	var out: Vector2 = TowerBuilding.plan_at(TowerBuilding.angle_of(plan),
			(TowerBuilding.RADIUS + TowerBuilding.COLONNADE) * 0.5)
	var moved: Vector3 = to_global(Vector3(out.x, 0.0, out.y))
	return Vector2(moved.x, moved.z)

# Where a journey not yet out starts: on the ground floor just inside the south doorway, facing
# into the hall.
func arrival() -> Transform3D:
	return Transform3D(global_basis, spot_on(0, Vector2(0.0, ARRIVAL)))

# What pressing interact would do where the leader stands: a station's prompt, the lift's (to
# ride it from its deck, or to call it with the lever beside its doorway), or a talk with a
# resident; empty for nothing.
func cue() -> String:
	return _cue

# Does what interact would do where the leader stands, and says whether there was anything.
func interact() -> bool:
	if leader == null or leader.is_frozen():
		return false
	if _station != null:
		station_used.emit(_station.kind)
		return true
	if _on_lift():
		lift_wanted.emit(lift.stop)
		return true
	var lever: int = _at_lever()
	if lever >= 0:
		shaft.pull(lever)
		send_lift(lever)
		AudioManager.play_press(AudioManager.PRESS_SOUND)
		return true
	if _guest != null and is_instance_valid(_guest):
		talk_asked.emit(_guest)
		return true
	return false

# Sends the lift to a floor, the roof at most, shutting every gate of its shaft as it sets off;
# nothing while it already stands there.
func send_lift(index: int) -> void:
	if index == lift.stop and not lift.moving():
		return
	shaft.close_all()
	lift.send(index)
	pass

# Seats the residents again: everyone on the roster who is not marching, each on the free post
# nearest the circle they gather in (TowerGathering), on its floor, and turned toward it; seeded
# by who is on the roster, so the same tower stands the same way.
func settle_folk() -> void:
	_guest = null
	Widgets.clear(folk)
	if save_data == null:
		return
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = save_data.roster.size()
	var given: Array[Vector3] = []
	for one: Character in save_data.roster:
		if one.in_party:
			continue
		var around: Vector3 = _gathering_of(one)
		var post: Vector3 = _post_near(around, given)
		given.append(post)
		var body: Resident = RESIDENT.instantiate() as Resident
		folk.add_child(body)
		body.setup(one, post, around, rolls.randi(), rolls.randf() < ROAM_ODDS,
				_roams.bind(TowerBuilding.floor_at(post.y)))
		body.approached.connect(_on_approached)
		body.departed.connect(_on_departed)
	_recue()
	pass

# The circle a Character gathers in while they wait in the tower, or null for none.
func gathering_of(one: Character) -> TowerGathering:
	for child: Node in gatherings.get_children():
		var circle: TowerGathering = child as TowerGathering
		if circle != null and circle.members.has(one.id):
			return circle
	return null

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the stations, and the lift to open its gate wherever it stops.
func _ready() -> void:
	for child: Node in stations.get_children():
		var station: TowerStation = child as TowerStation
		if station == null:
			continue
		station.body_entered.connect(_on_neared.bind(station))
		station.body_exited.connect(_on_left.bind(station))
	lift.arrived.connect(func(index: int) -> void:
			shaft.open_at(index)
			lift_arrived.emit(index)
			_recue())
	pass

# Keeps the prompt true to where the leader stands as they move about the lift and its shaft.
func _process(_delta: float) -> void:
	if leader != null:
		_recue()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Works out what the prompt should say where the leader stands.
func _recue() -> void:
	_cue = ""
	if _station != null:
		_cue = _station.cue()
	elif _on_lift():
		_cue = tr("Ride the lift")
	elif _at_lever() >= 0:
		_cue = tr("Call the lift")
	elif _guest != null and is_instance_valid(_guest):
		_cue = tr("Talk to %s") % _guest.record.display_name
	pass

# Whether the leader stands on the lift while it stands still.
func _on_lift() -> bool:
	return leader != null and not lift.moving() and lift.carries(leader)

# The floor whose lever the leader stands by, with the lift standing at another floor (a lever
# calls it); -1 for none.
func _at_lever() -> int:
	if leader == null or lift.moving() or not holds(leader.global_position):
		return -1
	var index: int = floor_of(leader.global_position)
	if index == lift.stop:
		return -1
	var local: Vector3 = to_local(leader.global_position)
	var gap: float = Vector2(local.x, local.z).distance_to(TowerShaft.lever_spot())
	return index if gap < LEVER_NEAR else -1

# Where a Character's circle gathers, in the tower's own frame: its marker, or a spot on the
# ground floor toward the doorway for anyone in none.
func _gathering_of(one: Character) -> Vector3:
	var circle: TowerGathering = gathering_of(one)
	if circle != null:
		return circle.position
	return Vector3(0.0, TowerBuilding.floor_height(0), ARRIVAL * 0.6)

# The free post of the floor a spot stands on nearest that spot, none given to anyone yet; the
# spot itself when every post is taken.
func _post_near(around: Vector3, given: Array[Vector3]) -> Vector3:
	var index: int = TowerBuilding.floor_at(around.y)
	var height: float = TowerBuilding.floor_height(index)
	var best: Vector3 = Vector3(around.x, height, around.z)
	var nearest: float = INF
	for post: Vector2 in _posts(index):
		var spot: Vector3 = Vector3(post.x, height, post.y)
		var gap: float = post.distance_to(Vector2(around.x, around.z))
		if gap < nearest and not given.has(spot):
			nearest = gap
			best = spot
	return best

# The posts of one floor where a resident may stand: a grid of spots on solid floor, clear of
# the stations and the NPCs on that floor.
func _posts(index: int) -> Array[Vector2]:
	var taken: Array[Vector2] = []
	for child: Node in stations.get_children() + keepers.get_children():
		var thing: Node3D = child as Node3D
		if thing != null and TowerBuilding.floor_at(thing.position.y) == index:
			taken.append(Vector2(thing.position.x, thing.position.z))
	var found: Array[Vector2] = []
	var reach: float = TowerBuilding.INNER - POST_GAP
	var along: float = -reach
	while along <= reach:
		var across: float = -reach
		while across <= reach:
			var spot: Vector2 = Vector2(along, across)
			across += POST_GAP
			if not TowerBuilding.walkable(index, spot, 1.0):
				continue
			var clear: bool = true
			for one: Vector2 in taken:
				clear = clear and spot.distance_to(one) > POST_CLEAR
			if clear:
				found.append(spot)
		along += POST_GAP
	return found

# Whether a resident of a floor may stroll to a spot of the building's plan: solid floor there.
func _roams(spot: Vector3, index: int) -> bool:
	return TowerBuilding.walkable(index, Vector2(spot.x, spot.z), 0.75)

# Remembers the station the leader walked up to.
func _on_neared(body: Node3D, station: TowerStation) -> void:
	if body is not PlayerBody:
		return
	_station = station
	_recue()
	pass

# Forgets the station the leader walked away from.
func _on_left(body: Node3D, station: TowerStation) -> void:
	if body is not PlayerBody or _station != station:
		return
	_station = null
	_recue()
	pass

# Remembers the resident the leader walked up to.
func _on_approached(one: Resident) -> void:
	_guest = one
	_recue()
	pass

# Forgets the resident the leader walked away from.
func _on_departed(one: Resident) -> void:
	if _guest != one:
		return
	_guest = null
	_recue()
	pass
