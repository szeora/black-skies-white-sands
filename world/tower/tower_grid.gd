class_name TowerGrid
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CELL: float = 2.0
const HALL: Rect2 = Rect2(-20.0, -10.0, 40.0, 20.0)
const KEEP_CLEAR: float = 3.0

# =================================================================================================
# METHODS
# =================================================================================================

# A point pulled onto the nearest grid cell, keeping its height.
static func snap(at: Vector3) -> Vector3:
	return Vector3(snappedf(at.x, CELL), at.y, snappedf(at.z, CELL))

# The grid cell a point stands in.
static func cell_of(at: Vector3) -> Vector2i:
	return Vector2i(roundi(at.x / CELL), roundi(at.z / CELL))

# The world point at the middle of a grid cell, at a height.
static func cell_to_world(cell: Vector2i, height: float = 0.0) -> Vector3:
	return Vector3(float(cell.x) * CELL, height, float(cell.y) * CELL)

# Whether a point is inside a room with a cell of margin kept off the walls.
static func within(at: Vector3, room: Rect2 = HALL) -> bool:
	return room.grow(-CELL).has_point(Vector2(at.x, at.z))

# The free grid spots along a room's two long walls, avoiding what is already there.
static func posts(taken: Array[Vector3], room: Rect2 = HALL) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var inner: Rect2 = room.grow(-CELL * 2.0)
	var rows: Array[float] = [inner.position.y, inner.end.y]
	for row: float in rows:
		var along: float = inner.position.x
		while along <= inner.end.x:
			var spot: Vector3 = TowerGrid.snap(Vector3(along, 0.0, row))
			along += CELL * 2.0
			var clear: bool = true
			for one: Vector3 in taken:
				clear = clear and Vector3(spot.x, 0.0, spot.z).distance_to(
						Vector3(one.x, 0.0, one.z)) > KEEP_CLEAR
			if clear:
				found.append(spot)
	return found
