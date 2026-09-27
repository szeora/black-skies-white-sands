class_name ShaderNoise
extends RefCounted

# The noise the shaders share (assets/shaders/noise.gdshaderinc), worked out on the CPU the same
# way, so a script can know what a shader will draw: when a wave the sea draws reaches a wader
# (Surf), for one. It is the hash without a sine, so it gives the same values on both sides.

# =================================================================================================
# METHODS
# =================================================================================================

# A value from 0 to 1 for a spot, the same as the shaders' hash21().
static func hash21(at: Vector2) -> float:
	var mixed: Vector3 = _fract3(Vector3(at.x, at.y, at.x) * 0.1031)
	mixed += Vector3.ONE * mixed.dot(Vector3(mixed.y, mixed.z, mixed.x) + Vector3.ONE * 33.33)
	return _fract((mixed.x + mixed.y) * mixed.z)

# Value noise from 0 to 1, the same as the x of the shaders' noise_slope().
static func value(at: Vector2) -> float:
	var cell: Vector2 = at.floor()
	var part: Vector2 = at - cell
	var ease: Vector2 = part * part * (Vector2.ONE * 3.0 - 2.0 * part)
	var a: float = hash21(cell)
	var b: float = hash21(cell + Vector2(1.0, 0.0))
	var c: float = hash21(cell + Vector2(0.0, 1.0))
	var d: float = hash21(cell + Vector2(1.0, 1.0))
	return a + (b - a) * ease.x + (c - a) * ease.y + (a - b - c + d) * ease.x * ease.y

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The fractional part the way a shader takes it: always from 0 up to 1, below zero too.
static func _fract(x: float) -> float:
	return x - floorf(x)

# The fractional part of each of three numbers.
static func _fract3(at: Vector3) -> Vector3:
	return Vector3(_fract(at.x), _fract(at.y), _fract(at.z))
