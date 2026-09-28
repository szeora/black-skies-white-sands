class_name School
extends Node3D

# A few fish circling together under the surface of a water deep enough to hold them (the sea's
# shallows, a river, a pool), each on a loop of its own round the school's middle. When a walker
# wades close they scatter, darting off and down out of sight, and the school is done: Wildlife
# stocks another somewhere else.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOP_LEAST: float = 1.2
const LOOP_MOST: float = 3.2
const SPEED: float = 1.2
const SHY: float = 3.5
const DART: float = 6.0
const DIVE: float = 1.5
const SCATTER_TIME: float = 1.5

# -------------------------------------------------------------------------------------------------

var scattered: bool = false
var done: bool = false

var _fish: Array[Critter] = []
var _loops: PackedVector3Array = PackedVector3Array()
var _darts: PackedVector3Array = PackedVector3Array()
var _clock: float = 0.0
var _fled: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Fills the school with `count` fish of the models given, at a length, turned by `turn`, each
# swimming its own loop a little under the surface.
func gather(scenes: Array[PackedScene], count: int, length: float, turn: float,
		rolls: RandomNumberGenerator) -> void:
	var scene: PackedScene = scenes[rolls.randi() % scenes.size()]
	for index: int in range(count):
		var fish: Critter = Critter.new()
		fish.name = "Fish%d" % index
		add_child(fish)
		fish.wear(scene, length * rolls.randf_range(0.8, 1.2), turn)
		fish.loop("Swim", rolls.randf_range(1.2, 1.8))
		_fish.append(fish)
		_loops.append(Vector3(rolls.randf_range(LOOP_LEAST, LOOP_MOST),
				rolls.randf_range(0.0, TAU), rolls.randf_range(-0.15, 0.15)))
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Swims every fish round its loop, or, once a walker has come close, darts them off and down.
func _process(delta: float) -> void:
	_clock += delta
	if not scattered and Critter.nearest_walker(get_tree(), global_position) < SHY:
		_scatter()
	if scattered:
		_fled += delta
		for index: int in range(_fish.size()):
			_fish[index].global_position += _darts[index] * delta
			_fish[index].global_position.y -= DIVE * delta
		done = _fled > SCATTER_TIME
		return
	for index: int in range(_fish.size()):
		var round_way: Vector3 = _loops[index]
		var turn: float = round_way.y + _clock * SPEED / round_way.x
		var fish: Critter = _fish[index]
		fish.global_position = global_position + Vector3(cos(turn) * round_way.x, round_way.z,
				sin(turn) * round_way.x)
		var way: Vector3 = Vector3(-sin(turn), 0.0, cos(turn))
		fish.rotation.y = atan2(-way.x, -way.z)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Sends every fish darting straight on the way it was swimming, faster.
func _scatter() -> void:
	scattered = true
	_darts.clear()
	for fish: Critter in _fish:
		_darts.append(-fish.global_basis.z.normalized() * DART)
		if fish.player != null:
			fish.player.speed_scale = 3.0
	pass
