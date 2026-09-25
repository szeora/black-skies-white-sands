extends SceneTree

# Writes the placeholder island in exactly the form Roberto's own terrain will arrive in, so
# replacing it later is replacing files: world/terrain/height.exr, the heights in metres,
# world/terrain/ground.png, the ground map (red is rock, green is damp ground, blue is how alive
# the ground is: on this island only the river's bed and its immediate banks, where soil takes
# over from the sand; everywhere else is white sand), and world/terrain/river.tres, the river's
# course along the surface of its water. It prints where it dug each pool, how wide a patch its
# water may fill and the level it stands at, for world/overworld.tscn to place the pools.
# Run it with
#   Godot --headless --path . --script res://world/terrain/placeholder_desert.gd
# then import (open the editor, or Godot --headless --path . --import).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HEIGHT_PATH: String = "res://world/terrain/height.exr"
const GROUND_PATH: String = "res://world/terrain/ground.png"
const RIVER_PATH: String = "res://world/terrain/river.tres"
const SIZE: int = 1201
const PIXEL: float = 0.5
const SEED: int = 29
const PLAZA: float = 16.0
const PLAZA_EASE: float = 20.0
const MAP_RIGHT: Vector2 = Vector2(0.7071, -0.7071)

# -------------------------------------------------------------------------------------------------

const SEA_LEVEL: float = -3.0
const COAST: float = 200.0
const COAST_WANDER: float = 26.0
const BAYS: float = 10.0
const ISLAND_STRETCH: Vector2 = Vector2(1.1, 0.92)
const LOW_BEACH: float = 7.0
const LOW_RISE: float = 0.6
const HIGH_BEACH: float = 12.0
const SHELF: float = 16.0
const SHELF_WANDER: float = 14.0
const SHELF_LEAST: float = 3.0
const SHELF_DEPTH: float = 0.9
const SHELF_EASE: float = 1.3
const DROP_SHARP: float = 12.0
const DROP_GENTLE: float = 40.0
const DROP_DEPTH: float = 8.0
const DEEP_SLOPE: float = 45.0
const SEABED: float = -22.0

# -------------------------------------------------------------------------------------------------

const WIND: Vector2 = Vector2(0.94, 0.34)
const CROSS_TURN: float = 0.9
const DUNE_LENGTH: float = 28.0
const CROSS_LENGTH: float = 17.0
const CROSS_SHARE: float = 0.35
const DUNE_RISE: float = 0.72
const DUNE_BEND: float = 14.0
const DUNE_NEAR: float = 0.35
const DUNE_FAR: float = 1.0
const ERG_LENGTH: float = 60.0
const ERG_RISE: float = 0.78
const ERG_HEIGHT: float = 7.0
const SWELL: float = 0.8
const PAN_LEVEL: float = -0.5
const RIGHT_DUNES: float = 0.8

# -------------------------------------------------------------------------------------------------

const WARP: float = 0.35
const STRETCH_MOST: float = 2.0
const TALUS: float = 7.0
const TALUS_SHARE: float = 0.2
const CLIFF: float = 2.0
const TIER_FROM: float = 10.0
const BENCH_SHARE: float = 0.5
const BENCH_REACH: float = 0.4
const CAP_SWELL: float = 0.1
const GULLY: float = 0.1
const ROUGH: float = 0.12
const SCREE: float = 4.0
const SIBLINGS_LEAST: int = 3
const SIBLINGS_MOST: int = 5
const SIBLING_TRIES: int = 12
const ROCK_FROM_TOWER: float = 60.0
const ROCK_FROM_SEA: float = 40.0

# -------------------------------------------------------------------------------------------------

const APRON_FLAT: float = 6.0
const APRON_BLEND: float = 6.0
const POOL_LIP: float = 0.3
const POOL_WARP: float = 0.22
const POOL_BOWL: float = 0.6
const LOBES_LEAST: int = 2
const LOBES_MOST: int = 4
const DAMP_REACH: float = 3.0
const SOIL_REACH: float = 2.5
const SOIL_WOBBLE: float = 1.0
const SOIL_LIFE: float = 0.5
const POOL_ABOVE_SEA: float = 0.2
const POOL_MARGIN: float = 1.0

# -------------------------------------------------------------------------------------------------

const RIVER_FROM: Vector2 = Vector2(-130.0, -20.0)
const RIVER_TO: Vector2 = Vector2(60.0, 200.0)
const RIVER_SWAY: float = 18.0
const RIVER_BEND: float = 120.0
const RIVER_HALF: float = 6.0
const RIVER_BANK: float = 5.0
const RIVER_LEVEE: float = 3.0
const RIVER_LIP: float = 0.35
const RIVER_TOP: float = -0.6
const RIVER_DEPTH: float = 1.3
const RIVER_MOUTH_DEPTH: float = 0.5
const RIVER_SPRING: float = 30.0
const RIVER_STEP: float = 8.0
const RIVER_PAST_COAST: float = 2.0

# Each field of big dunes as a centre and the radii of the ellipse it fills: toward the right of
# the map, where the island is all sand, away from the river's side.
const ERGS: Array[Rect2] = [
	Rect2(10.0, -140.0, 70.0, 28.0),
	Rect2(110.0, 105.0, 28.0, 55.0),
	Rect2(120.0, -75.0, 45.0, 60.0),
]

# Each dry lake as a centre and the radii of its bed.
const PANS: Array[Rect2] = [
	Rect2(45.0, -35.0, 24.0, 15.0),
	Rect2(-60.0, -30.0, 14.0, 10.0),
]

# Each cluster of rock as x, z, and the radius and height of its main formation; the smaller
# formations around it are scattered by the seed.
const CLUSTERS: Array[Vector4] = [
	Vector4(-110.0, -95.0, 24.0, 20.0),
	Vector4(-118.0, 108.0, 22.0, 18.0),
	Vector4(145.0, 30.0, 14.0, 12.0),
]


# Each pool among the dunes as x, z, radius and depth; the lobes that shape it come from the seed.
const POOLS: Array[Vector4] = [
	Vector4(-62.0, -50.0, 14.0, 1.6),
	Vector4(-70.0, 140.0, 7.0, 1.0),
	Vector4(-150.0, 45.0, 10.0, 1.2),
	Vector4(60.0, -78.0, 8.0, 1.2),
	Vector4(105.0, 60.0, 6.0, 0.8),
]

# -------------------------------------------------------------------------------------------------

var _swell: FastNoiseLite = null
var _bend: FastNoiseLite = null
var _crest: FastNoiseLite = null
var _rock: FastNoiseLite = null
var _shore: FastNoiseLite = null
var _outline: FastNoiseLite = null
var _ridges: FastNoiseLite = null
var _meander: FastNoiseLite = null
var _forms: Array[Vector4] = []
var _form_shapes: Array[Vector4] = []
var _pools: Array[Vector4] = []
var _pool_levels: PackedFloat32Array = PackedFloat32Array()
var _pool_reach: PackedFloat32Array = PackedFloat32Array()
var _pool_bounds: PackedVector2Array = PackedVector2Array()
var _lobes: Array[Transform2D] = []
var _lobe_sizes: PackedFloat32Array = PackedFloat32Array()
var _lobe_start: PackedInt32Array = PackedInt32Array()
var _river_mouth: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the heights and the ground map one pixel at a time, writes them and the river's course,
# and quits.
func _init() -> void:
	_swell = _noise(SEED, 1.0 / 90.0, FastNoiseLite.FRACTAL_FBM)
	_bend = _noise(SEED + 1, 1.0 / 70.0, FastNoiseLite.FRACTAL_FBM)
	_crest = _noise(SEED + 2, 1.0 / 40.0, FastNoiseLite.FRACTAL_FBM)
	_rock = _noise(SEED + 3, 1.0 / 6.0, FastNoiseLite.FRACTAL_FBM)
	_shore = _noise(SEED + 4, 1.0 / 60.0, FastNoiseLite.FRACTAL_FBM)
	_outline = _noise(SEED + 5, 1.0 / 16.0, FastNoiseLite.FRACTAL_FBM)
	_ridges = _noise(SEED + 6, 1.0 / 14.0, FastNoiseLite.FRACTAL_RIDGED)
	_ridges.fractal_octaves = 4
	_meander = _noise(SEED + 7, 1.0 / 50.0, FastNoiseLite.FRACTAL_FBM)
	_river_mouth = _find_mouth()
	_place_pools()
	_scatter_formations()
	var started: int = Time.get_ticks_msec()
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(SIZE * SIZE)
	var ground: PackedByteArray = PackedByteArray()
	ground.resize(SIZE * SIZE * 4)
	var half: float = float(SIZE - 1) * PIXEL * 0.5
	for row: int in range(SIZE):
		for column: int in range(SIZE):
			var spot: Vector2 = Vector2(float(column), float(row)) * PIXEL - Vector2.ONE * half
			var index: int = row * SIZE + column
			var made: Vector4 = _point(spot)
			heights[index] = made.x
			ground[index * 4] = roundi(clampf(made.y, 0.0, 1.0) * 255.0)
			ground[index * 4 + 1] = roundi(clampf(made.z, 0.0, 1.0) * 255.0)
			ground[index * 4 + 2] = roundi(clampf(made.w, 0.0, 1.0) * 255.0)
			ground[index * 4 + 3] = 255
		if row % 100 == 0:
			print("row %d of %d, %.0f s" % [row, SIZE, (Time.get_ticks_msec() - started) / 1000.0])
	var relief: Image = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RF,
			heights.to_byte_array())
	relief.convert(Image.FORMAT_RH)
	var error: Error = relief.save_exr(ProjectSettings.globalize_path(HEIGHT_PATH), true)
	print("heights written to %s: %s" % [HEIGHT_PATH, error_string(error)])
	var map: Image = Image.create_from_data(SIZE, SIZE, false, Image.FORMAT_RGBA8, ground)
	error = map.save_png(ProjectSettings.globalize_path(GROUND_PATH))
	print("ground map written to %s: %s" % [GROUND_PATH, error_string(error)])
	_write_river()
	for index: int in range(_pools.size()):
		var pool: Vector4 = _pools[index]
		print("pool %d at (%.1f, %.1f), size (%.1f, %.1f), water at %.2f m" % [index + 1, pool.x,
				pool.y, _pool_bounds[index].x * 2.0, _pool_bounds[index].y * 2.0,
				_pool_levels[index]])
	quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A seeded simplex noise at a frequency, for one feature of the island.
func _noise(seed_value: int, frequency: float, fractal: FastNoiseLite.FractalType) \
		-> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_type = fractal
	noise.fractal_octaves = 3
	return noise

# Lays out every rock formation: each cluster's main one, and its siblings round it by the seed,
# never on a pool, near the tower or out toward the sea.
func _scatter_formations() -> void:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = SEED + 10
	for cluster: Vector4 in CLUSTERS:
		_add_formation(Vector2(cluster.x, cluster.y), cluster.z, cluster.w, rolls)
		var siblings: int = rolls.randi_range(SIBLINGS_LEAST, SIBLINGS_MOST)
		for index: int in range(siblings):
			for attempt: int in range(SIBLING_TRIES):
				var way: Vector2 = Vector2.from_angle(rolls.randf() * TAU)
				var spire: bool = rolls.randf() < 0.3
				var radius: float = cluster.z * (rolls.randf_range(0.18, 0.26) if spire
						else rolls.randf_range(0.3, 0.55))
				var tall: float = cluster.w * (rolls.randf_range(0.7, 0.9) if spire
						else rolls.randf_range(0.35, 0.75))
				var centre: Vector2 = Vector2(cluster.x, cluster.y) \
						+ way * cluster.z * rolls.randf_range(1.4, 2.6)
				if _fits(centre, radius * (1.0 + WARP) + SCREE + TALUS):
					_add_formation(centre, radius, tall, rolls)
					break
	pass

# Whether a formation reaching that far round a spot keeps clear of every pool, the river, the
# tower and the sea.
func _fits(centre: Vector2, reach: float) -> bool:
	if centre.length() < ROCK_FROM_TOWER + reach or centre.length() > COAST - ROCK_FROM_SEA:
		return false
	for index: int in range(_pools.size()):
		var pool: Vector4 = _pools[index]
		if centre.distance_to(Vector2(pool.x, pool.y)) \
				< reach + _pool_reach[index] + APRON_FLAT + APRON_BLEND:
			return false
	return _river_spot(centre).y > reach + RIVER_HALF + RIVER_BANK + RIVER_LEVEE

# Adds one formation, turned and stretched its own way, with an offset of its own into the noise
# so no two are alike.
func _add_formation(centre: Vector2, radius: float, tall: float,
		rolls: RandomNumberGenerator) -> void:
	_forms.append(Vector4(centre.x, centre.y, radius, tall))
	_form_shapes.append(Vector4(rolls.randf() * PI, rolls.randf_range(1.0, STRETCH_MOST),
			rolls.randf_range(-500.0, 500.0), rolls.randf_range(-500.0, 500.0)))
	pass

# Places every pool, shapes it from a few lobes turned and stretched by the seed, and works out
# the level of its water (a little under the ground its lip is levelled to) and the round patch
# its water may fill.
func _place_pools() -> void:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = SEED + 20
	for pool: Vector4 in POOLS:
		_pools.append(pool)
		_lobe_start.append(_lobes.size())
		var reach: float = 0.0
		for index: int in range(rolls.randi_range(LOBES_LEAST, LOBES_MOST)):
			var offset: Vector2 = Vector2.ZERO if index == 0 \
					else Vector2.from_angle(rolls.randf() * TAU) * pool.z * rolls.randf_range(0.35, 0.6)
			var radius: float = pool.z * (rolls.randf_range(0.7, 0.85) if index == 0
					else rolls.randf_range(0.4, 0.65))
			var stretch: float = rolls.randf_range(1.0, 1.7)
			var shape: Transform2D = Transform2D(rolls.randf() * PI,
					Vector2(radius * stretch, radius), 0.0, Vector2(pool.x, pool.y) + offset)
			_lobes.append(shape.affine_inverse())
			_lobe_sizes.append(radius)
			reach = maxf(reach, offset.length() + radius * stretch)
		_pool_reach.append(reach * (1.0 + POOL_WARP))
		_pool_levels.append(_land(Vector2(pool.x, pool.y)) - POOL_LIP)
	_lobe_start.append(_lobes.size())
	for index: int in range(_pools.size()):
		_pool_bounds.append(_bound_pool(index))
	pass

# How far inside a pool's shore a spot lies, in metres, below zero outside it: the nearest of its
# lobes, with the shore wandering by noise sized to the pool.
func _pool_inside(spot: Vector2, index: int) -> float:
	var pool: Vector4 = _pools[index]
	var scale: float = 24.0 / pool.z
	var shift: Vector2 = Vector2(pool.x, pool.y)
	var warp: Vector2 = Vector2(_outline.get_noise_2dv(spot * scale + shift),
			_outline.get_noise_2dv(spot * scale + shift + Vector2(71.0, 13.0))) * POOL_WARP * pool.z
	var most: float = -INF
	for lobe: int in range(_lobe_start[index], _lobe_start[index + 1]):
		var local: Vector2 = _lobes[lobe] * (spot + warp)
		most = maxf(most, (1.0 - local.length()) * _lobe_sizes[lobe])
	return most

# The half-widths of the round patch a pool's water may fill: the ellipse round its middle that
# holds all of the pool with a margin to spare.
func _bound_pool(index: int) -> Vector2:
	var pool: Vector4 = _pools[index]
	var middle: Vector2 = Vector2(pool.x, pool.y)
	var reach: int = ceili(_pool_reach[index]) + 2
	var found: PackedVector2Array = PackedVector2Array()
	var most: Vector2 = Vector2.ONE
	for step_z: int in range(-reach * 2, reach * 2 + 1):
		for step_x: int in range(-reach * 2, reach * 2 + 1):
			var off: Vector2 = Vector2(float(step_x), float(step_z)) * 0.5
			if _pool_inside(middle + off, index) > -POOL_MARGIN:
				found.append(off)
				most = most.max(off.abs())
	var scale: float = 0.0
	for off: Vector2 in found:
		scale = maxf(scale, (off / most).length())
	return most * scale + Vector2.ONE * POOL_MARGIN

# The island at one spot: its height in metres, how much of it is rock, how damp it is, and how
# alive.
func _point(spot: Vector2) -> Vector4:
	var height: float = _land(spot)
	var rock: float = 0.0
	for index: int in range(_forms.size()):
		var rise: Vector2 = _formation(spot, index)
		height = maxf(height, rise.x)
		rock = maxf(rock, rise.y)
	var damp: float = _river_damp(spot)
	var fertile: float = _river_fertile(spot)
	for index: int in range(_pools.size()):
		var dug: Vector3 = _pool(spot, index, height)
		height = dug.x
		damp = maxf(damp, dug.y)
		fertile = maxf(fertile, dug.z)
	return Vector4(maxf(_coast(spot, height), _river_floor(spot)), rock, damp,
			fertile * (1.0 - rock))

# The land before rock and pools: dunes growing away from the tower, and taller still toward the
# right of the map, fields of big dunes, a flat plaza, dry lakes and the river.
func _land(spot: Vector2) -> float:
	var distance: float = spot.length()
	var way: Vector2 = WIND.normalized()
	var reach: float = lerpf(DUNE_NEAR, DUNE_FAR,
			smoothstep(PLAZA + PLAZA_EASE, COAST * 0.8, distance)) \
			* (1.0 + RIGHT_DUNES * smoothstep(0.25, 0.7, spot.dot(MAP_RIGHT) / COAST))
	var dunes: float = _dune_wave(spot, way, DUNE_LENGTH, DUNE_RISE) * 2.0 - 1.0 \
			+ (_dune_wave(spot, way.rotated(CROSS_TURN), CROSS_LENGTH, DUNE_RISE) * 2.0 - 1.0) \
			* CROSS_SHARE
	var segment: float = 0.4 + 0.6 * clampf(_crest.get_noise_2dv(spot) * 0.5 + 0.5, 0.0, 1.0)
	var height: float = dunes * segment * reach + _swell.get_noise_2dv(spot) * SWELL
	var erg: float = _ellipse_share(spot, ERGS, 0.45)
	height += erg * ERG_HEIGHT * (0.3 + 0.7 * _dune_wave(spot, way, ERG_LENGTH, ERG_RISE)
			* (0.6 + 0.4 * segment))
	height *= smoothstep(PLAZA, PLAZA + PLAZA_EASE, distance)
	height = lerpf(height, PAN_LEVEL, _ellipse_share(spot, PANS, 0.55))
	return _river(spot, height)

# One family of dunes across a wind, from 0 to 1: a long back that steepens toward a sharp crest,
# then a slip face that falls hard from the crest and eases out at its foot.
func _dune_wave(spot: Vector2, way: Vector2, length: float, rise: float) -> float:
	var phase: float = spot.dot(way) / length + _bend.get_noise_2dv(spot) * DUNE_BEND / length
	var part: float = phase - floorf(phase)
	if part < rise:
		return pow(part / rise, 1.6)
	var fall: float = (part - rise) / (1.0 - rise)
	return (1.0 - fall) * (1.0 - fall)

# How much of the nearest of some ellipses covers a spot, easing out past a share of its radii.
func _ellipse_share(spot: Vector2, ellipses: Array[Rect2], from: float) -> float:
	var most: float = 0.0
	for one: Rect2 in ellipses:
		var reach: Vector2 = (spot - one.position) / one.size
		most = maxf(most, 1.0 - smoothstep(from, 1.0, reach.length()))
	return most

# How far along the river's axis its mouth lies: where its middle reaches the sea.
func _find_mouth() -> float:
	var length: float = (RIVER_TO - RIVER_FROM).length() - RIVER_PAST_COAST
	var travelled: float = 0.0
	while travelled < length and _inland(_river_middle(travelled)) > 0.0:
		travelled += 1.0
	return travelled

# The middle of the river at a distance along its axis.
func _river_middle(travelled: float) -> Vector2:
	var along: Vector2 = (RIVER_TO - RIVER_FROM).normalized()
	return RIVER_FROM + along * travelled + Vector2(-along.y, along.x) * _sway(travelled)

# How far the river's middle swings aside at a distance along its axis.
func _sway(travelled: float) -> float:
	return sin(travelled / RIVER_BEND * TAU) * RIVER_SWAY \
			+ _meander.get_noise_1d(travelled) * RIVER_SWAY * 0.5

# Where a spot lies against the river: how far along its axis (held between its spring and its
# end, a little past its mouth), and how far from its middle, round both ends.
func _river_spot(spot: Vector2) -> Vector2:
	var along: Vector2 = (RIVER_TO - RIVER_FROM).normalized()
	var end: float = _river_mouth + RIVER_PAST_COAST
	var from: Vector2 = spot - RIVER_FROM
	var travelled: float = from.dot(along)
	var reach: float = clampf(travelled, 0.0, end)
	var off: float = from.dot(Vector2(-along.y, along.x)) - _sway(reach)
	var slope: float = (_sway(reach + 1.0) - _sway(reach - 1.0)) * 0.5
	var gap: float = absf(off) / sqrt(1.0 + slope * slope)
	if travelled < 0.0 or travelled > end:
		gap = Vector2(travelled - reach, gap).length()
	return Vector2(reach, gap)

# The river's water at a distance along its axis: from its spring down to the sea's level at its
# mouth.
func _river_surface(travelled: float) -> float:
	return lerpf(RIVER_TOP, SEA_LEVEL, clampf(travelled / maxf(_river_mouth, 1.0), 0.0, 1.0))

# How deep the river runs down its middle at a distance along its axis: barely at its spring,
# then deep enough in the middle that a wader has only their head and shoulders out of it, and
# shallowing as it nears the sea, its bed kept above the sea's level (or the sea would fill it
# too) until the bar at its mouth.
func _river_depth(travelled: float) -> float:
	var depth: float = RIVER_DEPTH * lerpf(0.15, 1.0, smoothstep(0.0, RIVER_SPRING, travelled))
	return maxf(minf(depth, _river_surface(travelled) - SEA_LEVEL - POOL_ABOVE_SEA),
			minf(depth, RIVER_MOUTH_DEPTH))

# The river at a spot, over the land there: its bed dug under its water, rounded across and
# shallowing to nothing at its edges, banks rising from it, and the land along it held above its
# water so it spills nowhere. Spots away from it keep the land.
func _river(spot: Vector2, land: float) -> float:
	var place: Vector2 = _river_spot(spot)
	var outer: float = RIVER_HALF + RIVER_BANK + RIVER_LEVEE
	if place.y > outer:
		return land
	var half: float = lerpf(1.5, RIVER_HALF, smoothstep(0.0, RIVER_SPRING, place.x))
	var water: float = _river_surface(place.x)
	var bank: float = maxf(land, water + RIVER_LIP)
	if place.y < half:
		var across: float = place.y / half
		return water - _river_depth(place.x) * (1.0 - across * across)
	if place.y < half + RIVER_BANK:
		return lerpf(water, bank, smoothstep(half, half + RIVER_BANK, place.y))
	return lerpf(bank, land, smoothstep(half + RIVER_BANK, outer, place.y))

# The least the ground may stand at a spot beside the river so its water spills nowhere, even
# where the beach falls toward the sea: its banks rise from its waterline to a lip over it. It
# holds nothing in the river itself, away from it, or out at sea.
func _river_floor(spot: Vector2) -> float:
	var place: Vector2 = _river_spot(spot)
	var half: float = lerpf(1.5, RIVER_HALF, smoothstep(0.0, RIVER_SPRING, place.x))
	if place.y < half or place.y > half + RIVER_BANK or _inland(spot) < 0.0:
		return -INF
	return _river_surface(place.x) + RIVER_LIP * smoothstep(half, half + RIVER_BANK, place.y)

# How damp the river leaves the sand at a spot: all of its bed, fading up its banks.
func _river_damp(spot: Vector2) -> float:
	var place: Vector2 = _river_spot(spot)
	var half: float = lerpf(1.5, RIVER_HALF, smoothstep(0.0, RIVER_SPRING, place.x))
	return 1.0 - smoothstep(half, half + DAMP_REACH, place.y)

# How alive the river leaves the ground at a spot: all of its bed and a couple of metres up its
# banks, that edge wandering by noise so it never runs parallel to the water; alive enough for soil
# but not for grass (`SOIL_LIFE`), which grows only where life is painted on thicker.
func _river_fertile(spot: Vector2) -> float:
	var place: Vector2 = _river_spot(spot)
	var half: float = lerpf(1.5, RIVER_HALF, smoothstep(0.0, RIVER_SPRING, place.x))
	var edge: float = SOIL_REACH + _outline.get_noise_2dv(spot * 0.5) * SOIL_WOBBLE
	return (1.0 - smoothstep(edge - 1.0, edge + 1.0, place.y - half)) * SOIL_LIFE

# Writes the river's course along the surface of its water, from its spring to a little past its
# mouth, for the River node to lay its water along.
func _write_river() -> void:
	var last: float = _river_mouth + RIVER_PAST_COAST
	var count: int = ceili(last / RIVER_STEP)
	var points: PackedVector3Array = PackedVector3Array()
	for index: int in range(count + 1):
		var travelled: float = last * float(index) / float(count)
		var middle: Vector2 = _river_middle(travelled)
		points.append(Vector3(middle.x, _river_surface(travelled), middle.y))
	var course: Curve3D = Curve3D.new()
	for index: int in range(points.size()):
		var handle: Vector3 = (points[mini(index + 1, points.size() - 1)]
				- points[maxi(index - 1, 0)]) / 6.0
		course.add_point(points[index], -handle, handle)
	var error: Error = ResourceSaver.save(course, RIVER_PATH)
	print("river written to %s, %d points, its mouth %.0f m along: %s" % [RIVER_PATH,
			points.size(), _river_mouth, error_string(error)])
	pass

# One rock formation at a spot, as its height and how much rock covers the spot, shaped the way
# desert rock weathers (a mesa or a butte): a talus of fallen rock leaning against its foot, a
# near-sheer cliff above it cut back by gullies, and a flat caprock on top; the big ones stand in
# two tiers, a butte on a wider bench. Its outline is
# stretched and warped by noise, and scree spills onto the sand beyond the talus. Spots too far
# away get no height at all.
func _formation(spot: Vector2, index: int) -> Vector2:
	var form: Vector4 = _forms[index]
	var shape: Vector4 = _form_shapes[index]
	var away: Vector2 = spot - Vector2(form.x, form.y)
	var reach: float = form.z * (shape.y + WARP) + TALUS + SCREE
	if away.length_squared() > reach * reach:
		return Vector2(-INF, 0.0)
	var shift: Vector2 = Vector2(shape.z, shape.w)
	var scale: float = 16.0 / form.z
	var warp: Vector2 = Vector2(_outline.get_noise_2dv(spot * scale + shift),
			_outline.get_noise_2dv(spot * scale + shift + Vector2(71.0, 13.0))) * WARP * form.z
	var local: Vector2 = (away + warp).rotated(-shape.x)
	local.x /= shape.y
	var gully: float = _ridges.get_noise_2dv(spot * scale * 2.5 + shift) * 0.5 + 0.5
	var inside: float = form.z - local.length() - gully * GULLY * form.z
	var rock: float = 1.0 - smoothstep(0.0, SCREE, -inside + _rock.get_noise_2dv(spot) * 1.5)
	if inside < -TALUS:
		return Vector2(-INF, rock)
	var tall: float = form.w * (1.0 - CAP_SWELL + CAP_SWELL * _swell.get_noise_2dv(spot * 0.3))
	var talus_top: float = tall * TALUS_SHARE
	var rubble: float = _rock.get_noise_2dv(spot * 1.7) * ROUGH * 2.0
	if inside < 0.0:
		var slope: float = pow(1.0 + inside / TALUS, 2.2)
		return Vector2(talus_top * slope + rubble * slope, maxf(rock, slope * 0.6))
	var tiered: bool = form.z > TIER_FROM
	var lower: float = tall * BENCH_SHARE if tiered else tall
	var height: float = lerpf(talus_top, lower, smoothstep(0.0, CLIFF, inside))
	var upper_edge: float = form.z * BENCH_REACH
	if tiered:
		height = lerpf(height, tall, smoothstep(upper_edge, upper_edge + CLIFF, inside))
	return Vector2(height + _rock.get_noise_2dv(spot) * ROUGH, 1.0)

# One pool at a spot: a clearing levelled round it to its lip and held there across the patch its
# water may fill, the bowl dug under its water (never down to the sea's level, or the sea would
# fill it too), and how damp that leaves the ground, as the new height, the damp and the life
# (none: a pool's shore is white sand).
func _pool(spot: Vector2, index: int, height: float) -> Vector3:
	var pool: Vector4 = _pools[index]
	var middle: Vector2 = Vector2(pool.x, pool.y)
	var reach: float = _pool_reach[index] + APRON_FLAT + APRON_BLEND
	if spot.distance_squared_to(middle) > reach * reach:
		return Vector3(height, 0.0, 0.0)
	var level: float = _pool_levels[index]
	var lip: float = level + POOL_LIP
	var inside: float = _pool_inside(spot, index)
	var shaped: float = lerpf(height, lip, 1.0 - smoothstep(APRON_FLAT, APRON_FLAT + APRON_BLEND,
			-inside))
	if ((spot - middle) / _pool_bounds[index]).length_squared() <= 1.0:
		shaped = maxf(shaped, lip)
	if inside > 0.0:
		var share: float = clampf(inside / (pool.z * POOL_BOWL), 0.0, 1.0)
		var deepest: float = minf(pool.w, level - SEA_LEVEL - POOL_ABOVE_SEA)
		shaped = lip - (deepest + POOL_LIP) * share * (2.0 - share)
	var damp: float = 1.0 - smoothstep(-pool.z * 0.3, DAMP_REACH, -inside)
	return Vector3(shaped, damp, 0.0)

# How far inside the island's edge a spot lies, in metres, below zero out at sea.
func _inland(spot: Vector2) -> float:
	var bearing: float = spot.angle()
	var ring: Vector2 = Vector2(cos(bearing), sin(bearing))
	var edge: float = COAST + COAST_WANDER * _shore.get_noise_2dv(ring * 60.0) \
			+ BAYS * _shore.get_noise_2dv(ring * 200.0 + Vector2(300.0, 0.0))
	return edge - (spot / ISLAND_STRETCH).length()

# The island's edge: a low beach the waves run up, a steeper one above it that only ever lowers
# the land toward the beach (the river's bed runs on through it), then under the water a
# shelf shallow enough to wade, as wide as a few steps or as a field, and the seabed falling into
# the deep beyond it, over a sharp drop in places and a long gentle slope in others.
func _coast(spot: Vector2, land: float) -> float:
	var inland: float = _inland(spot)
	if inland >= LOW_BEACH + HIGH_BEACH:
		return land
	if inland >= LOW_BEACH:
		return minf(lerpf(SEA_LEVEL + LOW_RISE, land, smoothstep(LOW_BEACH,
				LOW_BEACH + HIGH_BEACH, inland)), land)
	if inland >= 0.0:
		return minf(SEA_LEVEL + LOW_RISE * inland / LOW_BEACH, land)
	var ring: Vector2 = spot.normalized()
	var shelf: float = maxf(SHELF + SHELF_WANDER
			* _shore.get_noise_2dv(ring * 80.0 + Vector2(90.0, 0.0)), SHELF_LEAST)
	var drop: float = lerpf(DROP_SHARP, DROP_GENTLE, smoothstep(-0.2, 0.2,
			_shore.get_noise_2dv(ring * 60.0 + Vector2(-200.0, 50.0))))
	var out: float = -inland
	if out < shelf:
		var bars: float = _swell.get_noise_2dv(spot * 3.0) * 0.04
		return SEA_LEVEL - SHELF_DEPTH * pow(out / shelf, SHELF_EASE) + bars
	if out < shelf + drop:
		return lerpf(SEA_LEVEL - SHELF_DEPTH, SEA_LEVEL - DROP_DEPTH,
				smoothstep(0.0, drop, out - shelf))
	return lerpf(SEA_LEVEL - DROP_DEPTH, SEABED, smoothstep(0.0, DEEP_SLOPE, out - shelf - drop))
