class_name MistPuff
extends Node3D

# The puff of mist a body goes to (Roberto, November 2026: a fallen foe goes in mist, as
# whoever leaves for the Tower does): a few wisps of painted smoke (mist_puff.gdshader) that
# rise from where the body was, spread and thin out over a time, and are gone. A placeholder
# for Roberto's own effect; its numbers are his to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUP: StringName = &"mist_puffs"
const PALE: Color = Color(0.85, 0.87, 0.95)
const PALENESS: float = 0.45
const THICK: float = 0.9

# -------------------------------------------------------------------------------------------------

@export var rise_by: float = 1.0
@export var spread: float = 0.6
@export var grow_from: float = 1.4
@export var grow_to: float = 2.6

# -------------------------------------------------------------------------------------------------

var _wisps: Array[MeshInstance3D] = []
var _size: float = 1.0
var _time: float = 1.0
var _age: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Rises from a point for a time, as large as the body that goes and in its colour.
func rise(at: Vector3, size: float, tint: Color, time: float) -> void:
	global_position = at
	_size = maxf(size, 0.1)
	_time = maxf(time, 0.05)
	_age = 0.0
	for index: int in range(_wisps.size()):
		_wisps[index].set_instance_shader_parameter(&"tint", Color(tint.lerp(PALE, PALENESS),
				THICK))
		_wisps[index].set_instance_shader_parameter(&"seed", float(index) + at.x + at.z)
	_lay()
	pass

# How much of its time has run, from none to all of it.
func share() -> float:
	return clampf(_age / _time, 0.0, 1.0)

# =================================================================================================
# HOOKS
# =================================================================================================

# Joins the puffs out in the world, and finds its wisps.
func _ready() -> void:
	add_to_group(GROUP)
	for child: Node in get_children():
		if child is MeshInstance3D:
			_wisps.append(child as MeshInstance3D)
	pass

# Rises, spreads and thins out, and is gone when its time is up.
func _process(delta: float) -> void:
	_age += delta
	_lay()
	if _age >= _time:
		queue_free()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Stands every wisp where its share of the time has it: higher, further apart and larger,
# and thinner.
func _lay() -> void:
	var over: float = share()
	var eased: float = 1.0 - (1.0 - over) * (1.0 - over)
	for index: int in range(_wisps.size()):
		var turn: float = TAU * float(index) / float(maxi(_wisps.size(), 1))
		var aside: Vector3 = Vector3(cos(turn), 0.0, sin(turn)) * spread * eased
		var wisp: MeshInstance3D = _wisps[index]
		wisp.position = (aside + Vector3.UP * rise_by * eased * (0.6 + 0.2 * float(index))) \
				* _size
		wisp.scale = Vector3.ONE * _size * lerpf(grow_from, grow_to, eased)
		wisp.set_instance_shader_parameter(&"life", over)
	pass
