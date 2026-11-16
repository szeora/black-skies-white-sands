class_name WalkReach
extends RefCounted

# Where on a heightmap a walker can go and come back from, for the probes and the placeholder
# world's generator: on a grid of cells, a walker passes between neighbours whose heights differ
# by no more than a 45° slope or a jump's height, falls from any cell to a lower one, and swims on
# the sea's surface short of the deep, where something strikes them. A trap is a cell they can
# reach from a start (walking, falling or swimming) but never get back to it from: a pit, a ledge
# or a valley with only sheer sides out. A ledge is a cell they reach from which they can fall to a
# neighbour too far down to climb or jump back up, onto land (`ledges`) or into the sea
# (`sea_ledges`): even with a way round, an abrupt fall. Heights are the terrain's own samples, row
# by row. Nothing runs it on the flat placeholder plane, which has no traps; it is kept for
# Roberto's own terrain, the roadmap's drop-in for the maps, whose falls it is there to check.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WALKABLE: float = 1.0
const JUMP: float = 1.2
const CLUSTERS_MOST: int = 5

# -------------------------------------------------------------------------------------------------

var across: int = 0
var down: int = 0
var cell: float = 0.0
var corner: Vector2 = Vector2.ZERO
var traps: int = 0
var reached: int = 0
var ledges: int = 0
var sea_ledges: int = 0
var worst: Array[Vector3] = []
var worst_ledges: Array[Vector3] = []

var _levels: PackedFloat32Array = PackedFloat32Array()
var _open: PackedByteArray = PackedByteArray()
var _water: PackedByteArray = PackedByteArray()

# =================================================================================================
# METHODS
# =================================================================================================

# Finds every trap round a start on the map: heights `columns` a row from `origin`, a sample every
# `pixel` metres, read every `step` samples; the sea's surface and how deep it may be swum.
static func survey(heights: PackedFloat32Array, columns: int, rows: int, origin: Vector2,
		pixel: float, step: int, sea: float, deepest: float, start: Vector2) -> WalkReach:
	var made: WalkReach = WalkReach.new()
	made._sample(heights, columns, rows, origin, pixel, step, sea, deepest)
	made._find_traps(made._index_of(start))
	return made

# The area of every trap together, in square metres.
func trapped_area() -> float:
	return float(traps) * cell * cell

# How far the ledges onto land run, in metres, counting a cell's width each.
func ledge_length() -> float:
	return float(ledges) * cell

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Reads the heights onto the grid: each cell's level (the sea's surface over water) and whether
# it may be entered at all (not out over the deep).
func _sample(heights: PackedFloat32Array, columns: int, rows: int, origin: Vector2, pixel: float,
		step: int, sea: float, deepest: float) -> void:
	@warning_ignore("integer_division")
	across = (columns - 1) / step + 1
	@warning_ignore("integer_division")
	down = (rows - 1) / step + 1
	cell = pixel * float(step)
	corner = origin
	_levels.resize(across * down)
	_open.resize(across * down)
	_water.resize(across * down)
	for row: int in range(down):
		for column: int in range(across):
			var height: float = heights[row * step * columns + column * step]
			var index: int = row * across + column
			_levels[index] = maxf(height, sea)
			_open[index] = 1 if height > sea - deepest else 0
			_water[index] = 1 if height < sea else 0
	pass

# The cell a spot on the map lies in.
func _index_of(spot: Vector2) -> int:
	var place: Vector2i = Vector2i(((spot - corner) / cell).round()).clamp(Vector2i.ZERO,
			Vector2i(across - 1, down - 1))
	return place.y * across + place.x

# Counts the cells reachable from the start and those that can reach it back, gathers the ones
# only the first holds into clusters, and the ledges among the reachable ones, the largest kept
# with where they lie.
func _find_traps(start: int) -> void:
	var forward: PackedByteArray = _spread(start, true)
	var back: PackedByteArray = _spread(start, false)
	var trapped: PackedByteArray = PackedByteArray()
	trapped.resize(forward.size())
	var edged: PackedByteArray = PackedByteArray()
	edged.resize(forward.size())
	for index: int in range(forward.size()):
		reached += forward[index]
		if forward[index] == 1 and back[index] == 0:
			trapped[index] = 1
			traps += 1
		if forward[index] == 1:
			var fall: int = _fall_from(index)
			if fall == 1:
				edged[index] = 1
				ledges += 1
			elif fall == 2:
				sea_ledges += 1
	worst = _gather(trapped)
	worst_ledges = _gather(edged)
	pass

# Whether a reachable cell is a ledge: 1 over land too far down to climb back, 2 over the sea,
# 0 for neither.
func _fall_from(at: int) -> int:
	@warning_ignore("integer_division")
	var row: int = at / across
	var column: int = at - row * across
	var found: int = 0
	for off_row: int in range(-1, 2):
		for off_column: int in range(-1, 2):
			var next_row: int = row + off_row
			var next_column: int = column + off_column
			if (off_row == 0 and off_column == 0) or next_row < 0 or next_row >= down \
					or next_column < 0 or next_column >= across:
				continue
			var next: int = next_row * across + next_column
			var apart: float = cell * (1.4142 if off_row != 0 and off_column != 0 else 1.0)
			if _levels[at] - _levels[next] > maxf(apart * WALKABLE, JUMP):
				if _water[next] == 0:
					return 1
				found = 2
	return found

# Every cell a walker reaches from the start (`outward`), or every cell from which they reach it.
func _spread(start: int, outward: bool) -> PackedByteArray:
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(across * down)
	var queue: PackedInt32Array = PackedInt32Array([start])
	seen[start] = 1
	var head: int = 0
	while head < queue.size():
		var at: int = queue[head]
		head += 1
		@warning_ignore("integer_division")
		var row: int = at / across
		var column: int = at - row * across
		for off_row: int in range(-1, 2):
			for off_column: int in range(-1, 2):
				var next_row: int = row + off_row
				var next_column: int = column + off_column
				if (off_row == 0 and off_column == 0) or next_row < 0 or next_row >= down \
						or next_column < 0 or next_column >= across:
					continue
				var next: int = next_row * across + next_column
				if seen[next] == 1 or _open[next] == 0:
					continue
				var apart: float = cell * (1.4142 if off_row != 0 and off_column != 0 else 1.0)
				var moves: bool = _passes(at, next, apart) if outward else _passes(next, at, apart)
				if moves:
					seen[next] = 1
					queue.append(next)
	return seen

# Whether a walker gets from one cell to its neighbour: down by any height, or up no steeper than
# a walkable slope or a jump.
func _passes(from: int, to: int, apart: float) -> bool:
	var rise: float = _levels[to] - _levels[from]
	return rise <= maxf(apart * WALKABLE, JUMP)

# Flood-fills marked cells into clusters and returns the largest, each as where its middle lies on
# the map and how many square metres it covers.
func _gather(trapped: PackedByteArray) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for start: int in range(trapped.size()):
		if trapped[start] != 1:
			continue
		var queue: PackedInt32Array = PackedInt32Array([start])
		trapped[start] = 2
		var head: int = 0
		var total: Vector2 = Vector2.ZERO
		while head < queue.size():
			var at: int = queue[head]
			head += 1
			@warning_ignore("integer_division")
			var row: int = at / across
			var column: int = at - row * across
			total += Vector2(float(column), float(row))
			for next: int in [at - 1 if column > 0 else -1, at + 1 if column < across - 1 else -1,
					at - across, at + across]:
				if next >= 0 and next < trapped.size() and trapped[next] == 1:
					trapped[next] = 2
					queue.append(next)
		var middle: Vector2 = corner + total / float(queue.size()) * cell
		found.append(Vector3(middle.x, middle.y, float(queue.size()) * cell * cell))
	found.sort_custom(func(first: Vector3, second: Vector3) -> bool: return first.z > second.z)
	return found.slice(0, CLUSTERS_MOST)
