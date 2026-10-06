class_name ScatterPlacer
extends RefCounted

# The rules the Scatter lays its cells by, made to run on a worker thread: where each kind's
# instances stand in a cell, and the rows its MultiMeshes are drawn from. Everything they read is
# handed over when the placer is made and never changed after (the kinds and how tall each model
# stands, the land as the terrain held it (TerrainSnapshot), how much rock lies round every spot,
# the groves' noise and the sea's level), and they touch no node, so any number of threads may lay
# cells at once. A cell is seeded by its square and its kind, so it stands the same whenever and
# on whichever thread it is laid, and a kind growing beside another finds the other's instances
# where they stand.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RECORD: int = 8
const NEAR_ROCK_LEVEL: int = 3
const GROVE_SEED: int = 811

# -------------------------------------------------------------------------------------------------

var kinds: Array[ScatterKind] = []
var density: float = 1.0
var land: TerrainSnapshot = null
var sea_level: float = -INF

var _tall: Array[PackedFloat32Array] = []
var _groves: FastNoiseLite = FastNoiseLite.new()
var _near_bytes: PackedByteArray = PackedByteArray()
var _near_width: int = 0
var _near_height: int = 0
var _lava_bytes: PackedByteArray = PackedByteArray()
var _lava_area: Rect2 = Rect2()
var _lava_width: int = 0
var _lava_height: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# A placer for a set of kinds, each model's height beside it, over the land and the ground map
# (the image the terrain reads it from, averaged here into the rock round every spot).
static func over(every_kind: Array[ScatterKind], model_heights: Array[PackedFloat32Array],
		snapshot: TerrainSnapshot, map: Image, sea: float, thickness: float) -> ScatterPlacer:
	var made: ScatterPlacer = ScatterPlacer.new()
	made.kinds = every_kind
	made._tall = model_heights
	made.land = snapshot
	made.sea_level = sea
	made.density = thickness
	made._groves.seed = GROVE_SEED
	made._groves.frequency = 1.0
	made._groves.fractal_type = FastNoiseLite.FRACTAL_FBM
	made._groves.fractal_octaves = 2
	made._read_near_rock(map)
	return made

# Keeps every kind off the lava a lava map shows (its red) over an area of the map.
func keep_off_lava(map: Image, area: Rect2) -> void:
	if map == null:
		return
	var plain: Image = map.duplicate() as Image
	plain.clear_mipmaps()
	plain.convert(Image.FORMAT_RGBA8)
	_lava_bytes = plain.get_data()
	_lava_area = area
	_lava_width = plain.get_width()
	_lava_height = plain.get_height()
	pass

# The size of the cells a kind is laid in: its own, or for a kind growing beside another, the
# other's, so it finds the other's instances in the same cell.
static func cell_of(kind: ScatterKind) -> float:
	return kind.beside.cell if kind.beside != null else kind.cell

# -------------------------------------------------------------------------------------------------

# Works a cell out: every instance of its kind in it, the rows of one MultiMesh a model, and the
# trunks and boulders in it big enough to stand solid.
func lay_out(cell: ScatterCell) -> void:
	var kind: ScatterKind = kinds[cell.key.z]
	var records: PackedFloat32Array = placements(kind, cell.key.z,
			Vector2i(cell.key.x, cell.key.y))
	var buffers: Array[PackedFloat32Array] = []
	for model: int in range(kind.models.size()):
		buffers.append(PackedFloat32Array())
	var spots: PackedVector4Array = PackedVector4Array()
	for at: int in range(0, records.size(), RECORD):
		var model: int = int(records[at + 2])
		var placed_at: Transform3D = _transform_of(kind, cell.key.z, records, at)
		buffers[model].append_array(_row_of(placed_at, records[at + 7], records[at + 4]))
		var size: float = records[at + 3]
		if kind.solid > 0.0 and size >= kind.solid_from:
			spots.append(Vector4(records[at], records[at + 1], kind.solid * size,
					kind.solid_height * size))
	cell.records = records
	cell.buffers = buffers
	cell.solid_spots = spots
	pass

# Works out one cell of a batch, as one index of a group task spread over the worker threads.
func lay_out_one_of(index: int, batch: Array[ScatterCell]) -> void:
	lay_out(batch[index])
	pass

# Every instance of a kind in a cell, as records of RECORD numbers: x and z on the map, its model,
# its size, its turn, its lean along x and z, and its tone. Seeded by the cell and the kind, and
# drawing the same numbers for every candidate whether it is kept or not, so a cell is always laid
# the same, and a kind growing beside another finds the other's instances where they stand.
func placements(kind: ScatterKind, index: int, cell: Vector2i) -> PackedFloat32Array:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = hash(Vector3i(cell.x, cell.y, index * 7919 + 13))
	var records: PackedFloat32Array = PackedFloat32Array()
	if kind.beside != null:
		var parent: int = kinds.find(kind.beside)
		if parent < 0:
			return records
		var parents: PackedFloat32Array = placements(kind.beside, parent, cell)
		for at: int in range(0, parents.size(), RECORD):
			var count: int = rolls.randi_range(kind.beside_count.x, kind.beside_count.y)
			for child: int in range(count):
				var way: Vector2 = Vector2.from_angle(rolls.randf() * TAU) * rolls.randf_range(
						kind.beside_reach.x, kind.beside_reach.y) * parents[at + 3]
				var spot: Vector2 = Vector2(parents[at], parents[at + 1]) + way
				_consider(kind, spot, rolls, records, false)
		return records
	var count_side: int = maxi(ceili(cell_of(kind) / (kind.spacing
			/ sqrt(maxf(density, 0.01)))), 1)
	var step: float = cell_of(kind) / float(count_side)
	var corner: Vector2 = Vector2(cell) * cell_of(kind)
	for down: int in range(count_side):
		for across: int in range(count_side):
			var spot: Vector2 = corner + (Vector2(float(across), float(down))
					+ Vector2(rolls.randf(), rolls.randf())) * step
			_consider(kind, spot, rolls, records, true)
	return records

# How much of a kind the ground at a spot suits, 0 to 1: its region, its life, no more rock or
# damp than it bears, rock near enough (or not too near), dry and gentle enough, inside a grove
# where the kind grows in groves, and never on lava.
func suits(kind: ScatterKind, spot: Vector2, groves: bool = true) -> float:
	if _on_lava(spot):
		return 0.0
	var laid: Color = land.laid_at(spot.x, spot.y)
	var blend: float = maxf(kind.region_ease, 0.001)
	var fit: float = smoothstep(kind.regions.x - blend, kind.regions.x + blend, laid.a) \
			* (1.0 - smoothstep(kind.regions.y - blend, kind.regions.y + blend, laid.a))
	if fit <= 0.0 or laid.r > kind.rock_most or laid.g > kind.damp_most:
		return 0.0
	if laid.b > kind.life_most:
		return 0.0
	if kind.life.y > kind.life.x:
		fit *= smoothstep(kind.life.x, kind.life.y, laid.b)
	if fit <= 0.0:
		return 0.0
	if kind.near_rock.x >= 0.0:
		var near: float = _rock_near(spot)
		if near < kind.near_rock.x or near > kind.near_rock.y:
			return 0.0
		fit *= smoothstep(kind.near_rock.x, kind.near_rock.x + 0.15, near)
	if land.height_at(spot.x, spot.y) < sea_level + kind.above_sea \
			or land.slope_at(spot.x, spot.y) > kind.steep_most:
		return 0.0
	if groves and kind.groves > 0.0:
		var grove: float = _groves.get_noise_2d(spot.x / kind.grove_size,
				spot.y / kind.grove_size) * 0.5 + 0.5
		fit *= smoothstep(kind.groves - 0.12, kind.groves + 0.12, grove)
	return fit

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The ground map's rock averaged over a few metres round every spot (a mip of it), for kinds that
# stand where rock is near.
func _read_near_rock(map: Image) -> void:
	if map == null:
		return
	var coarse: Image = map.duplicate() as Image
	coarse.generate_mipmaps()
	_near_width = maxi(coarse.get_width() >> NEAR_ROCK_LEVEL, 1)
	_near_height = maxi(coarse.get_height() >> NEAR_ROCK_LEVEL, 1)
	var start: int = coarse.get_mipmap_offset(NEAR_ROCK_LEVEL)
	_near_bytes = coarse.get_data().slice(start, start + _near_width * _near_height * 4)
	pass

# How much rock lies round a spot of the map, 0 to 1, from the averaged map.
func _rock_near(spot: Vector2) -> float:
	if _near_bytes.is_empty():
		return 0.0
	var cell: float = land.pixel_size * float(1 << NEAR_ROCK_LEVEL)
	var pixel: Vector2i = Vector2i(((spot - land.corner) / cell).floor())
	if pixel.x < 0 or pixel.y < 0 or pixel.x >= _near_width or pixel.y >= _near_height:
		return 0.0
	return float(_near_bytes[(pixel.y * _near_width + pixel.x) * 4]) / 255.0

# Whether a spot lies on lava or within a couple of metres of it, by the lava map's red.
func _on_lava(spot: Vector2) -> bool:
	if _lava_bytes.is_empty():
		return false
	var texel: Vector2i = Vector2i(((spot - _lava_area.position) / _lava_area.size
			* Vector2(float(_lava_width), float(_lava_height))).floor())
	if texel.x < 2 or texel.y < 2 or texel.x >= _lava_width - 2 or texel.y >= _lava_height - 2:
		return false
	for step: Vector2i in [Vector2i(0, 0), Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2),
			Vector2i(0, -2)]:
		var at: Vector2i = texel + step
		if _lava_bytes[(at.y * _lava_width + at.x) * 4] > 12:
			return true
	return false

# Weighs one candidate of a kind at a spot, drawing the same numbers whether it is kept or not, and
# keeps it as often as the ground there suits the kind.
func _consider(kind: ScatterKind, spot: Vector2, rolls: RandomNumberGenerator,
		records: PackedFloat32Array, groves: bool) -> void:
	var luck: float = rolls.randf()
	var model: int = rolls.randi_range(0, maxi(kind.models.size() - 1, 0))
	var grown: float = rolls.randf()
	var turn: float = rolls.randf() * TAU
	var lean: Vector2 = Vector2(rolls.randf() - 0.5, rolls.randf() - 0.5) * 2.0
	var tone: float = rolls.randf() * 2.0 - 1.0
	if luck >= kind.share * suits(kind, spot, groves):
		return
	records.append_array(PackedFloat32Array([spot.x, spot.y, float(model),
			lerpf(kind.size.x, kind.size.y, grown), turn, lean.x * kind.tilt,
			lean.y * kind.tilt, tone]))
	pass

# Where one instance stands: on the ground under its spot, sunk by part of its model's height,
# turned, leaning a little (or lying along the slope), and sized, taller or squatter by its tone.
func _transform_of(kind: ScatterKind, index: int, records: PackedFloat32Array,
		at: int) -> Transform3D:
	var x: float = records[at]
	var z: float = records[at + 1]
	var size: float = records[at + 3]
	var tall: float = _tall[index][int(records[at + 2])]
	var ground: float = land.height_at(x, z)
	var frame: Basis = Basis(Vector3.UP, records[at + 4])
	if kind.follow_slope:
		var step: float = 0.5
		var up: Vector3 = Vector3(land.height_at(x - step, z) - land.height_at(x + step, z),
				step * 2.0, land.height_at(x, z - step) - land.height_at(x, z + step))
		up = up.normalized()
		var axis: Vector3 = Vector3.UP.cross(up)
		if axis.length() > 0.001:
			frame = Basis(axis.normalized(), Vector3.UP.angle_to(up)) * frame
	frame = Basis(Vector3.RIGHT, records[at + 5]) * Basis(Vector3.FORWARD, records[at + 6]) \
			* frame
	var stretched: float = lerpf(kind.stretch.x, kind.stretch.y, records[at + 7] * 0.5 + 0.5)
	frame = frame.scaled(Vector3(size, size * stretched, size))
	return Transform3D(frame, Vector3(x, ground - kind.sink * tall * size * stretched, z))

# One instance as a MultiMesh row: a 3 x 4 matrix, row by row, then its custom data (its luck and
# its tone).
func _row_of(placement: Transform3D, tone: float, turn: float) -> PackedFloat32Array:
	var shape: Basis = placement.basis
	return PackedFloat32Array([shape.x.x, shape.y.x, shape.z.x, placement.origin.x,
			shape.x.y, shape.y.y, shape.z.y, placement.origin.y,
			shape.x.z, shape.y.z, shape.z.z, placement.origin.z,
			fposmod(turn, 1.0), tone, 0.0, 0.0])
