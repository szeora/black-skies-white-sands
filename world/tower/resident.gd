class_name Resident
extends Node3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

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
@onready var near: Area3D = %Near

var record: Character = null
var home: Vector3 = Vector3.ZERO
var roaming: bool = true

var _mood: Mood = Mood.REST
var _goal: Vector3 = Vector3.ZERO
var _clock: float = 0.0
var _rolls: RandomNumberGenerator = RandomNumberGenerator.new()
var _held: bool = false
var _fits: Callable = Callable()

# =================================================================================================
# METHODS
# =================================================================================================

# Seats a Character at a spot of the tower turned toward another (the middle of its circle),
# with its own seeded strolling, kept to wherever `fits` says it may stand (a spot in its floor's
# plan; anywhere without one).
func setup(one: Character, at: Vector3, faces: Vector3, luck: int, roams: bool = true,
		fits: Callable = Callable()) -> void:
	record = one
	_fits = fits
	home = at
	roaming = roams
	position = at
	_goal = at
	_rolls.seed = luck
	_clock = _rolls.randf_range(REST_LEAST, REST_MOST)
	var toward: Vector3 = Walker.flat(faces - at)
	rotation.y = atan2(-toward.x, -toward.z) if toward.length() > 0.01 else 0.0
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

# Wires the area round them that opens and closes a talk as the party comes and goes.
func _ready() -> void:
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

# Picks somewhere near home to stroll to, or home if the pick is not solid floor (`fits`).
func _wander() -> void:
	var turn: float = _rolls.randf_range(0.0, TAU)
	var away: float = _rolls.randf_range(0.25, 1.0) * ROAM_REACH
	var wanted: Vector3 = home + Vector3(cos(turn), 0.0, sin(turn)) * away
	_goal = wanted if not _fits.is_valid() or _fits.call(wanted) else home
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
