class_name MoonShade
extends RefCounted

# The moon's shadows over the whole map, baked once rather than drawn every frame (Roberto,
# October 2026): the night is permanent and the moon never moves, so whatever stands still (the
# ground, the rock formations, the Tower) casts the same shadow forever. A sweep runs across the
# map away from the moon, a column of cells at a time, carrying the height of the shadow's top
# surface: each cell takes the higher of what stands on it and the surface coming from the cell
# toward the moon, lowered by the moon's rise over the distance between them; the ground lies in
# shadow where that surface passes over it, softly over `PENUMBRA`. The result is an image of how
# much moonlight reaches the ground, a cell every `CELL` metres, which the ground's and the rock's
# shaders read (moon_shade.gdshaderinc), so the shadows reach the horizon and the far ground
# never has to be drawn into the moon's shadow maps (Terrain). bake_moon_shade.gd writes it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CELL: float = 1.0
const PENUMBRA: float = 1.5
const PATH: String = "res://world/terrain/gaea/baked/moon_shade.png"
const NONE: float = -1.0e6

# =================================================================================================
# METHODS
# =================================================================================================

# Bakes the shade over a heightmap (`heights` row by row, `columns` a row, a sample every `pixel`
# metres) with the things that stand on it (`blockers`: x and z on the map, how far round, and
# their top), lit by a moon whose light comes from `toward`; the map's corner is `corner`. Returns
# an image of the moonlight reaching the ground, 255 lit, a cell every CELL metres from the same
# corner.
static func bake(heights: PackedFloat32Array, columns: int, rows: int, pixel: float,
		corner: Vector2, blockers: PackedVector4Array, toward: Vector3) -> Image:
	var step: int = maxi(roundi(CELL / pixel), 1)
	@warning_ignore("integer_division")
	var across: int = (columns - 1) / step + 1
	@warning_ignore("integer_division")
	var down: int = (rows - 1) / step + 1
	var cell: float = pixel * float(step)
	var ground: PackedFloat32Array = PackedFloat32Array()
	ground.resize(across * down)
	for row: int in range(down):
		for column: int in range(across):
			ground[row * across + column] = heights[row * step * columns + column * step]
	var tops: PackedFloat32Array = _stand_blockers(ground, across, down, cell, corner, blockers)
	var lit: PackedByteArray = PackedByteArray()
	lit.resize(across * down)
	var way: Vector2 = Vector2(toward.x, toward.z)
	var rise: float = toward.y / maxf(way.length(), 0.001)
	way = way.normalized()
	if absf(way.x) >= absf(way.y):
		var aside: float = way.y / absf(way.x)
		_sweep(ground, tops, lit, across, down, 1, across, aside, 1 if way.x > 0.0 else -1,
				cell * sqrt(1.0 + aside * aside) * rise)
	else:
		var aside: float = way.x / absf(way.y)
		_sweep(ground, tops, lit, down, across, across, 1, aside, 1 if way.y > 0.0 else -1,
				cell * sqrt(1.0 + aside * aside) * rise)
	return Image.create_from_data(across, down, false, Image.FORMAT_L8, lit)

# The area an image of the shade covers on the map, as the shaders read it: its first texel's
# corner, and its size in metres.
static func area_of(image: Image, corner: Vector2) -> Vector4:
	return Vector4(corner.x - CELL * 0.5, corner.y - CELL * 0.5,
			float(image.get_width()) * CELL, float(image.get_height()) * CELL)

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The heights of what stands on every cell: the ground, raised to the top of every blocker
# within its reach.
static func _stand_blockers(ground: PackedFloat32Array, across: int, down: int, cell: float,
		corner: Vector2, blockers: PackedVector4Array) -> PackedFloat32Array:
	var tops: PackedFloat32Array = ground.duplicate()
	for blocker: Vector4 in blockers:
		var middle: Vector2 = (Vector2(blocker.x, blocker.y) - corner) / cell
		var reach: float = blocker.z / cell
		var first: Vector2i = Vector2i((middle - Vector2.ONE * reach).floor()).clamp(Vector2i.ZERO,
				Vector2i(across - 1, down - 1))
		var last: Vector2i = Vector2i((middle + Vector2.ONE * reach).ceil()).clamp(Vector2i.ZERO,
				Vector2i(across - 1, down - 1))
		for row: int in range(first.y, last.y + 1):
			for column: int in range(first.x, last.x + 1):
				if Vector2(float(column), float(row)).distance_to(middle) <= reach:
					var index: int = row * across + column
					tops[index] = maxf(tops[index], blocker.w)
	return tops

# Sweeps the shadow's top surface across the map, line by line along the moon's main way and away
# from it: `lines` lines of `length` cells, a line `line_stride` apart in the arrays and a cell
# along it `cell_stride` apart; each cell's surface comes from the line toward the moon (`back`,
# one line toward it, the way's sideways share `aside` of a cell off along it), lowered by `drop`.
static func _sweep(ground: PackedFloat32Array, tops: PackedFloat32Array, lit: PackedByteArray,
		lines: int, length: int, line_stride: int, cell_stride: int, aside: float, back: int,
		drop: float) -> void:
	var before: PackedFloat32Array = PackedFloat32Array()
	before.resize(length)
	before.fill(NONE)
	var now: PackedFloat32Array = PackedFloat32Array()
	now.resize(length)
	var first: int = 0 if back < 0 else lines - 1
	for count: int in range(lines):
		var line: int = first - back * count
		for along: int in range(length):
			var index: int = line * line_stride + along * cell_stride
			var from: float = float(along) + aside
			var coming: float = NONE
			if from >= 0.0 and from <= float(length - 1):
				var low: int = mini(int(from), length - 2)
				coming = lerpf(before[low], before[low + 1], from - float(low)) - drop
			now[along] = maxf(tops[index], coming)
			var under: float = coming - ground[index]
			lit[index] = roundi(255.0 * (1.0 - smoothstep(0.0, PENUMBRA, under)))
		var swap: PackedFloat32Array = before
		before = now
		now = swap
	pass
