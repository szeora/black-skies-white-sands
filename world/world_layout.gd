class_name WorldLayout
extends Resource

# The placeholder world, laid out (Roberto, November 2026: "a rectangular plane of half the
# size" with the biomes on it, "no need to have detail now", built up with blocks): a flat
# plane of land at height 0, its rectangle `plane` (world metres, X east and Z south, the
# Tower at the origin), the biomes painted on it in order (WorldBiome), and the sea all round
# it: past the plane's rim the ground falls over `shore` metres to the waterline at
# `sea_level`, a beach of `beach` sand, and over `shelf` more to the `seabed`, as far as the
# maps reach (`margin` past the rim each way). The plain maker reads it and writes the
# terrain's maps (`world/terrain/plain_maker.gd`), so the world is rearranged by
# moving a rectangle here and running the maker. Everything here is a placeholder of mine.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RIM_INSIDE: float = 0.01

# -------------------------------------------------------------------------------------------------

@export var plane: Rect2 = Rect2(-500.0, -400.0, 1000.0, 2000.0)
@export var margin: float = 200.0
@export var pixel_size: float = 2.0
@export var sea_level: float = -11.0
@export var seabed: float = -32.0
@export var shore: float = 40.0
@export var shelf: float = 120.0
@export var beach: Color = Color(0.86, 0.84, 0.8)
@export var deep: Color = Color(0.3, 0.32, 0.36)
@export var biomes: Array[WorldBiome] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The whole of what the maps cover: the plane and its margin of sea.
func canvas() -> Rect2:
	return plane.grow(margin)

# How many samples the maps have each way.
func samples() -> Vector2i:
	return Vector2i((canvas().size / pixel_size).round()) + Vector2i.ONE

# The biome a point of the plane lies in, the last painted there; none past every biome.
func biome_at(at: Vector2) -> WorldBiome:
	for index: int in range(biomes.size() - 1, -1, -1):
		if biomes[index].area.has_point(at):
			return biomes[index]
	return null

# The point of the plane nearest a point, a hair inside its rim, where a biome is found for
# the beach and the sea beyond it (a rectangle does not hold the points of its far edges).
func on_plane(at: Vector2) -> Vector2:
	return at.clamp(plane.position, plane.end - Vector2.ONE * RIM_INSIDE)

# How far a point lies past the plane's rim, in metres: none on the plane.
func past_rim(at: Vector2) -> float:
	var nearest: Vector2 = at.clamp(plane.position, plane.end)
	return at.distance_to(nearest)

# The height of the ground at a point: the plane's 0, falling past its rim to the waterline
# over the shore and to the seabed over the shelf.
func height_at(at: Vector2) -> float:
	var out: float = past_rim(at)
	if out <= shore:
		return lerpf(0.0, sea_level, smoothstep(0.0, shore, out))
	return lerpf(sea_level, seabed, smoothstep(shore, shore + shelf, out))
