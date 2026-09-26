class_name GroundBrush
extends RefCounted

# A brush for painting the ground map (Terrain.ground_map): what the terrain painter lays down
# where Roberto drags it, one dab at a time. The map's channels are its layers: red rock, green
# damp, blue life (sand at nothing, dirt and soil as it rises, grass where it is laid on thick),
# alpha the region (1 desert, half mountains, 0 forest). A dab raises one layer round a spot of
# the world, most at its middle and less toward its rim, or lowers it when erasing, its rim ragged
# by noise so a painted patch has the edge of a brush stroke rather than of a circle. It works on
# an Image in the map's own grid, so it runs the same in the editor and in a probe.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RAGGED_SIZE: float = 1.3
const RAGGED_SHARE: float = 0.35

# -------------------------------------------------------------------------------------------------

var layer: int = 2
var radius: float = 4.0
var strength: float = 0.5
var hardness: float = 0.5
var erasing: bool = false

var _ragged: FastNoiseLite = FastNoiseLite.new()

# =================================================================================================
# METHODS
# =================================================================================================

# Lays one dab on a map round a spot of the world (x and z), for a terrain whose map it is, and
# gives back the rectangle of pixels it touched, empty if none.
func dab(map: Image, terrain: Terrain, at: Vector3) -> Rect2i:
	var pixel: float = terrain.pixel_size
	var middle: Vector2 = (Vector2(at.x, at.z) - terrain.extent().position) / pixel
	var reach: float = radius / pixel
	var low: Vector2i = Vector2i((middle - Vector2.ONE * reach).floor()).max(Vector2i.ZERO)
	var high: Vector2i = Vector2i((middle + Vector2.ONE * reach).ceil()).min(map.get_size()
			- Vector2i.ONE)
	if low.x > high.x or low.y > high.y:
		return Rect2i()
	_ragged.frequency = 1.0 / RAGGED_SIZE
	for row: int in range(low.y, high.y + 1):
		for column: int in range(low.x, high.x + 1):
			var gap: float = Vector2(column, row).distance_to(middle) / reach
			var spot: Vector2 = terrain.extent().position + Vector2(column, row) * pixel
			gap += _ragged.get_noise_2dv(spot) * RAGGED_SHARE
			if gap >= 1.0:
				continue
			var weight: float = (1.0 - smoothstep(hardness * 0.95, 1.0, gap)) * strength
			var colour: Color = map.get_pixel(column, row)
			var value: float = colour[layer]
			value = move_toward(value, 0.0 if erasing else 1.0, weight)
			colour[layer] = value
			map.set_pixel(column, row, colour)
	return Rect2i(low, high - low + Vector2i.ONE)
