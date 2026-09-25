class_name Resident
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal glanced(record: Character)
signal approached(resident: Resident)
signal departed(resident: Resident)

# -------------------------------------------------------------------------------------------------

enum Mood { REST, ROAM }

const WALK_SPEED: float = 1.5
const TURN_RATE: float = 8.0
const REST_LEAST: float = 2.0
const REST_MOST: float = 6.0
const ROAM_REACH: float = 4.0
const ARRIVE: float = 0.25

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var touch: Area3D = %Touch
@onready var near: Area3D = %Near

var record: Character = null
var home: Vector3 = Vector3.ZERO
var roaming: bool = true

var _mood: Mood = Mood.REST
var _goal: Vector3 = Vector3.ZERO
var _clock: float = 0.0
var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var _held: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Seats a Character in the hall at a spot, with its own seeded strolling.
func setup(one: Character, at: Vector3, luck: int, roams: bool = true) -> void:
	record = one
	home = at
	roaming = roams
	position = at
	_goal = at
	_rolls.seed = luck
	_clock = _rolls.randf_range(REST_LEAST, REST_MOST)
	rotation.y = _rolls.randf_range(0.0, TAU) if roams else atan2(-at.x, -at.z)
	body.dress(one)
	pass

# Holds a resident still and turns them to face something, for a conversation.
func hold(on: bool, toward: Vector3 = Vector3.ZERO) -> void:
	_held = on
	if not on:
		return
	var way: Vector3 = Walker.flat(toward - global_position)
	if way.length() > 0.01:
		rotation.y = atan2(-way.x, -way.z)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the hover card and the two proximity areas that open and close a talk.
func _ready() -> void:
	touch.mouse_entered.connect(func() -> void: glanced.emit(record))
	touch.mouse_exited.connect(func() -> void: glanced.emit(null))
	near.body_entered.connect(func(other: Node3D) -> void:
			if other is PlayerBody:
				approached.emit(self))
	near.body_exited.connect(func(other: Node3D) -> void:
			if other is PlayerBody:
				departed.emit(self))
	pass

# Alternates between resting and strolling, unless something is holding them still.
func _process(delta: float) -> void:
	if _held:
		return
	_clock -= delta
	match _mood:
		Mood.REST:
			if _clock <= 0.0 and roaming:
				_wander()
			elif _clock <= 0.0:
				_clock = REST_MOST
		Mood.ROAM:
			_stride(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Picks somewhere inside the hall to stroll to, or home if the pick fell outside.
func _wander() -> void:
	var turn: float = _rolls.randf_range(0.0, TAU)
	var away: float = _rolls.randf_range(0.25, 1.0) * ROAM_REACH
	var wanted: Vector3 = home + Vector3(cos(turn), 0.0, sin(turn)) * away
	_goal = wanted if TowerGrid.within(wanted) else home
	_mood = Mood.ROAM
	pass

# Walks toward the current goal and turns to face it, resting once it arrives.
func _stride(delta: float) -> void:
	var away: Vector3 = Walker.flat(_goal - position)
	if away.length() < ARRIVE:
		_mood = Mood.REST
		_clock = _rolls.randf_range(REST_LEAST, REST_MOST)
		return
	var way: Vector3 = away.normalized()
	position += way * minf(WALK_SPEED * delta, away.length())
	rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), minf(TURN_RATE * delta, 1.0))
	pass
