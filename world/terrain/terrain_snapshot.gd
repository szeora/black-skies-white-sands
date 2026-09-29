@tool
class_name TerrainSnapshot
extends RefCounted

# The land as a Terrain holds it at one moment (its heights, its ground map and where it lies),
# for code running on a worker thread, which may not read the terrain node itself: a node's place
# in the world belongs to the main thread alone. The terrain answers its own lookups from the one
# it keeps and hands that one out (Terrain.snapshot()); whenever its heights, its map or its place
# change it takes a new one and never writes to one already handed out, so a worker goes on
# reading the land it was given. Its packed arrays are the terrain's own, shared, never copied.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var origin: Vector3 = Vector3.ZERO
var corner: Vector2 = Vector2.ZERO
var pixel_size: float = 1.0
var columns: int = 0
var rows: int = 0
var heights: PackedFloat32Array = PackedFloat32Array()
var ground: PackedByteArray = PackedByteArray()
var ground_width: int = 0
var ground_height: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# The height of the natural ground under a point on the map, in world metres.
func height_at(x: float, z: float) -> float:
	if columns < 2 or rows < 2:
		return origin.y
	var across: float = clampf((x - corner.x) / pixel_size, 0.0, float(columns - 1))
	var down: float = clampf((z - corner.y) / pixel_size, 0.0, float(rows - 1))
	var left: int = mini(int(across), columns - 2)
	var top: int = mini(int(down), rows - 2)
	var part_x: float = across - float(left)
	var part_z: float = down - float(top)
	var first: int = top * columns + left
	var upper: float = lerpf(heights[first], heights[first + 1], part_x)
	var lower: float = lerpf(heights[first + columns], heights[first + columns + 1], part_x)
	return origin.y + lerpf(upper, lower, part_z)

# The ground map at a spot on the map, read at the nearest pixel: rock (r), damp (g), life (b)
# and the region (a: 1 the desert, 0.5 the mountains, 0 the forest); the open desert where there
# is no map or the spot lies off it.
func laid_at(x: float, z: float) -> Color:
	if ground.is_empty():
		return Color(0.0, 0.0, 0.0, 1.0)
	var pixel: Vector2i = Vector2i(((Vector2(x, z) - corner) / pixel_size).round())
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= ground_width or pixel.y >= ground_height:
		return Color(0.0, 0.0, 0.0, 1.0)
	var at: int = (pixel.y * ground_width + pixel.x) * 4
	return Color8(ground[at], ground[at + 1], ground[at + 2], ground[at + 3])

# How steep the ground is under a point, in degrees from level.
func slope_at(x: float, z: float) -> float:
	var step: float = maxf(pixel_size, 0.25)
	var along: float = height_at(x + step, z) - height_at(x - step, z)
	var across: float = height_at(x, z + step) - height_at(x, z - step)
	return rad_to_deg(atan(Vector2(along, across).length() / (step * 2.0)))
