class_name BranchingGrowth
extends Node

# Grass spreading out over the sand from a source the way lightning spreads over the sea where it
# strikes (BranchPattern): the blue grass growing out from the Tower, the source of the Good
# brought into the land. At load it grows its channels out from the source's foot, curling round
# it as they go so the figure half encircles it, and paints them into a mask of its own over the
# window they cover. The sand has drifted over them in places: the mask is broken by a slow noise
# into lengths with bare sand between and thinned by a finer one, so the grass reads as streaks
# half buried, never as continuous veins. The mask is handed to a GrassField, which grows its
# grass only there, on top of the sand: the ground map is never touched, so no soil shows under
# it. It is seeded, so it spreads the same way every time.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HALO: float = 0.6
const HALO_SHARE: float = 0.25
const ROCK_FROM: float = 0.25
const DRIFT_SIZE: float = 7.0
const DRIFT_COVER: float = 0.42
const THIN_SIZE: float = 1.6

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null
@export var source: Node3D = null
@export var field: GrassField = null
@export var channels: int = 9
@export var reach: Vector2 = Vector2(35.0, 70.0)
@export var width: float = 1.7
@export var life: Vector2 = Vector2(1.0, 0.5)
@export var start_gap: float = 5.5
@export var kept_bare: float = 0.0
@export var curl: float = 0.028
@export var seed_value: int = 4242

# -------------------------------------------------------------------------------------------------

var pattern: BranchPattern = null
var mask: Image = null
var area: Rect2 = Rect2()

# =================================================================================================
# HOOKS
# =================================================================================================

# Spreads the growth at once and hands its mask to the grass field, before the field lays itself.
func _ready() -> void:
	if terrain == null or source == null:
		return
	_spread()
	if field != null:
		field.set_mask(mask, area)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Grows the channels out from the source's foot, evenly round it give or take a little, all
# curling the same way, and paints them into the mask.
func _spread() -> void:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = seed_value
	pattern = BranchPattern.new()
	pattern.step = 1.2
	pattern.wander = 0.45
	pattern.pull = 0.18
	pattern.fork_chance = 0.2
	pattern.forks_deep = 4
	pattern.fork_turn = Vector2(0.25, 0.65)
	pattern.fork_length = Vector2(0.2, 0.5)
	pattern.curl = curl
	var middle: Vector2 = Vector2(source.global_position.x, source.global_position.z)
	var first: float = rolls.randf() * TAU
	for index: int in range(channels):
		var way: Vector2 = Vector2.from_angle(first + TAU * (float(index)
				+ rolls.randf_range(-0.3, 0.3)) / float(channels))
		pattern.grow(middle + way * start_gap, way, rolls.randf_range(reach.x, reach.y), width,
				life, rolls)
	mask = _painted_mask(rolls.randi())
	pass

# The mask: the pattern painted over a window just big enough to hold it, on the ground map's own
# grid, broken where the sand has drifted over it and nothing on rock.
func _painted_mask(noise_seed: int) -> Image:
	var pixel: float = terrain.pixel_size
	var corner: Vector2 = terrain.extent().position
	var low: Vector2 = Vector2.INF
	var high: Vector2 = -Vector2.INF
	for piece: Vector4 in pattern.ends:
		low = low.min(Vector2(piece.x, piece.y)).min(Vector2(piece.z, piece.w))
		high = high.max(Vector2(piece.x, piece.y)).max(Vector2(piece.z, piece.w))
	var margin: float = width + HALO
	var first: Vector2i = Vector2i(((low - Vector2.ONE * margin - corner) / pixel).floor())
	var last: Vector2i = Vector2i(((high + Vector2.ONE * margin - corner) / pixel).ceil())
	var size: Vector2i = last - first + Vector2i.ONE
	var origin: Vector2 = corner + Vector2(first) * pixel
	var values: PackedFloat32Array = PackedFloat32Array()
	values.resize(size.x * size.y)
	pattern.paint(values, size, origin, pixel, HALO, HALO_SHARE)
	var drift: FastNoiseLite = _noise(noise_seed, 1.0 / DRIFT_SIZE)
	var thin: FastNoiseLite = _noise(noise_seed + 1, 1.0 / THIN_SIZE)
	var rock: Image = _ground_image()
	for row: int in range(size.y):
		for column: int in range(size.x):
			var at: int = row * size.x + column
			if values[at] <= 0.0:
				continue
			var spot: Vector2 = origin + Vector2(float(column), float(row)) * pixel
			if _under_source(spot):
				values[at] = 0.0
				continue
			var bare: float = smoothstep(DRIFT_COVER - 0.08, DRIFT_COVER + 0.08,
					drift.get_noise_2dv(spot) * 0.5 + 0.5)
			var sparse: float = lerpf(0.55, 1.0, thin.get_noise_2dv(spot) * 0.5 + 0.5)
			values[at] *= bare * sparse
			if rock != null:
				var ground: Vector2i = first + Vector2i(column, row)
				if ground.x >= 0 and ground.y >= 0 and ground.x < rock.get_width() \
						and ground.y < rock.get_height() \
						and rock.get_pixel(ground.x, ground.y).r > ROCK_FROM:
					values[at] = 0.0
	area = Rect2(origin - Vector2.ONE * pixel * 0.5, Vector2(size) * pixel)
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_RF, values.to_byte_array())

# Whether a spot of the map lies under the source itself, `kept_bare` round its foot on every
# side: the floor of a building the growth spreads from, which no blade may come up through.
func _under_source(spot: Vector2) -> bool:
	var off: Vector2 = spot - Vector2(source.global_position.x, source.global_position.z)
	return kept_bare > 0.0 and absf(off.x) < kept_bare and absf(off.y) < kept_bare

# A seeded simplex noise at a frequency.
func _noise(noise_seed: int, frequency: float) -> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 2
	return noise

# The ground map as an image, to keep the growth off rock; none if the terrain has no map.
func _ground_image() -> Image:
	return terrain.ground_image()
