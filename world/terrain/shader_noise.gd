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

# Value noise with its slope, the same as the shaders' noise_slope(): x the value (0 to 1), y and
# z how fast it changes along x and along y.
static func value_slope(at: Vector2) -> Vector3:
	var cell: Vector2 = at.floor()
	var part: Vector2 = at - cell
	var ease: Vector2 = part * part * (Vector2.ONE * 3.0 - 2.0 * part)
	var rate: Vector2 = 6.0 * part * (Vector2.ONE - part)
	var a: float = hash21(cell)
	var b: float = hash21(cell + Vector2(1.0, 0.0))
	var c: float = hash21(cell + Vector2(0.0, 1.0))
	var d: float = hash21(cell + Vector2(1.0, 1.0))
	var value: float = a + (b - a) * ease.x + (c - a) * ease.y + (a - b - c + d) * ease.x * ease.y
	var slope: Vector2 = rate * (Vector2(b - a, c - a) + (a - b - c + d) * Vector2(ease.y, ease.x))
	return Vector3(value, slope.x, slope.y)

# How hard the one wind blows over a spot at a moment, the same as the shaders' wind_gust()
# (wind.gdshaderinc), from the wind's shader globals: about 1 on average, gusts in patches carried
# downwind, lulls between them.
static func wind_gust(at: Vector2, clock: float) -> float:
	var heading: Vector2 = ProjectSettings.get_setting("shader_globals/wind_heading", {}) \
			.get("value", Vector2(0.94, 0.34))
	var speed: float = ProjectSettings.get_setting("shader_globals/wind_speed", {}) \
			.get("value", 4.0)
	var gusts: float = ProjectSettings.get_setting("shader_globals/wind_gusts", {}) \
			.get("value", 0.95)
	var way: Vector2 = (heading + Vector2(0.0001, 0.0)).normalized()
	var side: Vector2 = Vector2(-way.y, way.x)
	var carried: Vector2 = at - way * speed * clock
	var broad: Vector3 = value_slope(Vector2(carried.dot(way), carried.dot(side))
			/ Vector2(30.0, 17.0))
	var patchy: float = broad.x + (broad.y + broad.z) * 0.12
	return lerpf(1.0, smoothstep(0.4, 0.75, patchy) * 2.0, gusts)

# Which way the one wind blows, on the map, from its shader global.
static func wind_way() -> Vector2:
	var heading: Vector2 = ProjectSettings.get_setting("shader_globals/wind_heading", {}) \
			.get("value", Vector2(0.94, 0.34))
	return (heading + Vector2(0.0001, 0.0)).normalized()

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The fractional part the way a shader takes it: always from 0 up to 1, below zero too.
static func _fract(x: float) -> float:
	return x - floorf(x)

# The fractional part of each of three numbers.
static func _fract3(at: Vector3) -> Vector3:
	return Vector3(_fract(at.x), _fract(at.y), _fract(at.z))
