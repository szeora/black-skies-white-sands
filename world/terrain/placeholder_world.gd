extends SceneTree

# Writes the placeholder world in exactly the form Roberto's own terrain will arrive in, so
# replacing it later is replacing files: world/terrain/height.exr, the heights in metres;
# world/terrain/ground.png, the ground map (red is rock, green is damp ground, blue is how alive
# the ground is, alpha is the region: 1 the white desert, 0.5 the mountains, 0 the forest);
# world/terrain/river*.tres, each river's course along the surface of its water; and
# world/terrain/outcrops.tres, where the rock formations stand as meshes; and the map's aerial
# sheet, assets/textures/placeholder/world_map.png, a shaded picture of the ground from above. It
# prints where it dug each pool and the middle of every basin along the mountain trails, for
# world/overworld.tscn to place the pools and the packs.
#
# The world is laid out on the map with north up: `u` runs east (+x) and `v` north (-z). The tower
# stands in the white desert; the mountains run off to its west (on the left as the camera first
# looks north), rocky and cut by trails that open into basins; the forest wraps round the far end
# of the mountains. The whole continent stands well over the sea on rocky sides, and comes down
# to it only where sand meets it: all along the desert's wide beaches, and in the coves of the
# mountains and the forest. Once everything is built, no slope on land is left steeper than
# `CAP_SLOPE` (Roberto, October 2026: no abrupt falls a walker cannot climb back up), so every
# height the land rises to is walked up, never fallen from; only the rock meshes stand sheer.
#
# Run it with
#   Godot --headless --path . --script res://world/terrain/placeholder_world.gd
# and it imports what it wrote and bakes the moon's shadows over it (MoonShade) itself. It takes
# two minutes or so:
# GDScript barely gains from threads (they contend), so the script hands bands of rows to copies
# of itself, one process a core, puts their parts together, and hands them out again to work the
# rock out once the slopes are capped.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HEIGHT_PATH: String = "res://world/terrain/height.exr"
const GROUND_PATH: String = "res://world/terrain/ground.png"
const OUTCROPS_PATH: String = "res://world/terrain/outcrops.tres"
const RIVER_PATHS: Array[String] = ["res://world/terrain/river.tres",
		"res://world/terrain/river_north.tres", "res://world/terrain/river_west.tres"]
const SHEET_PATH: String = "res://assets/textures/placeholder/world_map.png"
const COLUMNS: int = 6657
const ROWS: int = 4289
const PIXEL: float = 0.5
const MIDDLE: Vector2 = Vector2(-512.0, -144.0)
const LAVA_PATH: String = "res://world/terrain/lava.png"
const LAVA_LAYOUT_PATH: String = "res://world/terrain/lava.tres"
const SEED: int = 29
const FIELD_CELL: float = 1.0
const BANDS: int = 10
const PARTS: String = "user://world_parts"
const BUILD_FLAG: String = "--band="
const FINISH_FLAG: String = "--finish="
const CAP_SLOPE: float = 0.8
const CAP_UNDER: float = 2.0
const RIM_SAMPLES: int = 72
const BANK_WAYS: int = 12
const RIVER_DRAWN: float = 11.5
const SHEET_SIDE: int = 2048
const SHEET_SPAN: float = 3456.0
const SHEET_WATER: Color = Color(0.16, 0.34, 0.5)
const SHEET_LAVA: Color = Color(0.95, 0.32, 0.06)
const SHEET_ASH: Color = Color(0.16, 0.15, 0.16)

# -------------------------------------------------------------------------------------------------

const SEA_LEVEL: float = -11.0
const COAST_WANDER: float = 22.0
const BAYS: float = 12.0
const COVES: float = 34.0
const UNION: float = 140.0
const COAST_SWING: float = 40.0
const LOW_BEACH: float = 14.0
const LOW_RISE: float = 0.6
const HIGH_BEACH: float = 24.0
const BEACH_GRADE: float = 0.1
const BEACH_MOST: float = 240.0
const SHELF: float = 24.0
const SHELF_WANDER: float = 14.0
const SHELF_LEAST: float = 3.0
const SHELF_DEPTH: float = 0.9
const SHELF_EASE: float = 1.3
const DROP_SHARP: float = 12.0
const DROP_GENTLE: float = 40.0
const DROP_DEPTH: float = 8.0
const DEEP_SLOPE: float = 45.0
const SEABED: float = SEA_LEVEL - 19.0
const CLIFF_FACE: float = 3.0
const CLIFF_LEAST: float = 6.0
const CLIFF_RUN: float = 0.45
const SHOULDER: float = 12.0
const BROW_DROP: float = 0.3
const OPEN_SEA: float = 170.0

# -------------------------------------------------------------------------------------------------

const DESERT_MIDDLE: Vector2 = Vector2(120.0, 0.0)
const DESERT_RADII: Vector2 = Vector2(780.0, 640.0)
const RANGE_MIDDLE: Vector2 = Vector2(-950.0, 0.0)
const RANGE_RADII: Vector2 = Vector2(380.0, 330.0)
const RANGE_CORE: Vector2 = Vector2(345.0, 290.0)
const RANGE_POWER: float = 3.0
const WOODS_MIDDLE: Vector2 = Vector2(-1420.0, 0.0)
const VOLCANO_MIDDLE: Vector2 = Vector2(-880.0, 620.0)
const VOLCANO_RADII: Vector2 = Vector2(360.0, 300.0)
const VOLCANO_PEAK: float = 170.0
const VOLCANO_SHAPE: float = 1.3
const VOLCANO_BLEND: float = 80.0
const VOLCANO_GULLIES: float = 9.0
const CRATER_RADIUS: float = 70.0
const CRATER_DEPTH: float = 28.0
const LAVA_HALF: float = 4.0
const LAVA_SPRING: float = 20.0
const LAVA_EDGE: float = 2.0
const LAVA_LEVEE: float = 3.0
const LAVA_SINK: float = 1.5
const LAVA_SMOOTH: int = 6
const LAVA_REACH: float = 40.0
const LAVA_GLOW: float = 30.0
const LAVA_COOLING: float = 600.0
const LAVA_COOLEST: float = 0.45
const LAVA_LAKE_SINK: float = 1.0
const LAVA_LAKE_HEAT: float = 0.9
const LAKE_LOBES: float = 0.2
const LAVA_MAP_MIDDLE: Vector2 = Vector2(-880.0, -620.0)
const LAVA_MAP_SIDE: int = 1024
const LAVA_LIGHT_STEP: float = 24.0
const WOODS_RADII: Vector2 = Vector2(430.0, 560.0)
const REGION_WARP: float = 80.0
const REGION_BLEND: float = 70.0

# -------------------------------------------------------------------------------------------------

const PLAZA: float = 40.0
const PLAZA_EASE: float = 60.0
const DESERT_REACH: float = 700.0
const WIND: Vector2 = Vector2(0.94, 0.34)
const CROSS_TURN: float = 0.9
const DUNE_LENGTH: float = 80.0
const CROSS_LENGTH: float = 48.0
const CROSS_SHARE: float = 0.35
const DUNE_RISE: float = 0.68
const DUNE_BEND: float = 28.0
const DUNE_NEAR: float = 1.0
const DUNE_FAR: float = 4.0
const ERG_LENGTH: float = 200.0
const ERG_RISE: float = 0.7
const ERG_HEIGHT: float = 32.0
const SWELL: float = 3.0
const PAN_LEVEL: float = -0.5
const PAN_SALT: float = 0.25
const RIGHT_DUNES: float = 0.8
const BARCHAN_CELL: float = 92.0
const BARCHAN_HEIGHT: float = 9.0
const BARCHAN_LENGTH: float = 30.0
const MOUND_SHARE: float = 0.15
const SCREE: float = 7.0
const SHORE_DUNES: Vector2 = Vector2(80.0, 280.0)

# -------------------------------------------------------------------------------------------------

const FOOT_RISE: float = 24.0
const FOOT_REACH: float = 220.0
const PEAK: float = 200.0
const PEAK_FROM: float = 10.0
const PEAK_FULL: float = 160.0
const TRAIL_HALF: float = 2.5
const VALLEY_HALF: float = 11.0
const PATH_HALF: float = 1.8
const TRAIL_SHOULDER: float = 2.0
const RANGE_WALL: float = 26.0
const WALL_CAP: float = 7.0
const WALL_SLOPE: float = 0.55
const WOODS_WALL: float = 22.0
const TRAIL_GRADE: float = 0.08
const TRAIL_STEP: float = 2.0
const TRAIL_REACH: float = 64.0
const BED_SOFT: float = 7.0
const BASIN_HOLD: float = 200.0
const JOIN_REACH: float = 24.0
const PATH_LIFE: float = 1.0
const SCRUB_LIFE: float = 0.56
const VALLEY_LIFE: float = 0.7
const MEADOW_LIFE: float = 0.72

# -------------------------------------------------------------------------------------------------

const HILLS: float = 16.0
const HILLS_BASE: float = 10.0
const WOODS_LIFE: float = 0.78
const RIVER_REACH: float = 64.0
const RIVER_BANK: float = 5.0
const RIVER_LEVEE: float = 3.0
const RIVER_LIP: float = 0.45
const RIVER_DEPTH: float = 1.25
const RIVER_MOUTH_DEPTH: float = 0.5
const COURSE_DROP: float = 0.25
const RIVER_SPRING: float = 30.0
const RIVER_VALLEY: float = 34.0
const RIVER_HOLD: float = 12.5
const RIVER_OUTFALL: float = 60.0
const RIVER_SINK: float = 1.2
const DESERT_SINK: float = 0.5
const RIVER_SMOOTH: int = 8
const RIVER_PAST_COAST: float = 2.0
const DAMP_REACH: float = 3.0
const SOIL_REACH: float = 2.5
const SOIL_WOBBLE: float = 1.0
const SOIL_LIFE: float = 0.5
const SILT_LIFE: float = 0.62

# -------------------------------------------------------------------------------------------------

const APRON_FLAT: float = 6.0
const APRON_BLEND: float = 6.0
const POOL_LIP: float = 0.3
const POOL_WARP: float = 0.22
const POOL_BOWL: float = 0.6
const LOBES_LEAST: int = 2
const LOBES_MOST: int = 4
const POOL_ABOVE_SEA: float = 0.2
const POOL_MARGIN: float = 1.0
const BANK_GRADE: float = 0.3
const RIVER_RAMP: float = 18.0
const SETTLE_ROUNDS: int = 2
const POOL_KEEP: float = 16.0
const BANK_REACH: float = 48.0

# -------------------------------------------------------------------------------------------------

const CRAG_STEP: float = 40.0
const CRAG_STEEP: float = 0.6
const CRAG_CLEAR: float = 36.0
const COAST_ROCK_STEP: float = 22.0
const COAST_STEEP: float = 0.55
const SEA_CLIFF_STEP: float = 28.0

# Each field of big dunes, in the layout's frame (u, v): a middle and the radii of the ellipse it
# fills, most of them toward the right of the desert, away from the mountains.
const ERGS: Array[Rect2] = [
	Rect2(380.0, 340.0, 190.0, 100.0),
	Rect2(560.0, -80.0, 120.0, 240.0),
	Rect2(220.0, -440.0, 240.0, 90.0),
	Rect2(-100.0, 430.0, 170.0, 84.0),
	Rect2(-340.0, -300.0, 120.0, 110.0),
]

# Each flat of sand where lone crescent dunes wander, in the layout's frame.
const FLATS: Array[Rect2] = [
	Rect2(660.0, 320.0, 140.0, 120.0),
	Rect2(-220.0, -500.0, 150.0, 84.0),
	Rect2(720.0, -340.0, 110.0, 110.0),
]

# Each dry lake as a middle and the radii of its bed, in the layout's frame: salt flats now.
const PANS: Array[Rect2] = [
	Rect2(-160.0, 120.0, 60.0, 36.0),
	Rect2(300.0, 90.0, 52.0, 32.0),
	Rect2(80.0, -250.0, 40.0, 28.0),
	Rect2(-410.0, 20.0, 44.0, 28.0),
]

# Each pool in the desert as u, v, radius and depth; the lobes that shape it come from the seed.
# Two tarns are added in the mountains' basins (_place_pools()).
const POOLS: Array[Vector4] = [
	Vector4(-260.0, -160.0, 18.0, 1.6),
	Vector4(-120.0, 300.0, 10.0, 1.0),
	Vector4(-470.0, -80.0, 12.0, 1.2),
	Vector4(190.0, 220.0, 10.0, 1.2),
	Vector4(450.0, -280.0, 9.0, 0.8),
	Vector4(670.0, 120.0, 11.0, 1.0),
	Vector4(80.0, 510.0, 9.0, 0.9),
]

# Each cluster of desert rock as u, v, and the radius and height of its main formation; the
# smaller formations round it are scattered by the seed. Every formation is a mesh standing on a
# low mound of fallen rock.
const CLUSTERS: Array[Vector4] = [
	Vector4(-320.0, 140.0, 33.0, 27.0),
	Vector4(350.0, -40.0, 24.0, 20.0),
	Vector4(-80.0, -410.0, 30.0, 24.0),
	Vector4(490.0, 470.0, 21.0, 18.0),
	Vector4(-430.0, 370.0, 27.0, 22.0),
	Vector4(780.0, -140.0, 18.0, 15.0),
]

# The rivers as their springs and bends, in the layout's frame (the last point lies out at sea,
# past its mouth). How high each one's water stands is worked out from the land along it.
const RIVERS: Array = [
	[Vector3(-500.0, 100.0, 0.0), Vector3(-410.0, 20.0, 0.0), Vector3(-370.0, -120.0, 0.0),
			Vector3(-220.0, -250.0, 0.0), Vector3(-110.0, -390.0, 0.0),
			Vector3(-30.0, -530.0, 0.0), Vector3(20.0, -760.0, 0.0)],
	[Vector3(-1260.0, 190.0, 0.0), Vector3(-1320.0, 260.0, 0.0), Vector3(-1290.0, 360.0, 0.0),
			Vector3(-1360.0, 450.0, 0.0), Vector3(-1340.0, 560.0, 0.0),
			Vector3(-1370.0, 680.0, 0.0)],
	[Vector3(-1290.0, -110.0, 0.0), Vector3(-1400.0, -60.0, 0.0),
			Vector3(-1500.0, -120.0, 0.0), Vector3(-1610.0, -70.0, 0.0),
			Vector3(-1720.0, -110.0, 0.0), Vector3(-1890.0, -90.0, 0.0)],
]

# The rivers' widths: the desert's and the forest's two.
const RIVER_HALVES: Array[float] = [6.0, 5.0, 6.0]

# The trails through the mountains and on through the forest, in the layout's frame; each point
# is where the trail passes and, when z is over zero, the radius of a basin it opens into there.
const TRAILS: Array = [
	[Vector3(-580.0, 0.0, 0.0), Vector3(-660.0, 20.0, 0.0), Vector3(-730.0, -10.0, 32.0),
			Vector3(-800.0, 25.0, 0.0), Vector3(-870.0, 5.0, 0.0), Vector3(-930.0, -30.0, 34.0),
			Vector3(-1010.0, 0.0, 0.0), Vector3(-1090.0, 35.0, 30.0), Vector3(-1170.0, 10.0, 0.0),
			Vector3(-1240.0, -20.0, 0.0), Vector3(-1320.0, 10.0, 0.0), Vector3(-1410.0, 40.0, 0.0),
			Vector3(-1530.0, 20.0, 0.0), Vector3(-1660.0, 60.0, 0.0),
			Vector3(-1750.0, 110.0, 0.0)],
	[Vector3(-620.0, 150.0, 0.0), Vector3(-690.0, 175.0, 0.0), Vector3(-760.0, 160.0, 30.0),
			Vector3(-840.0, 190.0, 0.0), Vector3(-920.0, 210.0, 0.0),
			Vector3(-990.0, 185.0, 32.0), Vector3(-1070.0, 215.0, 0.0),
			Vector3(-1150.0, 250.0, 0.0), Vector3(-1220.0, 330.0, 0.0),
			Vector3(-1290.0, 420.0, 0.0), Vector3(-1390.0, 470.0, 0.0)],
	[Vector3(-620.0, -150.0, 0.0), Vector3(-680.0, -170.0, 0.0), Vector3(-750.0, -150.0, 0.0),
			Vector3(-820.0, -180.0, 32.0), Vector3(-900.0, -200.0, 0.0),
			Vector3(-980.0, -175.0, 0.0), Vector3(-1050.0, -205.0, 30.0),
			Vector3(-1130.0, -240.0, 0.0), Vector3(-1200.0, -320.0, 0.0),
			Vector3(-1280.0, -400.0, 0.0), Vector3(-1390.0, -450.0, 0.0),
			Vector3(-1490.0, -500.0, 0.0)],
	[Vector3(-930.0, -30.0, 0.0), Vector3(-940.0, -90.0, 0.0), Vector3(-900.0, -200.0, 0.0)],
	[Vector3(-1090.0, 35.0, 0.0), Vector3(-1060.0, 110.0, 0.0), Vector3(-1070.0, 215.0, 0.0)],
	[Vector3(-1410.0, 40.0, 0.0), Vector3(-1480.0, -120.0, 0.0), Vector3(-1530.0, -260.0, 0.0),
			Vector3(-1560.0, -380.0, 0.0)],
]

# The volcano's lava lakes as u, v and radius, in the layout's frame: the crater's, then two at its
# foot where its flows run out.
const LAVA_LAKES: Array[Vector3] = [
	Vector3(-880.0, 620.0, 48.0),
	Vector3(-1050.0, 510.0, 26.0),
	Vector3(-710.0, 750.0, 22.0),
]

# The volcano's lava flows as their vents and bends down its flanks, in the layout's frame, each
# running out in a lake at its foot or into the sea.
const LAVAS: Array = [
	[Vector3(-810.0, 675.0, 0.0), Vector3(-780.0, 705.0, 0.0), Vector3(-750.0, 725.0, 0.0),
			Vector3(-710.0, 750.0, 0.0)],
	[Vector3(-960.0, 575.0, 0.0), Vector3(-990.0, 555.0, 0.0), Vector3(-1020.0, 530.0, 0.0),
			Vector3(-1050.0, 510.0, 0.0)],
	[Vector3(-885.0, 710.0, 0.0), Vector3(-890.0, 780.0, 0.0), Vector3(-900.0, 860.0, 0.0),
			Vector3(-910.0, 1000.0, 0.0)],
]

# The outcrops' kinds, which the Outcrops node lists in the same order: the big faces and cliffs a
# formation or a crag is made of, then the coast's rocks.
enum Crop { MOUNTAIN, CLIFF_LONG, CLIFF_SHORT, FACE_TALL, FACE_WIDE, COAST_ROCKS, SEA_CLIFF }

# -------------------------------------------------------------------------------------------------

var _swell: FastNoiseLite = null
var _bend: FastNoiseLite = null
var _crest: FastNoiseLite = null
var _rock: FastNoiseLite = null
var _shore: FastNoiseLite = null
var _outline: FastNoiseLite = null
var _meander: FastNoiseLite = null
var _massif: FastNoiseLite = null
var _hills: FastNoiseLite = null
var _warp: FastNoiseLite = null
var _coves: FastNoiseLite = null
var _lush: FastNoiseLite = null

var _field_columns: int = 0
var _field_rows: int = 0
var _trail_gap: PackedFloat32Array = PackedFloat32Array()
var _path_gap: PackedFloat32Array = PackedFloat32Array()
var _trail_bed: PackedFloat32Array = PackedFloat32Array()
var _bed_weight: PackedFloat32Array = PackedFloat32Array()
var _river_gap: PackedFloat32Array = PackedFloat32Array()
var _river_along: PackedFloat32Array = PackedFloat32Array()
var _river_id: PackedFloat32Array = PackedFloat32Array()
var _courses: Array[PackedVector3Array] = []
var _mouths: PackedFloat32Array = PackedFloat32Array()
var _course_marks: Array[PackedFloat32Array] = []
var _mouth_spots: PackedVector2Array = PackedVector2Array()
var _basins: PackedVector3Array = PackedVector3Array()
var _lava_gap: PackedFloat32Array = PackedFloat32Array()
var _lava_along: PackedFloat32Array = PackedFloat32Array()
var _lava_id: PackedFloat32Array = PackedFloat32Array()
var _lava_courses: Array[PackedVector3Array] = []
var _lava_marks: Array[PackedFloat32Array] = []
var _lava_mouths: PackedVector2Array = PackedVector2Array()
var _lake_levels: PackedFloat32Array = PackedFloat32Array()
var _lava_map: PackedByteArray = PackedByteArray()

var _forms: Array[Vector4] = []
var _form_shapes: Array[Vector4] = []
var _form_kinds: PackedInt32Array = PackedInt32Array()
var _form_grid: Dictionary[Vector2i, PackedInt32Array] = {}
var _pools: Array[Vector4] = []
var _pool_levels: PackedFloat32Array = PackedFloat32Array()
var _pool_reach: PackedFloat32Array = PackedFloat32Array()
var _pool_bounds: PackedVector2Array = PackedVector2Array()
var _lobes: Array[Transform2D] = []
var _lobe_sizes: PackedFloat32Array = PackedFloat32Array()
var _lobe_start: PackedInt32Array = PackedInt32Array()

var _heights: PackedFloat32Array = PackedFloat32Array()
var _ground: PackedByteArray = PackedByteArray()
var _rock_hints: PackedByteArray = PackedByteArray()
var _beds: PackedByteArray = PackedByteArray()
var _first_row: int = 0
var _row_count: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# As a copy handed a band of rows to finish, works that band's rock out from the whole map's
# capped heights and quits. Otherwise lays out the rivers, trails, pools and formations; then, as
# a copy handed a band of rows to build, builds that band's heights and ground map and quits; or,
# as the first, lays out the lava, hands every band to a copy of itself, puts their parts
# together, caps the slopes, settles the water, lays the lava in, hands the bands out again to
# work the rock out, stands the crags and the coast's rocks, writes everything, and quits.
func _init() -> void:
	var started: int = Time.get_ticks_msec()
	_make_noises()
	var finishing: Vector2i = _band_asked(FINISH_FLAG)
	if finishing.y > 0:
		_finish_band(finishing)
		quit()
		return
	_trace_rivers()
	_splat_rivers()
	_splat_trails()
	_place_pools()
	_scatter_formations()
	var band: Vector2i = _band_asked(BUILD_FLAG)
	if band.y > 0:
		_build_band(band)
		quit()
		return
	_splat_lava()
	print("rivers, trails and lava laid in %.1f s" % _since(started))
	_run_bands(BUILD_FLAG)
	_gather_built()
	print("heights built in %.1f s" % _since(started))
	_cap_slopes(true)
	_settle_water()
	_lay_lava()
	print("slopes capped, water settled and lava laid in %.1f s" % _since(started))
	_store_whole()
	_run_bands(FINISH_FLAG)
	_gather_finished()
	print("rock worked out in %.1f s" % _since(started))
	var crops: Array = _stand_crags()
	_write(crops)
	_write_lava()
	_write_sheet()
	_print_layout()
	_bake_moon_shade()
	print("done in %.1f s" % _since(started))
	quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Seconds since a tick count.
func _since(started: int) -> float:
	return float(Time.get_ticks_msec() - started) / 1000.0

# Makes every noise the world is shaped from, each seeded apart.
func _make_noises() -> void:
	_swell = _noise(SEED, 1.0 / 90.0, FastNoiseLite.FRACTAL_FBM)
	_bend = _noise(SEED + 1, 1.0 / 70.0, FastNoiseLite.FRACTAL_FBM)
	_crest = _noise(SEED + 2, 1.0 / 40.0, FastNoiseLite.FRACTAL_FBM)
	_rock = _noise(SEED + 3, 1.0 / 6.0, FastNoiseLite.FRACTAL_FBM)
	_shore = _noise(SEED + 4, 1.0 / 60.0, FastNoiseLite.FRACTAL_FBM)
	_outline = _noise(SEED + 5, 1.0 / 16.0, FastNoiseLite.FRACTAL_FBM)
	_meander = _noise(SEED + 7, 1.0 / 50.0, FastNoiseLite.FRACTAL_FBM)
	_massif = _noise(SEED + 8, 1.0 / 240.0, FastNoiseLite.FRACTAL_RIDGED)
	_massif.fractal_octaves = 3
	_massif.fractal_gain = 0.4
	_massif.domain_warp_enabled = true
	_massif.domain_warp_amplitude = 60.0
	_massif.domain_warp_frequency = 1.0 / 320.0
	_hills = _noise(SEED + 9, 1.0 / 230.0, FastNoiseLite.FRACTAL_FBM)
	_hills.fractal_octaves = 4
	_warp = _noise(SEED + 10, 1.0 / 250.0, FastNoiseLite.FRACTAL_FBM)
	_coves = _noise(SEED + 11, 1.0 / 140.0, FastNoiseLite.FRACTAL_FBM)
	_lush = _noise(SEED + 12, 1.0 / 30.0, FastNoiseLite.FRACTAL_FBM)
	pass

# A seeded simplex noise at a frequency, for one feature of the world.
func _noise(seed_value: int, frequency: float, fractal: FastNoiseLite.FractalType) \
		-> FastNoiseLite:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = seed_value
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_type = fractal
	noise.fractal_octaves = 3
	return noise

# A spot on the map (x and z) in the layout's frame (u east, v north).
func _screen(spot: Vector2) -> Vector2:
	return Vector2(spot.x, -spot.y)

# A spot in the layout's frame back on the map.
func _world(screen: Vector2) -> Vector2:
	return Vector2(screen.x, -screen.y)

# -------------------------------------------------------------------------------------------------

# How far inside an ellipse a spot lies along the ray from its middle, in metres, below zero
# outside it.
func _ellipse_inland(at: Vector2, middle: Vector2, radii: Vector2) -> float:
	var off: Vector2 = at - middle
	var reach: float = (off / radii).length()
	if reach < 0.001:
		return radii.x + radii.y
	return off.length() * (1.0 / reach - 1.0)

# How far inside a rounded box (a superellipse of a power) a spot lies along the ray from its
# middle, in metres, below zero outside it.
func _blob_inland(at: Vector2, middle: Vector2, radii: Vector2, power: float) -> float:
	var off: Vector2 = at - middle
	var scaled: Vector2 = (off / radii).abs()
	var reach: float = pow(pow(scaled.x, power) + pow(scaled.y, power), 1.0 / power)
	if reach < 0.001:
		return radii.x + radii.y
	return off.length() * (1.0 / reach - 1.0)

# The larger of two values, eased into each other where they come within `blend` of each other.
func _smooth_max(first: float, second: float, blend: float) -> float:
	var near: float = maxf(blend - absf(first - second), 0.0) / blend
	return maxf(first, second) + near * near * blend * 0.25

# How far inside the continent's coast a spot lies, in metres, below zero out at sea: the union of
# the desert, the mountains, the forest and the volcano, the coast wandering and cut into bays, and
# into deeper coves along the forest.
func _inland(at: Vector2) -> float:
	var desert: float = _ellipse_inland(at, DESERT_MIDDLE, DESERT_RADII)
	var ridge: float = _blob_inland(at, RANGE_MIDDLE, RANGE_RADII, RANGE_POWER)
	var woods: float = _ellipse_inland(at, WOODS_MIDDLE, WOODS_RADII)
	var volcano: float = _ellipse_inland(at, VOLCANO_MIDDLE, VOLCANO_RADII)
	var land: float = _smooth_max(_smooth_max(_smooth_max(desert, ridge, UNION), woods, UNION),
			volcano, UNION)
	land += COAST_WANDER * _shore.get_noise_2dv(at * 0.6) \
			+ BAYS * _shore.get_noise_2dv(at * 0.2 + Vector2(300.0, 0.0)) \
			+ COAST_SWING * _warp.get_noise_2dv(at * 0.5 + Vector2(-90.0, 410.0))
	var wooded: float = smoothstep(-60.0, 60.0, woods - maxf(desert, ridge))
	return land + COVES * minf(_coves.get_noise_2dv(at) * 1.6, 0.4) * wooded

# How much of the desert, the mountains and the forest a spot belongs to (x, y, z, summing to
# one): the mountains' core box, the forest's ellipse wrapping round its far end, and the desert
# everywhere else, their edges warped by a slow noise; the volcano counts among the mountains.
func _regions(at: Vector2) -> Vector3:
	var warped: Vector2 = at + Vector2(_warp.get_noise_2dv(at),
			_warp.get_noise_2dv(at + Vector2(517.0, 91.0))) * REGION_WARP
	var ridge: float = smoothstep(-REGION_BLEND, REGION_BLEND,
			_blob_inland(warped, RANGE_MIDDLE, RANGE_CORE, RANGE_POWER))
	var woods: float = smoothstep(-REGION_BLEND, REGION_BLEND,
			_ellipse_inland(warped, WOODS_MIDDLE, WOODS_RADII * 0.98)) * (1.0 - ridge)
	var volcanic: float = _volcanic(at)
	return Vector3(maxf(1.0 - ridge - woods, 0.0), ridge, woods) * (1.0 - volcanic) \
			+ Vector3(0.0, volcanic, 0.0)

# How much of the volcano a spot belongs to, 0 to 1: its ellipse, its edge blended and warped.
# The volcano counts among the mountains in the ground map's region (0.5); the lava map says it is
# volcanic.
func _volcanic(at: Vector2) -> float:
	var warped: Vector2 = at + Vector2(_warp.get_noise_2dv(at + Vector2(91.0, 7.0)),
			_warp.get_noise_2dv(at + Vector2(3.0, 211.0))) * REGION_WARP
	return smoothstep(-VOLCANO_BLEND, VOLCANO_BLEND,
			_ellipse_inland(warped, VOLCANO_MIDDLE, VOLCANO_RADII))

# How far a spot lies inside the mountains' core, in metres.
func _range_depth(at: Vector2) -> float:
	return _blob_inland(at, RANGE_MIDDLE, RANGE_CORE, RANGE_POWER)

# How much of the coast by a spot stands on rocky sides rather than coming down to the sea as a
# beach, 0 to 1: the desert's sands run down to the sea all along it, and everywhere else the
# land stands over the sea on rock, but in the coves the coast cuts in (where the cove noise
# that shapes it is low, though never on the volcano, whose coast is rock all round) and wherever
# a river comes down to the sea.
func _cliffy(at: Vector2, share: Vector3) -> float:
	var cove: float = (1.0 - smoothstep(-0.3, -0.12, _coves.get_noise_2dv(at))) \
			* (1.0 - _volcanic(at))
	var cliff: float = (1.0 - share.x) * (1.0 - cove)
	for mouth: Vector2 in _mouth_spots:
		cliff *= smoothstep(60.0, 130.0, at.distance_to(mouth))
	return clampf(cliff, 0.0, 1.0)

# -------------------------------------------------------------------------------------------------

# Traces every river's course from its points, bending gently between them and meandering, finds
# where each reaches the sea, and works out how high its water stands all the way down.
func _trace_rivers() -> void:
	for index: int in range(RIVERS.size()):
		var points: Array = RIVERS[index]
		var course: PackedVector3Array = _spline(points, TRAIL_STEP, 6.0, index * 31)
		var mouth: float = 0.0
		var travelled: float = 0.0
		for step: int in range(course.size()):
			if step > 0:
				travelled += Vector2(course[step].x, course[step].y).distance_to(
						Vector2(course[step - 1].x, course[step - 1].y))
			if _inland(Vector2(course[step].x, course[step].y)) < 0.0 and mouth == 0.0:
				mouth = travelled
				_mouth_spots.append(Vector2(course[step].x, course[step].y))
		_courses.append(course)
		_mouths.append(mouth if mouth > 0.0 else travelled)
		var marks: PackedFloat32Array = PackedFloat32Array([0.0])
		for step: int in range(1, course.size()):
			marks.append(marks[step - 1] + Vector2(course[step].x, course[step].y).distance_to(
					Vector2(course[step - 1].x, course[step - 1].y)))
		_course_marks.append(marks)
	for index: int in range(_courses.size()):
		_courses[index] = _level_course(_courses[index])
	pass

# Sets the height of a river's water at every point of its course (its z) from the land along it,
# as the coast leaves it: a little under the ground there (less in the flat desert), never rising
# on the way down, and eased along its length, so a river runs in the land's low ground rather
# than on a bank of its own, and comes down to the sea's level where a beach does.
func _level_course(course: PackedVector3Array) -> PackedVector3Array:
	var levels: PackedFloat32Array = PackedFloat32Array()
	var last: float = INF
	for point: Vector3 in course:
		var at: Vector2 = Vector2(point.x, point.y)
		var spot: Vector2 = _world(at)
		var share: Vector3 = _regions(at)
		var land: float = _coast(at, _inland(at), _land(spot, at, share), share).x
		var sink: float = lerpf(RIVER_SINK, DESERT_SINK, share.x)
		last = maxf(minf(last, land - sink), SEA_LEVEL)
		levels.append(last)
	for pass_index: int in range(2):
		var eased: PackedFloat32Array = levels.duplicate()
		for index: int in range(levels.size()):
			var total: float = 0.0
			var weight: float = 0.0
			for off: int in range(-RIVER_SMOOTH, RIVER_SMOOTH + 1):
				total += levels[clampi(index + off, 0, levels.size() - 1)]
				weight += 1.0
			eased[index] = minf(total / weight, levels[index] + 0.3)
		for index: int in range(1, eased.size()):
			eased[index] = minf(eased[index], eased[index - 1])
		levels = eased
	var levelled: PackedVector3Array = PackedVector3Array()
	for index: int in range(course.size()):
		levelled.append(Vector3(course[index].x, course[index].y, levels[index]))
	return levelled

# A smooth line through points (x and y in the layout's frame, z carried along), a point every
# `step` metres, wandering aside by up to `sway` metres of slow noise.
func _spline(points: Array, step: float, sway: float, shift: int) -> PackedVector3Array:
	var line: PackedVector3Array = PackedVector3Array()
	for index: int in range(points.size() - 1):
		var before: Vector3 = points[maxi(index - 1, 0)]
		var from: Vector3 = points[index]
		var to: Vector3 = points[index + 1]
		var after: Vector3 = points[mini(index + 2, points.size() - 1)]
		var length: float = Vector2(to.x, to.y).distance_to(Vector2(from.x, from.y))
		var count: int = maxi(ceili(length / step), 1)
		for part: int in range(count):
			var share: float = float(part) / float(count)
			var at: Vector3 = _catmull(before, from, to, after, share)
			at.z = lerpf(from.z, to.z, share)
			line.append(at)
	line.append(points[points.size() - 1])
	if sway > 0.0:
		var straight: PackedVector3Array = line.duplicate()
		for index: int in range(1, line.size() - 1):
			var ahead: Vector2 = Vector2(straight[index + 1].x - straight[index - 1].x,
					straight[index + 1].y - straight[index - 1].y).normalized()
			var aside: Vector2 = Vector2(-ahead.y, ahead.x) \
					* _meander.get_noise_1d(float(index) * step + float(shift) * 97.0) * sway
			line[index] = Vector3(line[index].x + aside.x, line[index].y + aside.y,
					line[index].z)
	return line

# One point of a Catmull-Rom curve between `from` and `to`.
func _catmull(before: Vector3, from: Vector3, to: Vector3, after: Vector3, share: float) \
		-> Vector3:
	var square: float = share * share
	var cube: float = square * share
	return 0.5 * ((2.0 * from) + (-before + to) * share
			+ (2.0 * before - 5.0 * from + 4.0 * to - after) * square
			+ (-before + 3.0 * from - 3.0 * to + after) * cube)

# The map's size in metres, east to west and north to south.
func _span() -> Vector2:
	return Vector2(float(COLUMNS - 1), float(ROWS - 1)) * PIXEL

# The map's corner, x and z, where the fields' grid and the heightmap both start.
func _corner() -> Vector2:
	return MIDDLE - _span() * 0.5

# The last cell of the fields' grid, which holds cells a metre apart over the whole map.
func _field_last() -> Vector2i:
	return Vector2i(_field_columns - 1, _field_rows - 1)

# Lays every river into the fields a metre apart: how far each cell lies from the nearest river's
# middle, how far along it, and which river.
func _splat_rivers() -> void:
	_field_columns = floori(_span().x / FIELD_CELL) + 1
	_field_rows = floori(_span().y / FIELD_CELL) + 1
	var count: int = _field_columns * _field_rows
	_river_gap.resize(count)
	_river_gap.fill(RIVER_REACH + 1.0)
	_river_along.resize(count)
	_river_id.resize(count)
	for index: int in range(_courses.size()):
		var course: PackedVector3Array = _courses[index]
		var last: float = _mouths[index] + RIVER_PAST_COAST
		var travelled: float = 0.0
		for step: int in range(course.size() - 1):
			var from: Vector2 = _world(Vector2(course[step].x, course[step].y))
			var to: Vector2 = _world(Vector2(course[step + 1].x, course[step + 1].y))
			var length: float = from.distance_to(to)
			if travelled > last:
				break
			_splat_segment(from, to, travelled, travelled + length, float(index), RIVER_REACH,
					_river_gap, _river_along, _river_id, false)
			travelled += length
	pass

# Lays every trail and its basins into the fields a metre apart: how far each cell lies from the
# nearest trail's middle (or, in a basin, as far as that would put it outside the basin's floor),
# how high the bed lies there, and apart from the basins, how far from the path itself. A trail
# meeting another takes that one's bed at the joint, and where two beds lie near each other they
# are blended by nearness (`BED_SOFT`) rather than cut over at the halfway line, which left a
# sheer step across the valley floor wherever two beds differed.
func _splat_trails() -> void:
	var count: int = _field_columns * _field_rows
	_trail_gap.resize(count)
	_trail_gap.fill(TRAIL_REACH + VALLEY_HALF + 1.0)
	_trail_bed.resize(count)
	_trail_bed.fill(0.0)
	_bed_weight.resize(count)
	_bed_weight.fill(0.0)
	var unused: PackedFloat32Array = PackedFloat32Array()
	unused.resize(count)
	var lines: Array[PackedVector3Array] = []
	var profiles: Array[PackedFloat32Array] = []
	for index: int in range(TRAILS.size()):
		var line: PackedVector3Array = _spline(TRAILS[index], TRAIL_STEP, 4.0, 101 + index * 13)
		profiles.append(_joined_beds(_trail_beds(line), line, lines, profiles))
		lines.append(line)
	for index: int in range(lines.size()):
		var line: PackedVector3Array = lines[index]
		var beds: PackedFloat32Array = profiles[index]
		for step: int in range(line.size() - 1):
			var from: Vector2 = _world(Vector2(line[step].x, line[step].y))
			var to: Vector2 = _world(Vector2(line[step + 1].x, line[step + 1].y))
			_splat_segment(from, to, beds[step], beds[step + 1], -1.0,
					TRAIL_REACH + VALLEY_HALF, _trail_gap, _trail_bed, unused, true)
	_path_gap = _trail_gap.duplicate()
	for index: int in range(TRAILS.size()):
		for point: Vector3 in TRAILS[index]:
			if point.z > 0.0:
				var middle: Vector2 = Vector2(point.x, point.y)
				_basins.append(Vector3(middle.x, middle.y, point.z))
				_splat_basin(_world(middle), point.z, _bed_base(_world(middle)))
	for index: int in range(count):
		if _bed_weight[index] > 0.0:
			_trail_bed[index] /= _bed_weight[index]
	pass

# A trail's bed shifted so that each end meeting a trail laid before it (within `JOIN_REACH`)
# starts at that trail's bed there, the shift eased along the whole trail and the grade held.
func _joined_beds(beds: PackedFloat32Array, line: PackedVector3Array,
		before: Array[PackedVector3Array], their_beds: Array[PackedFloat32Array]) \
		-> PackedFloat32Array:
	var shifts: Vector2 = Vector2.ZERO
	for end: int in range(2):
		var at: Vector3 = line[0] if end == 0 else line[line.size() - 1]
		var nearest: float = JOIN_REACH
		for other: int in range(before.size()):
			for point: int in range(before[other].size()):
				var gap: float = Vector2(at.x, at.y).distance_to(Vector2(before[other][point].x,
						before[other][point].y))
				if gap < nearest:
					nearest = gap
					shifts[end] = their_beds[other][point] - (beds[0] if end == 0
							else beds[beds.size() - 1])
	var joined: PackedFloat32Array = beds.duplicate()
	for index: int in range(joined.size()):
		joined[index] += lerpf(shifts.x, shifts.y, float(index) / float(maxi(joined.size() - 1, 1)))
	return joined

# The height the bed of a trail keeps at each of its points: the land as it would lie with no
# mountains on it, averaged along the trail but never above the land there, then lowered wherever
# it would climb or fall steeper than `TRAIL_GRADE`, so a trail runs in a cutting through a rise
# and never along an embankment over a dip, which the slope cap would leave a narrow ridge.
func _trail_beds(line: PackedVector3Array) -> PackedFloat32Array:
	var raw: PackedFloat32Array = PackedFloat32Array()
	for point: Vector3 in line:
		raw.append(_bed_base(_world(Vector2(point.x, point.y))))
	var beds: PackedFloat32Array = PackedFloat32Array()
	var reach: int = 12
	for index: int in range(raw.size()):
		var total: float = 0.0
		var weight: float = 0.0
		for off: int in range(-reach, reach + 1):
			var at: int = clampi(index + off, 0, raw.size() - 1)
			total += raw[at]
			weight += 1.0
		beds.append(minf(total / weight, raw[index]))
	for index: int in range(1, beds.size()):
		beds[index] = minf(beds[index], beds[index - 1] + TRAIL_GRADE * TRAIL_STEP)
	for index: int in range(beds.size() - 2, -1, -1):
		beds[index] = minf(beds[index], beds[index + 1] + TRAIL_GRADE * TRAIL_STEP)
	return beds

# The land at a spot as it would lie with no dunes, mountains or rivers on it: the foothills and
# the forest's hills, brought down to the sea where a cove's beach does, a level for a trail's bed
# to follow.
func _bed_base(spot: Vector2) -> float:
	var at: Vector2 = _screen(spot)
	var share: Vector3 = _regions(at)
	var base: float = share.y * _foothills(at) + share.z * _woods_land(at) + share.x * 0.4
	return maxf(_coast(at, _inland(at), base, share).x, SEA_LEVEL + LOW_RISE)

# Writes one segment into a pair of fields a metre apart, in every cell within `reach` of it that
# lies nearer it than to anything written before: how far away (less the half width of a trail's
# bed when `trail`), and the value carried along it at the nearest point.
func _splat_segment(from: Vector2, to: Vector2, value_from: float, value_to: float, tag: float,
		reach: float, gaps: PackedFloat32Array, values: PackedFloat32Array,
		tags: PackedFloat32Array, trail: bool) -> void:
	var corner: Vector2 = _corner()
	var low: Vector2i = Vector2i(((from.min(to) - Vector2.ONE * reach - corner) / FIELD_CELL)
			.floor()).clamp(Vector2i.ZERO, _field_last())
	var high: Vector2i = Vector2i(((from.max(to) + Vector2.ONE * reach - corner) / FIELD_CELL)
			.ceil()).clamp(Vector2i.ZERO, _field_last())
	var along: Vector2 = to - from
	var length_squared: float = maxf(along.length_squared(), 0.0001)
	for row: int in range(low.y, high.y + 1):
		for column: int in range(low.x, high.x + 1):
			var spot: Vector2 = corner + Vector2(float(column), float(row)) * FIELD_CELL
			var share: float = clampf((spot - from).dot(along) / length_squared, 0.0, 1.0)
			var gap: float = spot.distance_to(from + along * share)
			var index: int = row * _field_columns + column
			if trail:
				var weight: float = exp(-gap / BED_SOFT)
				_bed_weight[index] += weight
				values[index] += lerpf(value_from, value_to, share) * weight
				gaps[index] = minf(gaps[index], gap)
			elif gap < gaps[index]:
				gaps[index] = gap
				values[index] = lerpf(value_from, value_to, share)
				if tag >= 0.0:
					tags[index] = tag
	pass

# Writes one basin into the trail fields: a round floor at the level of the trail's bed there,
# its gap kept as a trail's would be, from a middle a valley's half wide inside its rim, weighing
# `BASIN_HOLD` times a trail's inside its floor so the trails crossing it never tilt it.
func _splat_basin(middle: Vector2, radius: float, bed: float) -> void:
	var corner: Vector2 = _corner()
	var reach: float = radius + TRAIL_REACH
	var low: Vector2i = Vector2i(((middle - Vector2.ONE * reach - corner) / FIELD_CELL).floor()) \
			.clamp(Vector2i.ZERO, _field_last())
	var high: Vector2i = Vector2i(((middle + Vector2.ONE * reach - corner) / FIELD_CELL).ceil()) \
			.clamp(Vector2i.ZERO, _field_last())
	var index_bed: int = _field_index(middle)
	var level: float = _trail_bed[index_bed] / _bed_weight[index_bed] \
			if _bed_weight[index_bed] > 0.0 else bed
	for row: int in range(low.y, high.y + 1):
		for column: int in range(low.x, high.x + 1):
			var spot: Vector2 = corner + Vector2(float(column), float(row)) * FIELD_CELL
			var gap: float = maxf(spot.distance_to(middle) - radius + VALLEY_HALF, 0.0)
			var index: int = row * _field_columns + column
			var floor_share: float = 1.0 - smoothstep(0.0, VALLEY_HALF, spot.distance_to(middle)
					- radius + VALLEY_HALF)
			var weight: float = exp(-gap / BED_SOFT) * lerpf(1.0, BASIN_HOLD, floor_share)
			_bed_weight[index] += weight
			_trail_bed[index] += level * weight
			_trail_gap[index] = minf(_trail_gap[index], gap)
	pass

# The cell of the fields a spot on the map lies in.
func _field_index(spot: Vector2) -> int:
	var cell: Vector2i = Vector2i(((spot - _corner()) / FIELD_CELL).round()) \
			.clamp(Vector2i.ZERO, _field_last())
	return cell.y * _field_columns + cell.x

# A field a metre apart read between its cells at a spot on the map.
func _read_field(field: PackedFloat32Array, spot: Vector2) -> float:
	var place: Vector2 = ((spot - _corner()) / FIELD_CELL).clamp(Vector2.ZERO,
			Vector2(_field_last()) - Vector2.ONE * 0.001)
	var left: int = int(place.x)
	var top: int = int(place.y)
	var part: Vector2 = place - Vector2(float(left), float(top))
	var first: int = top * _field_columns + left
	var upper: float = lerpf(field[first], field[first + 1], part.x)
	var lower: float = lerpf(field[first + _field_columns], field[first + _field_columns + 1],
			part.x)
	return lerpf(upper, lower, part.y)

# -------------------------------------------------------------------------------------------------

# Traces every lava flow's course from its points, bending gently between them, ends it where it
# reaches the sea, and lays it into the fields a metre apart as the rivers are: how far each cell
# lies from the nearest flow's middle, how far along it, and which flow.
func _splat_lava() -> void:
	var count: int = _field_columns * _field_rows
	_lava_gap.resize(count)
	_lava_gap.fill(LAVA_REACH + 1.0)
	_lava_along.resize(count)
	_lava_id.resize(count)
	for index: int in range(LAVAS.size()):
		var course: PackedVector3Array = _spline(LAVAS[index], TRAIL_STEP, 3.0, 211 + index * 17)
		var marks: PackedFloat32Array = PackedFloat32Array([0.0])
		var end: int = course.size() - 1
		for step: int in range(1, course.size()):
			var at: Vector2 = Vector2(course[step].x, course[step].y)
			marks.append(marks[step - 1] + at.distance_to(Vector2(course[step - 1].x,
					course[step - 1].y)))
			if end == course.size() - 1 and _inland(at) < 0.0:
				end = step
				_lava_mouths.append(_world(at))
		course = course.slice(0, end + 1)
		marks = marks.slice(0, end + 1)
		_lava_courses.append(course)
		_lava_marks.append(marks)
		for step: int in range(course.size() - 1):
			_splat_segment(_world(Vector2(course[step].x, course[step].y)),
					_world(Vector2(course[step + 1].x, course[step + 1].y)), marks[step],
					marks[step + 1], float(index), LAVA_REACH, _lava_gap, _lava_along, _lava_id,
					false)
	pass

# The square of the map the lava map covers, round the volcano, x and z.
func _lava_area() -> Rect2:
	var side: float = float(LAVA_MAP_SIDE)
	return Rect2(LAVA_MAP_MIDDLE - Vector2.ONE * side * 0.5, Vector2.ONE * side)

# How far out from a lava lake's shore a spot on the map lies, in metres, below zero inside it: a
# round lake, its shore wandering in lobes.
func _lake_outside(spot: Vector2, index: int) -> float:
	var lake: Vector3 = LAVA_LAKES[index]
	var middle: Vector2 = _world(Vector2(lake.x, lake.y))
	var gap: float = spot.distance_to(middle)
	if gap > lake.z * (1.0 + LAKE_LOBES) + LAVA_REACH:
		return gap - lake.z
	var way: Vector2 = (spot - middle) / maxf(gap, 0.001)
	return gap - lake.z * (1.0 + _outline.get_noise_2dv(way * 12.0
			+ Vector2(float(index) * 300.0, 0.0)) * LAKE_LOBES)

# The level a lava lake's surface stands at: `LAVA_LAKE_SINK` under the lowest ground just past
# its shore all round, and never under the sea.
func _lake_level(index: int) -> float:
	var lake: Vector3 = LAVA_LAKES[index]
	var middle: Vector2 = _world(Vector2(lake.x, lake.y))
	var lowest: float = INF
	for step: int in range(RIM_SAMPLES):
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / float(RIM_SAMPLES))
		var shore: float = lake.z * 0.5
		while _lake_outside(middle + way * shore, index) < 0.0:
			shore += 0.5
		for past: float in [1.0, 3.0, 6.0]:
			lowest = minf(lowest, _height_at(middle + way * (shore + past)))
	return maxf(lowest - LAVA_LAKE_SINK, SEA_LEVEL + POOL_ABOVE_SEA)

# Sets the height of a lava flow's surface at every point of its course (its z) from the capped
# land along it: `LAVA_SINK` under the ground there, eased along its length, never rising on the
# way down, and no lower than a lake it runs into or the sea.
func _level_lava(index: int) -> void:
	var course: PackedVector3Array = _lava_courses[index]
	var raw: PackedFloat32Array = PackedFloat32Array()
	for point: Vector3 in course:
		raw.append(_height_at(_world(Vector2(point.x, point.y))) - LAVA_SINK)
	var last: float = INF
	for step: int in range(course.size()):
		var total: float = 0.0
		var weight: float = 0.0
		for off: int in range(-LAVA_SMOOTH, LAVA_SMOOTH + 1):
			total += raw[clampi(step + off, 0, raw.size() - 1)]
			weight += 1.0
		last = minf(last, minf(total / weight, raw[step]))
		var spot: Vector2 = _world(Vector2(course[step].x, course[step].y))
		var least: float = SEA_LEVEL + POOL_ABOVE_SEA
		for lake: int in range(LAVA_LAKES.size()):
			if _lake_outside(spot, lake) < 0.0:
				least = maxf(least, _lake_levels[lake])
		course[step].z = maxf(last, least)
	_lava_courses[index] = course
	pass

# A lava flow's surface at a distance along its course.
func _lava_surface(index: int, travelled: float) -> float:
	var course: PackedVector3Array = _lava_courses[index]
	var marks: PackedFloat32Array = _lava_marks[index]
	var step: int = clampi(marks.bsearch(travelled) - 1, 0, marks.size() - 2)
	var length: float = maxf(marks[step + 1] - marks[step], 0.001)
	return lerpf(course[step].z, course[step + 1].z, clampf((travelled - marks[step]) / length,
			0.0, 1.0))

# How wide a lava flow runs either side of its middle at a distance along its course: narrow
# where it wells up, then its full half width.
func _lava_half(travelled: float) -> float:
	return lerpf(1.5, LAVA_HALF, smoothstep(0.0, LAVA_SPRING, travelled))

# The lava within `reach` of a spot on the map, each body of it as how far out from its edge the
# spot lies (below zero inside it), the level of its surface there, and how hot it runs (cooling
# down a flow's course): the nearest flow, and every lake.
func _lava_near(spot: Vector2, reach: float) -> Array[Vector3]:
	var near: Array[Vector3] = []
	if _lava_gap[_field_index(spot)] < reach + LAVA_HALF + 2.0:
		var gap: float = _read_field(_lava_gap, spot)
		var index: int = roundi(_lava_id[_field_index(spot)])
		var travelled: float = _read_field(_lava_along, spot)
		var outside: float = gap - _lava_half(travelled)
		if outside < reach:
			near.append(Vector3(outside, _lava_surface(index, travelled), lerpf(1.0,
					LAVA_COOLEST, clampf(travelled / LAVA_COOLING, 0.0, 1.0))))
	for lake: int in range(LAVA_LAKES.size()):
		var outside: float = _lake_outside(spot, lake)
		if outside < reach:
			near.append(Vector3(outside, _lake_levels[lake], LAVA_LAKE_HEAT))
	return near

# The ground at a spot `outside` metres out from the edge of lava whose surface stands at
# `surface` (below zero inside it): the surface itself inside, a bank rising from it to a levee
# `LAVA_SINK` over it across `LAVA_EDGE`, and the levee falling back to the ground there
# (`height`) across `LAVA_LEVEE`.
func _lava_ground(height: float, surface: float, outside: float) -> float:
	if outside <= 0.0:
		return surface
	var levee: float = maxf(height, surface + LAVA_SINK)
	if outside < LAVA_EDGE:
		return lerpf(surface, levee, outside / LAVA_EDGE)
	return lerpf(levee, height, smoothstep(LAVA_EDGE, LAVA_EDGE + LAVA_LEVEE, outside))

# Lays the volcano's lava into the capped land: every lake's surface a little under the lowest of
# its rim, every flow's surface following the land down its course a little under it; the ground
# under them is flattened to their surface and their banks raised into levees over it
# (`_lava_ground()`), the lowest of them where two meet, and the slopes are capped once more.
func _lay_lava() -> void:
	for lake: int in range(LAVA_LAKES.size()):
		_lake_levels.append(_lake_level(lake))
	for index: int in range(_lava_courses.size()):
		_level_lava(index)
	var corner: Vector2 = _corner()
	var area: Rect2 = _lava_area()
	var reach: float = LAVA_EDGE + LAVA_LEVEE
	var first: Vector2i = Vector2i(((area.position - corner) / PIXEL).floor()).clamp(
			Vector2i.ZERO, Vector2i(COLUMNS - 1, ROWS - 1))
	var last: Vector2i = Vector2i(((area.end - corner) / PIXEL).ceil()).clamp(Vector2i.ZERO,
			Vector2i(COLUMNS - 1, ROWS - 1))
	for row: int in range(first.y, last.y + 1):
		for column: int in range(first.x, last.x + 1):
			var spot: Vector2 = corner + Vector2(float(column), float(row)) * PIXEL
			var near: Array[Vector3] = _lava_near(spot, reach)
			if near.is_empty():
				continue
			var index: int = row * COLUMNS + column
			var laid: float = INF
			for body: Vector3 in near:
				laid = minf(laid, _lava_ground(_heights[index], body.y, body.x))
			_heights[index] = laid
	_cap_slopes(false)
	pass

# -------------------------------------------------------------------------------------------------

# Places every pool, shapes it from a few lobes turned and stretched by the seed, and works out
# the level of its water and the patch its water may fill.
func _place_pools() -> void:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = SEED + 20
	var sites: Array[Vector4] = POOLS.duplicate()
	for basin: Vector3 in _basins:
		if sites.size() >= POOLS.size() + 2:
			break
		if basin.x < -830.0 and basin.x > -1030.0:
			var off: Vector2 = Vector2(basin.z * 0.55, 0.0)
			sites.append(Vector4(basin.x + off.x, basin.y + off.y, basin.z * 0.28, 1.2))
	for site: Vector4 in sites:
		var middle: Vector2 = _world(Vector2(site.x, site.y))
		var pool: Vector4 = Vector4(middle.x, middle.y, site.z, site.w)
		_pools.append(pool)
		_lobe_start.append(_lobes.size())
		var reach: float = 0.0
		for index: int in range(rolls.randi_range(LOBES_LEAST, LOBES_MOST)):
			var offset: Vector2 = Vector2.ZERO if index == 0 else Vector2.from_angle(rolls.randf()
					* TAU) * pool.z * rolls.randf_range(0.35, 0.6)
			var radius: float = pool.z * (rolls.randf_range(0.7, 0.85) if index == 0
					else rolls.randf_range(0.4, 0.65))
			var stretch: float = rolls.randf_range(1.0, 1.7)
			var shape: Transform2D = Transform2D(rolls.randf() * PI,
					Vector2(radius * stretch, radius), 0.0, middle + offset)
			_lobes.append(shape.affine_inverse())
			_lobe_sizes.append(radius)
			reach = maxf(reach, offset.length() + radius * stretch)
		_pool_reach.append(reach * (1.0 + POOL_WARP))
		_pool_levels.append(_land_before_pools(middle) - POOL_LIP)
	_lobe_start.append(_lobes.size())
	for index: int in range(_pools.size()):
		_pool_bounds.append(_bound_pool(index))
	pass

# How far inside a pool's shore a spot lies, in metres, below zero outside it.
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

# The half-widths of the patch a pool's water may fill: the ellipse round its middle that holds
# all of the pool with a margin to spare.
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

# One pool at a spot: a clearing levelled round it to its lip, the bowl dug under its water, and
# how damp that leaves the ground, as the new height and the damp.
func _pool(spot: Vector2, index: int, height: float) -> Vector2:
	var pool: Vector4 = _pools[index]
	var middle: Vector2 = Vector2(pool.x, pool.y)
	var reach: float = _pool_reach[index] + APRON_FLAT + APRON_BLEND
	if spot.distance_squared_to(middle) > reach * reach:
		return Vector2(height, 0.0)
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
	return Vector2(shaped, 1.0 - smoothstep(-pool.z * 0.3, DAMP_REACH, -inside))

# -------------------------------------------------------------------------------------------------

# Lays out every desert formation: each cluster's main one and its siblings round it by the seed,
# never on a pool, a river, near the tower or out toward the sea. Each is a rock mesh; the ground
# under it only rises into a low mound of fallen rock.
func _scatter_formations() -> void:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = SEED + 10
	for cluster: Vector4 in CLUSTERS:
		var middle: Vector2 = _world(Vector2(cluster.x, cluster.y))
		_add_formation(middle, cluster.z, cluster.w, rolls, true)
		var siblings: int = rolls.randi_range(3, 5)
		for index: int in range(siblings):
			for attempt: int in range(12):
				var way: Vector2 = Vector2.from_angle(rolls.randf() * TAU)
				var spire: bool = rolls.randf() < 0.3
				var radius: float = cluster.z * (rolls.randf_range(0.2, 0.3) if spire
						else rolls.randf_range(0.3, 0.55))
				var tall: float = cluster.w * (rolls.randf_range(0.7, 0.9) if spire
						else rolls.randf_range(0.35, 0.75))
				var centre: Vector2 = middle + way * cluster.z * rolls.randf_range(1.4, 2.6)
				if _fits(centre, radius + SCREE):
					_add_formation(centre, radius, tall, rolls, false)
					break
	for index: int in range(_forms.size()):
		var reach: float = _forms[index].z * 1.6 + SCREE
		var low: Vector2i = Vector2i(((Vector2(_forms[index].x, _forms[index].y)
				- Vector2.ONE * reach) / 32.0).floor())
		var high: Vector2i = Vector2i(((Vector2(_forms[index].x, _forms[index].y)
				+ Vector2.ONE * reach) / 32.0).floor())
		for row: int in range(low.y, high.y + 1):
			for column: int in range(low.x, high.x + 1):
				var key: Vector2i = Vector2i(column, row)
				if not _form_grid.has(key):
					_form_grid[key] = PackedInt32Array()
				_form_grid[key].append(index)
	pass

# Whether a formation reaching that far round a spot keeps clear of every pool, river and trail,
# the tower and the sea.
func _fits(centre: Vector2, reach: float) -> bool:
	var at: Vector2 = _screen(centre)
	if centre.length() < PLAZA + PLAZA_EASE + reach or _inland(at) < SHORE_DUNES.x + reach:
		return false
	for index: int in range(_pools.size()):
		var pool: Vector4 = _pools[index]
		if centre.distance_to(Vector2(pool.x, pool.y)) \
				< reach + _pool_reach[index] + APRON_FLAT + APRON_BLEND:
			return false
	return _read_field(_river_gap, centre) > reach + 16.0 \
			and _read_field(_trail_gap, centre) > reach + 6.0

# Adds one formation, turned and stretched its own way, and picks the mesh it is made of: a
# mountain block or a long cliff for the big ones, a face for the rest.
func _add_formation(centre: Vector2, radius: float, tall: float,
		rolls: RandomNumberGenerator, main: bool) -> void:
	_forms.append(Vector4(centre.x, centre.y, radius, tall))
	_form_shapes.append(Vector4(rolls.randf() * TAU, rolls.randf_range(1.0, 1.8),
			rolls.randf_range(-500.0, 500.0), rolls.randf_range(-500.0, 500.0)))
	var kinds: Array[int] = [Crop.CLIFF_SHORT, Crop.FACE_TALL, Crop.FACE_WIDE, Crop.MOUNTAIN]
	if main:
		kinds = [Crop.MOUNTAIN, Crop.CLIFF_LONG]
	_form_kinds.append(kinds[rolls.randi_range(0, kinds.size() - 1)])
	pass

# The formations at a spot as the height of the mound of fallen rock under them and how much rock
# lies there: a low talus where the mesh stands and scree spilling onto the sand round it.
func _formations(spot: Vector2) -> Vector2:
	var key: Vector2i = Vector2i((spot / 32.0).floor())
	if not _form_grid.has(key):
		return Vector2(-INF, 0.0)
	var height: float = -INF
	var rock: float = 0.0
	for index: int in _form_grid[key]:
		var form: Vector4 = _forms[index]
		var shape: Vector4 = _form_shapes[index]
		var away: Vector2 = (spot - Vector2(form.x, form.y)).rotated(-shape.x)
		away.x /= shape.y
		var warp: float = _outline.get_noise_2dv(spot * (16.0 / form.z)
				+ Vector2(shape.z, shape.w)) * 0.3 * form.z
		var inside: float = form.z * 1.1 - away.length() + warp
		var mound: float = form.w * MOUND_SHARE * smoothstep(-form.z * 0.5, form.z * 0.6, inside)
		if inside > -form.z * 0.5:
			height = maxf(height, mound + _rock.get_noise_2dv(spot) * 0.15)
		rock = maxf(rock, 1.0 - smoothstep(0.0, SCREE, -inside
				+ _rock.get_noise_2dv(spot) * 1.5))
	return Vector2(height, rock)

# -------------------------------------------------------------------------------------------------

# The band of rows this copy was handed with a flag after `--` (`--band=index/count` to build it,
# `--finish=index/count` to work its rock out), as its index and how many bands there are; none
# for the first.
func _band_asked(flag: String) -> Vector2i:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with(flag):
			var parts: PackedStringArray = argument.trim_prefix(flag).split("/")
			return Vector2i(int(parts[0]), int(parts[1]))
	return Vector2i(-1, 0)

# The first row of a band and the row after its last.
func _band_rows(index: int, count: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(ROWS * index / count, ROWS * (index + 1) / count)

# Hands every band of rows to a copy of this script with a flag, one process a core, and waits
# for them all.
func _run_bands(flag: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PARTS))
	var running: PackedInt32Array = PackedInt32Array()
	for index: int in range(BANDS):
		var arguments: PackedStringArray = PackedStringArray(["--headless", "--path",
				ProjectSettings.globalize_path("res://"), "--script", get_script().resource_path,
				"--", "%s%d/%d" % [flag, index, BANDS]])
		running.append(OS.create_process(OS.get_executable_path(), arguments))
	var waiting: bool = true
	while waiting:
		OS.delay_msec(250)
		waiting = false
		for id: int in running:
			waiting = waiting or OS.is_process_running(id)
	pass

# Puts the built bands' parts together into the whole map: its heights, its ground map, its rock
# hints and where the trails' beds lie.
func _gather_built() -> void:
	_heights = PackedFloat32Array()
	_ground = PackedByteArray()
	_rock_hints = PackedByteArray()
	_beds = PackedByteArray()
	for index: int in range(BANDS):
		var rows: Vector2i = _band_rows(index, BANDS)
		var file: FileAccess = FileAccess.open(_part_path(index), FileAccess.READ)
		var count: int = (rows.y - rows.x) * COLUMNS
		_heights.append_array(file.get_buffer(count * 4).to_float32_array())
		_ground.append_array(file.get_buffer(count * 4))
		_rock_hints.append_array(file.get_buffer(count))
		_beds.append_array(file.get_buffer(count))
		file.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_part_path(index)))
	_first_row = 0
	_row_count = ROWS
	pass

# Puts the finished bands' ground maps together into the whole map's.
func _gather_finished() -> void:
	_ground = PackedByteArray()
	for index: int in range(BANDS):
		var rows: Vector2i = _band_rows(index, BANDS)
		var file: FileAccess = FileAccess.open(_part_path(index), FileAccess.READ)
		_ground.append_array(file.get_buffer((rows.y - rows.x) * COLUMNS * 4))
		file.close()
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_part_path(index)))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_whole_path()))
	pass

# Where one band's part is written.
func _part_path(index: int) -> String:
	return PARTS.path_join("band_%d.bin" % index)

# Where the whole map is written for the bands to finish: its heights, then its ground map, then
# its rock hints.
func _whole_path() -> String:
	return PARTS.path_join("whole.bin")

# Builds one band of rows and writes them as its part: the heights, the ground map, the rock hints
# and where the trails' beds lie.
func _build_band(band: Vector2i) -> void:
	var rows: Vector2i = _band_rows(band.x, band.y)
	_first_row = rows.x
	_row_count = rows.y - rows.x
	_heights.resize(_row_count * COLUMNS)
	_ground.resize(_row_count * COLUMNS * 4)
	_rock_hints.resize(_row_count * COLUMNS)
	_beds.resize(_row_count * COLUMNS)
	for row: int in range(rows.x, rows.y):
		_build_row(row)
	var file: FileAccess = FileAccess.open(_part_path(band.x), FileAccess.WRITE)
	file.store_buffer(_heights.to_byte_array())
	file.store_buffer(_ground)
	file.store_buffer(_rock_hints)
	file.store_buffer(_beds)
	file.close()
	pass

# Brings every slope on land to `CAP_SLOPE` or gentler, so none is too steep to walk up and nothing
# is ever only fallen from, leaving the trails' beds (`_beds`) exactly as they were laid when
# `spare_beds`, at their own gentle grade: first whatever lies lower beside a bed than that slope
# allows is raised, so no bed runs along a drop; then whatever stands steeper over the ground round
# it is lowered. Each is
# a cone of that slope over the map (`_sweep_cone()`). Under the sea the lowering reads the ground
# no lower than `CAP_UNDER` under the surface, so the coast comes down to it no steeper either, and
# leaves the seabed as it was.
func _cap_slopes(spare_beds: bool) -> void:
	if spare_beds:
		var raised: PackedFloat32Array = PackedFloat32Array()
		raised.resize(_heights.size())
		raised.fill(-INF)
		for index: int in range(_heights.size()):
			if _beds[index] == 1:
				raised[index] = _heights[index]
		_sweep_cone(raised, -1.0)
		for index: int in range(_heights.size()):
			if _beds[index] == 0:
				_heights[index] = maxf(_heights[index], raised[index])
	var least: float = SEA_LEVEL - CAP_UNDER
	var capped: PackedFloat32Array = _heights.duplicate()
	for index: int in range(capped.size()):
		capped[index] = maxf(capped[index], least)
	_sweep_cone(capped, 1.0)
	for index: int in range(_heights.size()):
		if not spare_beds or _beds[index] == 0:
			_heights[index] = minf(_heights[index], capped[index])
	pass

# Settles the water into the land the slope cap left, which may have lowered a river's bank or a
# pool's rim under it: every river's water stands no higher than its lower bank allows (less its
# lip), never rising on the way down, and every pool's no higher than its lowest rim; their beds
# and bowls are dug again under the new water; and the slopes are capped once more round what was
# dug, the trails' beds with them now that the land beside them has been raised. Capping round what
# was dug, and one water's banks laid back into another's, can lower a bank under its water again,
# so the water is settled again (`SETTLE_ROUNDS` in all), its beds and bowls alone dug under it
# and the slopes capped round them, which only brings a bank down toward its water's own level.
func _settle_water() -> void:
	for round_index: int in range(SETTLE_ROUNDS):
		for index: int in range(_courses.size()):
			_settle_river(index)
		for index: int in range(_pools.size()):
			_settle_pool(index)
		_dig_again(round_index == 0)
		_cap_slopes(false)
	pass

# Lowers one river's water to its banks, point by point down its course: at each, under the
# lowest ground round it out to where the River node draws its water (`RIVER_DRAWN`) that is not
# its own channel.
func _settle_river(index: int) -> void:
	var course: PackedVector3Array = _courses[index]
	var marks: PackedFloat32Array = _course_marks[index]
	var last: float = INF
	for step: int in range(course.size()):
		var middle: Vector2 = _world(Vector2(course[step].x, course[step].y))
		var half: float = lerpf(1.5, RIVER_HALVES[index], smoothstep(0.0, RIVER_SPRING,
				marks[step]))
		var lowest: float = INF
		for turn: int in range(BANK_WAYS):
			var way: Vector2 = Vector2.from_angle(TAU * float(turn) / float(BANK_WAYS))
			var reach: float = half + 0.5
			while reach <= RIVER_DRAWN:
				var spot: Vector2 = middle + way * reach
				if _read_field(_river_gap, spot) > half + 0.25:
					lowest = minf(lowest, _height_at(spot))
				reach += 1.5
		last = maxf(minf(last, minf(course[step].z, lowest - RIVER_LIP)), SEA_LEVEL)
		course[step].z = last
	var settled: PackedFloat32Array = PackedFloat32Array()
	for point: Vector3 in course:
		settled.append(point.z)
	for step: int in range(course.size()):
		var total: float = 0.0
		var weight: float = 0.0
		for off: int in range(-RIVER_SMOOTH, RIVER_SMOOTH + 1):
			total += settled[clampi(step + off, 0, settled.size() - 1)]
			weight += 1.0
		course[step].z = maxf(minf(total / weight, settled[step]), SEA_LEVEL)
		if step > 0:
			course[step].z = minf(course[step].z, course[step - 1].z)
	_courses[index] = course
	pass

# Lowers one pool's water to its lowest rim: on its shore all round, a little past it, and on the
# edge of the patch its water may fill.
func _settle_pool(index: int) -> void:
	var pool: Vector4 = _pools[index]
	var middle: Vector2 = Vector2(pool.x, pool.y)
	var lowest: float = INF
	for step: int in range(RIM_SAMPLES):
		var way: Vector2 = Vector2.from_angle(TAU * float(step) / float(RIM_SAMPLES))
		var shore: float = 0.0
		while shore < _pool_reach[index] and _pool_inside(middle + way * shore, index) > 0.0:
			shore += 0.5
		for past: float in [0.5, 2.0, 4.0]:
			lowest = minf(lowest, _height_at(middle + way * (shore + past)))
		lowest = minf(lowest, _height_at(middle + way * _pool_bounds[index]))
	_pool_levels[index] = minf(_pool_levels[index], lowest - POOL_LIP)
	pass

# Digs every river's bed and every pool's bowl again under its settled water and, with `banks`,
# lays its banks back from it no steeper than `BANK_GRADE`, only ever lowering the ground, so no
# water lies in a pit or a trench of the cap's slope: the rivers wherever the nearest cell of
# their field says one runs within reach, each pool over the patch round it.
func _dig_again(banks: bool) -> void:
	var corner: Vector2 = _corner()
	var cell_share: float = PIXEL / FIELD_CELL
	var near: float = RIVER_HALVES.max() + RIVER_BANK + (RIVER_RAMP if banks else 0.0)
	for row: int in range(ROWS):
		var field_row: int = mini(roundi(float(row) * cell_share), _field_rows - 1) * _field_columns
		for column: int in range(COLUMNS):
			var cell: int = field_row + mini(roundi(float(column) * cell_share), _field_columns - 1)
			if _river_gap[cell] < near:
				var spot: Vector2 = corner + Vector2(float(column), float(row)) * PIXEL
				var index: int = row * COLUMNS + column
				_heights[index] = minf(_heights[index], _river_bed(spot,
						banks and not _by_a_pool(spot)))
	for pool: int in range(_pools.size()):
		var middle: Vector2 = Vector2(_pools[pool].x, _pools[pool].y)
		var reach: Vector2 = Vector2.ONE * (_pool_reach[pool] + APRON_FLAT + BANK_REACH)
		var first: Vector2i = Vector2i(((middle - reach - corner) / PIXEL).floor()).clamp(
				Vector2i.ZERO, Vector2i(COLUMNS - 1, ROWS - 1))
		var last: Vector2i = Vector2i(((middle + reach - corner) / PIXEL).ceil()).clamp(
				Vector2i.ZERO, Vector2i(COLUMNS - 1, ROWS - 1))
		for row: int in range(first.y, last.y + 1):
			for column: int in range(first.x, last.x + 1):
				var spot: Vector2 = corner + Vector2(float(column), float(row)) * PIXEL
				var index: int = row * COLUMNS + column
				_heights[index] = minf(_heights[index], _pool_bowl(spot, pool, banks))
	pass

# The highest the ground may stand at a spot by a river's settled water: its bed under the water,
# rounded across, and with `banks`, past its bank, a slope rising from a lip over the water no
# steeper than `BANK_GRADE` for `RIVER_RAMP`; nothing past its mouth or beyond.
func _river_bed(spot: Vector2, banks: bool) -> float:
	var gap: float = _read_field(_river_gap, spot)
	var index: int = roundi(_river_id[_field_index(spot)])
	var travelled: float = _read_field(_river_along, spot)
	var half: float = lerpf(1.5, RIVER_HALVES[index], smoothstep(0.0, RIVER_SPRING, travelled))
	if travelled >= _mouths[index] + RIVER_PAST_COAST:
		return INF
	var water: float = _river_surface(index, travelled)
	if gap >= half:
		if not banks or gap > half + RIVER_BANK + RIVER_RAMP:
			return INF
		return water + RIVER_LIP + maxf(gap - half - RIVER_BANK, 0.0) * BANK_GRADE
	var across: float = gap / half
	return water - _river_depth(index, travelled) * (1.0 - across * across)

# Whether a spot lies within a pool's apron and the slope round it, which a river's banks are not
# laid back into, so no river lowers a pool's rim and pulls its water down.
func _by_a_pool(spot: Vector2) -> bool:
	for index: int in range(_pools.size()):
		var pool: Vector4 = _pools[index]
		var reach: float = _pool_reach[index] + APRON_FLAT + POOL_KEEP
		if spot.distance_squared_to(Vector2(pool.x, pool.y)) < reach * reach:
			return true
	return false

# The highest the ground may stand at a spot by a pool's settled water: its bowl under the water,
# and with `banks`, outside it, a flat apron at its lip (`APRON_FLAT`), then a slope no steeper
# than `BANK_GRADE`.
func _pool_bowl(spot: Vector2, index: int, banks: bool) -> float:
	var inside: float = _pool_inside(spot, index)
	if inside <= 0.0:
		if not banks:
			return INF
		return _pool_levels[index] + POOL_LIP + maxf(-inside - APRON_FLAT, 0.0) * BANK_GRADE
	var pool: Vector4 = _pools[index]
	var share: float = clampf(inside / (pool.z * POOL_BOWL), 0.0, 1.0)
	var level: float = _pool_levels[index]
	var depth: float = minf(pool.w, level - SEA_LEVEL - POOL_ABOVE_SEA)
	return level + POOL_LIP - (depth + POOL_LIP) * share * (2.0 - share)

# Two sweeps of a cone of `CAP_SLOPE` over the map: with `way` 1 each sample becomes the least of
# itself and every other sample plus the slope across to it, lowering what stands too steep; with
# -1 the most of itself and every other sample less the slope, raising what lies too low.
func _sweep_cone(field: PackedFloat32Array, way: float) -> void:
	var straight: float = CAP_SLOPE * PIXEL * way
	var slant: float = straight * sqrt(2.0)
	for row: int in range(ROWS):
		var base: int = row * COLUMNS
		for column: int in range(COLUMNS):
			var index: int = base + column
			var value: float = field[index] * way
			if column > 0:
				value = minf(value, (field[index - 1] + straight) * way)
			if row > 0:
				var above: int = index - COLUMNS
				value = minf(value, (field[above] + straight) * way)
				if column > 0:
					value = minf(value, (field[above - 1] + slant) * way)
				if column < COLUMNS - 1:
					value = minf(value, (field[above + 1] + slant) * way)
			field[index] = value * way
	for row: int in range(ROWS - 1, -1, -1):
		var base: int = row * COLUMNS
		for column: int in range(COLUMNS - 1, -1, -1):
			var index: int = base + column
			var value: float = field[index] * way
			if column < COLUMNS - 1:
				value = minf(value, (field[index + 1] + straight) * way)
			if row < ROWS - 1:
				var below: int = index + COLUMNS
				value = minf(value, (field[below] + straight) * way)
				if column < COLUMNS - 1:
					value = minf(value, (field[below + 1] + slant) * way)
				if column > 0:
					value = minf(value, (field[below - 1] + slant) * way)
			field[index] = value * way
	pass

# Writes the whole map, capped, for the bands to finish.
func _store_whole() -> void:
	var file: FileAccess = FileAccess.open(_whole_path(), FileAccess.WRITE)
	file.store_buffer(_heights.to_byte_array())
	file.store_buffer(_ground)
	file.store_buffer(_rock_hints)
	file.close()
	pass

# Reads one band of rows of the whole map (with a row either side, so its slopes can be read at
# its edges), works its rock out and writes the band's own ground map as its part.
func _finish_band(band: Vector2i) -> void:
	var rows: Vector2i = _band_rows(band.x, band.y)
	_first_row = maxi(rows.x - 1, 0)
	var last: int = mini(rows.y + 1, ROWS)
	_row_count = last - _first_row
	var cells: int = COLUMNS * ROWS
	var file: FileAccess = FileAccess.open(_whole_path(), FileAccess.READ)
	file.seek(_first_row * COLUMNS * 4)
	_heights = file.get_buffer(_row_count * COLUMNS * 4).to_float32_array()
	file.seek(cells * 4 + _first_row * COLUMNS * 4)
	_ground = file.get_buffer(_row_count * COLUMNS * 4)
	file.seek(cells * 8 + _first_row * COLUMNS)
	_rock_hints = file.get_buffer(_row_count * COLUMNS)
	file.close()
	for row: int in range(rows.x, rows.y):
		_finish_row(row)
	var from: int = (rows.x - _first_row) * COLUMNS * 4
	var part: FileAccess = FileAccess.open(_part_path(band.x), FileAccess.WRITE)
	part.store_buffer(_ground.slice(from, from + (rows.y - rows.x) * COLUMNS * 4))
	part.close()
	pass

# Builds one row of the map, every sample in it: its height, its ground and its rock hint.
func _build_row(row: int) -> void:
	var corner: Vector2 = _corner()
	var offset: int = (row - _first_row) * COLUMNS
	for column: int in range(COLUMNS):
		var spot: Vector2 = corner + Vector2(float(column), float(row)) * PIXEL
		var at: Vector2 = _screen(spot)
		var share: Vector3 = _regions(at)
		var made: Vector4 = _sample(spot, at, share)
		var index: int = offset + column
		_heights[index] = made.x
		_rock_hints[index] = roundi(clampf(made.y, 0.0, 1.0) * 255.0)
		_beds[index] = 1 if _trail_at(spot, share).x < 0.0 else 0
		_ground[index * 4 + 1] = roundi(clampf(made.z, 0.0, 1.0) * 255.0)
		_ground[index * 4 + 2] = roundi(clampf(made.w, 0.0, 1.0) * 255.0)
		_ground[index * 4 + 3] = roundi(clampf(share.x + share.y * 0.5, 0.0, 1.0) * 255.0)
	pass

# The world at one spot (on the map, and in the layout's frame, with the share of each region
# there): its height, the rock the formations lay there, how damp it is, and how alive.
func _sample(spot: Vector2, at: Vector2, share: Vector3) -> Vector4:
	var inland: float = _inland(at)
	if inland < -OPEN_SEA:
		return Vector4(_open_sea(inland), 0.0, 0.0, 0.0)
	var height: float = _land(spot, at, share)
	var rock: float = 0.0
	var damp: float = 0.0
	var life: float = 0.0
	if share.x > 0.0:
		var formed: Vector2 = _formations(spot)
		height = maxf(height, formed.x * share.x + height * (1.0 - share.x)) \
				if formed.x > -INF else height
		rock = formed.y * share.x
		damp = _ellipse_share(at, PANS, 0.55) * PAN_SALT * share.x
	var trail: Vector2 = _trail_at(spot, share)
	var path: float = 0.0
	if trail.x < TRAIL_REACH:
		var wall: float = lerpf(RANGE_WALL, WOODS_WALL, share.z + share.x)
		var carved: float = smoothstep(TRAIL_SHOULDER, TRAIL_SHOULDER + wall, trail.x)
		height = lerpf(trail.y, _walled(height, trail, share), carved)
		var verge: float = 1.0 - smoothstep(0.0, wall * 0.5, trail.x
				+ _outline.get_noise_2dv(spot * 0.4) * 4.0)
		life = maxf(life, VALLEY_LIFE * verge * share.y)
		path = (1.0 - smoothstep(PATH_HALF - 0.6, PATH_HALF + 0.9, _read_field(_path_gap, spot)
				+ _outline.get_noise_2dv(spot * 0.9) * 0.7)) * (1.0 - smoothstep(0.2, 0.6, share.x))
		rock *= carved
	life = maxf(life, _life_of(at, share))
	life = lerpf(life, PATH_LIFE, path)
	var river: Vector3 = _river_at(spot, height)
	height = river.x
	damp = maxf(damp, river.y)
	life = river.z if river.z >= 0.0 else life
	for index: int in range(_pools.size()):
		var dug: Vector2 = _pool(spot, index, height)
		height = dug.x
		damp = maxf(damp, dug.y)
		if dug.y > 0.0:
			life *= 1.0 - dug.y
	var coasted: Vector2 = _coast(at, inland, height, share)
	if coasted.y > 0.0:
		life *= 1.0 - coasted.y
	return Vector4(maxf(coasted.x, _river_floor(spot, inland)), rock, damp, life)

# The volcano before its lava is laid: a cone rising to `VOLCANO_PEAK` over its ellipse, scored by
# gullies, a crater `CRATER_DEPTH` deep sunk in its top, and a level bench on its flank under each
# lake at its foot, as wide again as the lake, so the lake lies on it rather than cut into a slope.
func _volcano_land(at: Vector2) -> float:
	var cone: float = _cone(at)
	var gullies: float = (clampf(_massif.get_noise_2dv(at * 1.6 + Vector2(40.0, 0.0)) * 0.5
			+ 0.5, 0.0, 1.0) - 0.5) * VOLCANO_GULLIES * smoothstep(1.0, 0.5,
			((at - VOLCANO_MIDDLE) / VOLCANO_RADII).length())
	var from_top: float = at.distance_to(VOLCANO_MIDDLE)
	var rim: float = VOLCANO_PEAK * pow(clampf(1.0 - CRATER_RADIUS / VOLCANO_RADII.y, 0.0, 1.0),
			VOLCANO_SHAPE)
	var crater: float = lerpf(rim - CRATER_DEPTH, rim, smoothstep(CRATER_RADIUS * 0.6,
			CRATER_RADIUS, from_top))
	var height: float = (minf(cone, crater) if from_top < CRATER_RADIUS * 1.2 else cone) + gullies
	for lake: int in range(1, LAVA_LAKES.size()):
		var middle: Vector2 = Vector2(LAVA_LAKES[lake].x, LAVA_LAKES[lake].y)
		var radius: float = LAVA_LAKES[lake].z
		height = lerpf(height, _cone(middle), 1.0 - smoothstep(radius * 1.3, radius * 2.2,
				at.distance_to(middle)))
	return height

# The volcano's cone alone at a spot, rising to `VOLCANO_PEAK` over its ellipse.
func _cone(at: Vector2) -> float:
	var reach: float = ((at - VOLCANO_MIDDLE) / VOLCANO_RADII).length()
	return VOLCANO_PEAK * pow(clampf(1.0 - reach, 0.0, 1.0), VOLCANO_SHAPE)

# The land before rivers, pools and the coast: each region's own ground, blended where they meet,
# and the plaza round the tower levelled.
func _land(spot: Vector2, at: Vector2, share: Vector3) -> float:
	var height: float = 0.0
	var volcanic: float = _volcanic(at)
	if share.x > 0.0:
		height += share.x * _desert_land(spot, at)
	if share.y - volcanic > 0.0:
		height += (share.y - volcanic) * _range_land(at)
	if share.z > 0.0:
		height += share.z * _woods_land(at)
	if volcanic > 0.0:
		height += volcanic * _volcano_land(at)
	var distance: float = spot.length()
	if distance < PLAZA + PLAZA_EASE:
		height *= smoothstep(PLAZA, PLAZA + PLAZA_EASE, distance)
	return height

# The land before the pools, for the level a pool's water stands at.
func _land_before_pools(spot: Vector2) -> float:
	var at: Vector2 = _screen(spot)
	var share: Vector3 = _regions(at)
	var height: float = _land(spot, at, share)
	var trail: Vector2 = _trail_at(spot, share)
	if trail.x < TRAIL_REACH:
		height = lerpf(trail.y, _walled(height, trail, share), smoothstep(TRAIL_SHOULDER,
				TRAIL_SHOULDER + lerpf(RANGE_WALL, WOODS_WALL, share.z + share.x), trail.x))
	return _river_at(spot, height).x

# The mountains held low beside a trail or a basin, so the camera looks over the wall on its own
# side: no more than `WALL_CAP` over the bed at the wall's top, and rising from there no steeper
# than `WALL_SLOPE` toward the peaks.
func _walled(height: float, trail: Vector2, share: Vector3) -> float:
	var cap: float = trail.y + WALL_CAP + maxf(trail.x - TRAIL_SHOULDER - RANGE_WALL, 0.0) \
			* WALL_SLOPE
	return lerpf(height, minf(height, cap), share.y)

# The white desert's sands: dunes growing away from the tower and taller still toward the east,
# fields of big dunes, flats where lone crescent dunes wander, and dry lakes of salt; every dune
# easing out toward the shore (`SHORE_DUNES`), so the sand runs down to the sea as a wide beach.
func _desert_land(spot: Vector2, at: Vector2) -> float:
	var distance: float = spot.length()
	var way: Vector2 = WIND.normalized()
	var shore: float = smoothstep(SHORE_DUNES.x, SHORE_DUNES.y, _inland(at))
	var reach: float = lerpf(DUNE_NEAR, DUNE_FAR,
			smoothstep(PLAZA + PLAZA_EASE, DESERT_REACH * 0.8, distance)) \
			* (1.0 + RIGHT_DUNES * smoothstep(0.1, 0.8, at.x / DESERT_REACH)) * shore
	var dunes: float = _dune_wave(spot, way, DUNE_LENGTH, DUNE_RISE) * 2.0 - 1.0 \
			+ (_dune_wave(spot, way.rotated(CROSS_TURN), CROSS_LENGTH, DUNE_RISE) * 2.0 - 1.0) \
			* CROSS_SHARE
	var segment: float = 0.4 + 0.6 * clampf(_crest.get_noise_2dv(spot) * 0.5 + 0.5, 0.0, 1.0)
	var flat: float = _ellipse_share(at, FLATS, 0.5)
	var height: float = dunes * segment * reach * (1.0 - flat * 0.85) \
			+ _swell.get_noise_2dv(spot) * SWELL
	var erg: float = _ellipse_share(at, ERGS, 0.45) * shore
	height += erg * ERG_HEIGHT * (0.3 + 0.7 * _dune_wave(spot, way, ERG_LENGTH, ERG_RISE)
			* (0.6 + 0.4 * segment))
	if flat > 0.0:
		height += flat * _barchans(spot, way) * shore
	return lerpf(height, PAN_LEVEL, _ellipse_share(at, PANS, 0.55))

# One family of dunes across a wind, from 0 to 1: a long back that steepens toward a sharp crest,
# then a slip face that falls hard from the crest and eases out at its foot.
func _dune_wave(spot: Vector2, way: Vector2, length: float, rise: float) -> float:
	var phase: float = spot.dot(way) / length + _bend.get_noise_2dv(spot) * DUNE_BEND / length
	var part: float = phase - floorf(phase)
	if part < rise:
		return pow(part / rise, 1.6)
	var fall: float = (part - rise) / (1.0 - rise)
	return (1.0 - fall) * (1.0 - fall)

# Lone crescent dunes on a flat, one to a cell at most: a gentle back to windward, a slip face
# falling to leeward, and two horns reaching on downwind round the hollow it leaves.
func _barchans(spot: Vector2, way: Vector2) -> float:
	var side: Vector2 = Vector2(-way.y, way.x)
	var cell: Vector2 = (Vector2(spot.dot(way), spot.dot(side)) / BARCHAN_CELL).floor()
	var most: float = 0.0
	for row: int in range(-1, 2):
		for column: int in range(-1, 2):
			var id: Vector2 = cell + Vector2(float(column), float(row))
			var luck: float = ShaderNoise.hash21(id + Vector2(4.1, 8.3))
			if luck < 0.45:
				continue
			var middle: Vector2 = (id + Vector2(ShaderNoise.hash21(id), luck) * 0.6 + Vector2.ONE
					* 0.2) * BARCHAN_CELL
			var size: float = lerpf(0.6, 1.2, ShaderNoise.hash21(id + Vector2(1.7, 2.9)))
			var local: Vector2 = Vector2(spot.dot(way), spot.dot(side)) - middle
			var along: float = local.x / (BARCHAN_LENGTH * size)
			var across: float = local.y / (BARCHAN_LENGTH * size * 0.9)
			var back: float = along / (1.6 if along < 0.0 else 0.55)
			var body: float = 1.0 - (back * back + across * across)
			var hollow_along: float = (along - 0.75) / 0.8
			var hollow_across: float = across / 0.62
			var hollow: float = 1.0 - (hollow_along * hollow_along + hollow_across * hollow_across)
			var dune: float = maxf(body, 0.0) - maxf(hollow, 0.0) * 1.4
			most = maxf(most, clampf(dune, 0.0, 1.0) * BARCHAN_HEIGHT * size)
	return most

# How much of the nearest of some ellipses covers a spot, easing out past a share of its radii.
func _ellipse_share(at: Vector2, ellipses: Array[Rect2], from: float) -> float:
	var most: float = 0.0
	for one: Rect2 in ellipses:
		var reach: Vector2 = (at - one.position) / one.size
		most = maxf(most, 1.0 - smoothstep(from, 1.0, reach.length()))
	return most

# The mountains before their trails are cut: foothills rising from where they begin, and a
# massif of sharp ridges and peaks on them, rising away from the edges.
func _range_land(at: Vector2) -> float:
	var inside: float = _range_depth(at)
	var ridges: float = clampf(_massif.get_noise_2dv(at) * 0.5 + 0.5, 0.0, 1.0)
	var massif: float = pow(ridges, 1.7) * PEAK * smoothstep(PEAK_FROM, PEAK_FULL, inside)
	return _foothills(at) + massif + _rock.get_noise_2dv(at * 0.3) * 0.4

# The foothills the mountains stand on: rising from the desert's edge, and falling to the
# forest's hills at the far end.
func _foothills(at: Vector2) -> float:
	var inside: float = _range_depth(at)
	return smoothstep(-40.0, FOOT_REACH, inside) * FOOT_RISE \
			+ _hills.get_noise_2dv(at * 1.5) * 3.0

# The forest's rolling hills, rising toward the mountains.
func _woods_land(at: Vector2) -> float:
	var near_range: float = 1.0 - smoothstep(0.0, 260.0, -_range_depth(at))
	return HILLS_BASE + _hills.get_noise_2dv(at) * HILLS \
			+ _swell.get_noise_2dv(at * 0.9) * 2.5 + near_range * FOOT_RISE * 0.7

# How alive the ground is before the trails, the rivers and the coast have their say: none in
# the desert; scrub over the mountains' slopes (the maquis of the Amalfi coast's hills), rising to
# meadow toward the forest; and lush over all the forest, though never as high as a path
# (`PATH_LIFE`, at the top of the scale), so grass fading into a path passes through nothing but
# grass.
func _life_of(at: Vector2, share: Vector3) -> float:
	var lush: float = WOODS_LIFE + _lush.get_noise_2dv(at) * 0.06
	var toward_woods: float = smoothstep(-150.0, 20.0, _ellipse_inland(at, WOODS_MIDDLE,
			WOODS_RADII) + _lush.get_noise_2dv(at * 0.5) * 40.0)
	var meadow: float = MEADOW_LIFE * toward_woods * share.y
	return (lush * share.z + maxf(meadow, SCRUB_LIFE * smoothstep(0.3, 0.6, share.y))) \
			* (1.0 - smoothstep(0.2, 0.6, _volcanic(at)))

# The nearest trail or basin at a spot: how far outside its flat bed (x) and the bed's height (y).
# The bed is a valley floor `VALLEY_HALF` each side in the mountains and a narrow trail
# elsewhere, by the regions' shares there.
func _trail_at(spot: Vector2, share: Vector3) -> Vector2:
	var gap: float = _read_field(_trail_gap, spot) - lerpf(TRAIL_HALF, VALLEY_HALF, share.y)
	if gap >= TRAIL_REACH:
		return Vector2(TRAIL_REACH, 0.0)
	return Vector2(gap, _read_field(_trail_bed, spot))

# -------------------------------------------------------------------------------------------------

# The river at a spot, over the land there, as the new height, how damp it leaves the ground,
# and how alive (below zero where it leaves the life as it was): its bed dug under its water,
# rounded across; banks rising from it; the land along it held above its water out past the
# River node's own rim (`RIVER_HOLD`) so it spills nowhere, even at its narrow spring; and in the
# hills the land cut down into a valley toward it.
func _river_at(spot: Vector2, land: float) -> Vector3:
	var gap: float = _read_field(_river_gap, spot)
	if gap >= RIVER_REACH:
		return Vector3(land, 0.0, -1.0)
	var index: int = roundi(_river_id[_field_index(spot)])
	var travelled: float = _read_field(_river_along, spot)
	var half: float = lerpf(1.5, RIVER_HALVES[index], smoothstep(0.0, RIVER_SPRING, travelled))
	var water: float = _river_surface(index, travelled)
	var bank: float = water + RIVER_LIP
	var outer: float = maxf(half + RIVER_BANK + RIVER_LEVEE, RIVER_HOLD)
	var valley: float = outer + RIVER_VALLEY
	var damp: float = 1.0 - smoothstep(half, half + DAMP_REACH, gap)
	var edge: float = SOIL_REACH + _outline.get_noise_2dv(spot * 0.5) * SOIL_WOBBLE
	var life: float = -1.0
	if index == 0:
		life = (1.0 - smoothstep(edge - 1.0, edge + 1.0, gap - half)) * SOIL_LIFE
		if gap > half + edge + 1.0:
			life = -1.0
	elif gap < half:
		life = SILT_LIFE
	if gap < half:
		var across: float = gap / half
		return Vector3(water - _river_depth(index, travelled) * (1.0 - across * across), damp,
				life)
	var held: float = maxf(land, bank)
	if index > 0 and land > bank:
		held = lerpf(bank, land, smoothstep(half + RIVER_BANK, valley, gap))
	if gap < half + RIVER_BANK:
		return Vector3(lerpf(water, held, smoothstep(half, half + RIVER_BANK, gap)), damp, life)
	if gap < outer:
		return Vector3(held, damp, life)
	return Vector3(lerpf(held, land, smoothstep(outer, outer + RIVER_LEVEE, gap)), damp, life)

# A river's water at a distance along its course, from its spring down to the sea's level at its
# mouth, falling as its points say.
func _river_surface(index: int, travelled: float) -> float:
	if travelled >= _mouths[index]:
		return SEA_LEVEL
	var course: PackedVector3Array = _courses[index]
	var marks: PackedFloat32Array = _course_marks[index]
	var step: int = clampi(marks.bsearch(travelled) - 1, 0, marks.size() - 2)
	var length: float = maxf(marks[step + 1] - marks[step], 0.001)
	var level: float = maxf(lerpf(course[step].z, course[step + 1].z,
			clampf((travelled - marks[step]) / length, 0.0, 1.0)), SEA_LEVEL)
	return lerpf(level, SEA_LEVEL, smoothstep(_mouths[index] - RIVER_OUTFALL, _mouths[index],
			travelled))

# How deep a river runs down its middle at a distance along its course: barely at its spring,
# then head and shoulders deep, shallowing as it nears the sea.
func _river_depth(index: int, travelled: float) -> float:
	var depth: float = RIVER_DEPTH * lerpf(0.15, 1.0, smoothstep(0.0, RIVER_SPRING, travelled))
	return maxf(minf(depth, _river_surface(index, travelled) - SEA_LEVEL - POOL_ABOVE_SEA),
			minf(depth, RIVER_MOUTH_DEPTH))

# The least the ground may stand at a spot in or beside a river, however the beach falls toward
# the sea round it: its own bed in the river, so the coast never digs its channel deeper, and on
# its banks a lip over its water, so it spills nowhere; nothing away from it or out at sea.
func _river_floor(spot: Vector2, inland: float) -> float:
	var gap: float = _read_field(_river_gap, spot)
	if gap >= RIVER_REACH or inland < 0.0:
		return -INF
	var index: int = roundi(_river_id[_field_index(spot)])
	var travelled: float = _read_field(_river_along, spot)
	var half: float = lerpf(1.5, RIVER_HALVES[index], smoothstep(0.0, RIVER_SPRING, travelled))
	if gap > maxf(half + RIVER_BANK + RIVER_LEVEE, RIVER_HOLD):
		return -INF
	var water: float = _river_surface(index, travelled)
	if gap < half:
		var across: float = gap / half
		return water - _river_depth(index, travelled) * (1.0 - across * across)
	return water + RIVER_LIP * smoothstep(half, half + RIVER_BANK, gap)

# -------------------------------------------------------------------------------------------------

# The seabed out past the drop, falling to the deep floor.
func _open_sea(inland: float) -> float:
	return lerpf(SEA_LEVEL - DROP_DEPTH, SEABED, smoothstep(0.0, DEEP_SLOPE, -inland - 60.0))

# The coast at a spot, as the height and how much the sea has taken of the ground's life: a beach
# where the land comes down to the sea, and elsewhere a rocky side, the land rounding over a
# shoulder (`SHOULDER` wide, the grass giving way to scrub and rock starting to show through it)
# into a steep face down to deep water at its foot. Under the water, before the beaches, lies a
# shelf shallow enough to wade, then the drop into the deep.
func _coast(at: Vector2, inland: float, land: float, share: Vector3) -> Vector2:
	var cliff: float = smoothstep(0.3, 0.7, _cliffy(at, share)) if share.x < 0.99 else 0.0
	var beach: Vector2 = _beach(at, inland, land)
	if cliff <= 0.0:
		return beach
	var top: float = maxf(land, SEA_LEVEL + CLIFF_LEAST)
	var tall: float = top - SEA_LEVEL
	var run: float = maxf(CLIFF_FACE, tall * CLIFF_RUN)
	var brow: float = top - tall * BROW_DROP
	var height: float = top
	if inland < 0.0:
		height = minf(lerpf(SEA_LEVEL - 1.2, SEA_LEVEL - DROP_DEPTH, smoothstep(0.0, 18.0,
				-inland)), beach.x)
	elif inland < run:
		var up: float = inland / run
		height = lerpf(SEA_LEVEL - 1.2, brow, pow(up, 1.3)) \
				+ _rock.get_noise_2dv(at * 0.6) * tall * 0.12 * up * (1.0 - up)
	elif inland < run + SHOULDER:
		var over: float = 1.0 - (inland - run) / SHOULDER
		height = lerpf(top, brow, over * over)
	var bare: float = 1.0 - smoothstep(run, run + SHOULDER, inland)
	return Vector2(lerpf(beach.x, height, cliff), lerpf(beach.y, bare * 0.3, cliff))

# The coast as a beach: a low beach the waves run up, a longer one above it rising to the land no
# steeper than `BEACH_GRADE` (but never running further inland than `BEACH_MOST`) that only ever
# lowers the land toward the beach, then under the water a shelf, and the seabed falling into the
# deep beyond it. How much of the ground's life the sand has taken rides along.
func _beach(at: Vector2, inland: float, land: float) -> Vector2:
	var reach: float = clampf((land - SEA_LEVEL - LOW_RISE) / BEACH_GRADE, HIGH_BEACH,
			BEACH_MOST)
	var sandy: float = 1.0 - smoothstep(LOW_BEACH + reach * 0.8, LOW_BEACH + reach * 1.2, inland)
	if inland >= LOW_BEACH + reach:
		return Vector2(land, sandy)
	if inland >= LOW_BEACH:
		return Vector2(minf(lerpf(SEA_LEVEL + LOW_RISE, land, smoothstep(LOW_BEACH,
				LOW_BEACH + reach, inland)), land), sandy)
	if inland >= 0.0:
		return Vector2(minf(SEA_LEVEL + LOW_RISE * inland / LOW_BEACH, land), 1.0)
	var shelf: float = maxf(SHELF + SHELF_WANDER * _shore.get_noise_2dv(at * 1.3
			+ Vector2(90.0, 0.0)), SHELF_LEAST)
	var drop: float = lerpf(DROP_SHARP, DROP_GENTLE, smoothstep(-0.2, 0.2,
			_shore.get_noise_2dv(at + Vector2(-200.0, 50.0))))
	var out: float = -inland
	if out < shelf:
		var bars: float = _swell.get_noise_2dv(at * 3.0) * 0.04
		return Vector2(SEA_LEVEL - SHELF_DEPTH * pow(out / shelf, SHELF_EASE) + bars, 1.0)
	if out < shelf + drop:
		return Vector2(lerpf(SEA_LEVEL - SHELF_DEPTH, SEA_LEVEL - DROP_DEPTH,
				smoothstep(0.0, drop, out - shelf)), 1.0)
	return Vector2(lerpf(SEA_LEVEL - DROP_DEPTH, SEABED, smoothstep(0.0, DEEP_SLOPE,
			out - shelf - drop)), 1.0)

# -------------------------------------------------------------------------------------------------

# Works the rock out from the finished heights for one row of the map: in the mountains and on
# the rocky sides of the coast, any ground steeper than a walker climbs is rock, and stone shows
# through in patches on what is nearly that steep (more gradually outside the mountains, so the
# land rounds over into its rock rather than turning to it at a line); life never grows on rock.
# The formations' own rock is kept.
func _finish_row(row: int) -> void:
	var corner: Vector2 = _corner()
	for column: int in range(COLUMNS):
		var index: int = (row - _first_row) * COLUMNS + column
		var region: float = float(_ground[index * 4 + 3]) / 255.0
		var hint: float = float(_rock_hints[index]) / 255.0
		var rock: float = hint
		if region < 0.98:
			var slope: float = _slope(column, row)
			var spot: Vector2 = corner + Vector2(float(column), float(row)) * PIXEL
			var rough: float = _rock.get_noise_2dv(spot * 0.7) * 0.15
			var mountain: float = 1.0 - absf(region - 0.5) * 2.0
			var steep: float = lerpf(1.1, 0.62, mountain)
			var soft: float = lerpf(0.5, 0.2, mountain)
			rock = maxf(rock, smoothstep(steep - soft, steep + 0.1, slope + rough * (1.0
					+ soft * 2.0)))
			if _heights[index] < SEA_LEVEL - 0.3:
				rock *= smoothstep(SEA_LEVEL - 3.0, SEA_LEVEL - 0.3, _heights[index])
		var life: float = float(_ground[index * 4 + 2]) / 255.0
		_ground[index * 4] = roundi(clampf(rock, 0.0, 1.0) * 255.0)
		_ground[index * 4 + 2] = roundi(clampf(life * (1.0 - smoothstep(0.2, 0.55, rock)), 0.0,
				1.0) * 255.0)
	pass

# How steep the finished ground is at a sample, as metres up a metre across, from the rows this
# copy holds.
func _slope(column: int, absolute: int) -> float:
	var row: int = absolute - _first_row
	var left: int = maxi(column - 1, 0)
	var right: int = mini(column + 1, COLUMNS - 1)
	var up: int = maxi(row - 1, 0)
	var down: int = mini(row + 1, _row_count - 1)
	var across: float = (_heights[row * COLUMNS + right] - _heights[row * COLUMNS + left]) \
			/ (float(right - left) * PIXEL)
	var along: float = (_heights[down * COLUMNS + column] - _heights[up * COLUMNS + column]) \
			/ (float(down - up) * PIXEL)
	return Vector2(across, along).length()

# The height of the finished ground at a spot on the map, bilinear.
func _height_at(spot: Vector2) -> float:
	var place: Vector2 = ((spot - _corner()) / PIXEL).clamp(Vector2.ZERO,
			Vector2(float(COLUMNS - 1), float(ROWS - 1)) - Vector2.ONE * 0.001)
	var left: int = int(place.x)
	var top: int = int(place.y)
	var part: Vector2 = place - Vector2(float(left), float(top))
	var first: int = top * COLUMNS + left
	return lerpf(lerpf(_heights[first], _heights[first + 1], part.x),
			lerpf(_heights[first + COLUMNS], _heights[first + COLUMNS + 1], part.x), part.y)

# The region of the finished map at a spot, 1 the desert, 0.5 the mountains, 0 the forest.
func _region_at(spot: Vector2) -> float:
	var place: Vector2i = Vector2i(((spot - _corner()) / PIXEL).round()).clamp(Vector2i.ZERO,
			Vector2i(COLUMNS - 1, ROWS - 1))
	return float(_ground[(place.y * COLUMNS + place.x) * 4 + 3]) / 255.0

# Stands the outcrops: every desert formation as it was laid out, crags on the mountains' steep
# faces away from the trails, white rock on the forest's steepest ground, and rocks at the foot of
# the cliffs along the coast, none in the lava; every one of them white limestone outside the
# desert and the volcano. Each is (x, z, yaw, kind) and (radius, height, pale, sunk).
func _stand_crags() -> Array:
	var spots: PackedVector4Array = PackedVector4Array()
	var shapes: PackedVector4Array = PackedVector4Array()
	for index: int in range(_forms.size()):
		var form: Vector4 = _forms[index]
		spots.append(Vector4(form.x, form.y, _form_shapes[index].x, float(_form_kinds[index])))
		shapes.append(Vector4(form.z * _form_shapes[index].y, form.w, 0.0, form.w * 0.08))
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = SEED + 40
	var corner: Vector2 = _corner()
	var steps: Vector2i = Vector2i((_span() / CRAG_STEP).floor())
	for row: int in range(steps.y):
		for column: int in range(steps.x):
			var spot: Vector2 = corner + (Vector2(float(column), float(row))
					+ Vector2(rolls.randf(), rolls.randf())) * CRAG_STEP
			var region: float = _region_at(spot)
			var kind_roll: float = rolls.randf()
			var size_roll: float = rolls.randf()
			var turn_roll: float = rolls.randf()
			if region > 0.9 or _height_at(spot) < SEA_LEVEL + 0.5:
				continue
			var fall: Vector2 = _downhill(spot)
			if fall.length() < CRAG_STEEP or _read_field(_trail_gap, spot) < CRAG_CLEAR \
					or _read_field(_river_gap, spot) < 12.0:
				continue
			var mountain: bool = region > 0.3
			if not mountain and kind_roll > 0.35:
				continue
			var yaw: float = atan2(fall.x, fall.y) + (turn_roll - 0.5) * 0.8
			var kinds: Array[int] = [Crop.FACE_TALL, Crop.FACE_WIDE, Crop.CLIFF_SHORT,
					Crop.MOUNTAIN]
			var kind: int = kinds[mini(floori(kind_roll * float(kinds.size())), kinds.size() - 1)]
			var radius: float = lerpf(4.0, 9.0, size_roll)
			var tall: float = radius * lerpf(0.9, 1.6, turn_roll)
			if not _lava_near(spot, radius + 3.0).is_empty():
				continue
			spots.append(Vector4(spot.x, spot.y, yaw, float(kind)))
			shapes.append(Vector4(radius, tall, _pale_at(spot), tall * 0.35))
	_stand_coast_rocks(spots, shapes, rolls)
	_stand_sea_cliffs(spots, shapes, rolls)
	return [spots, shapes]

# Rocks at the foot of the cliffs along the coast, white limestone outside the desert, one every
# few tens of metres where the ground rises steeply out of the sea.
func _stand_coast_rocks(spots: PackedVector4Array, shapes: PackedVector4Array,
		rolls: RandomNumberGenerator) -> void:
	var corner: Vector2 = _corner()
	var steps: Vector2i = Vector2i((_span() / COAST_ROCK_STEP).floor())
	for row: int in range(steps.y):
		for column: int in range(steps.x):
			var spot: Vector2 = corner + (Vector2(float(column), float(row))
					+ Vector2(rolls.randf(), rolls.randf())) * COAST_ROCK_STEP
			var roll: float = rolls.randf()
			var height: float = _height_at(spot)
			if height < SEA_LEVEL - 1.5 or height > SEA_LEVEL + 2.0:
				continue
			var fall: Vector2 = _downhill(spot)
			if fall.length() < COAST_STEEP:
				continue
			var region: float = _region_at(spot)
			var kind: int = Crop.SEA_CLIFF if roll < 0.4 else Crop.COAST_ROCKS
			var radius: float = lerpf(4.0, 8.0, roll)
			if not _lava_near(spot, radius + 3.0).is_empty():
				continue
			spots.append(Vector4(spot.x, spot.y, atan2(fall.x, fall.y), float(kind)))
			shapes.append(Vector4(radius, radius * 1.2, _pale_at(spot) if region < 0.8 else 0.0,
					radius * 0.3))
	pass

# Limestone faces along the rocky sides of the coast, outside the desert: one every few metres
# where the ground falls steeply to the sea, turned to face it and as tall as the drop there, so
# the coast stands as broken rock the way the Amalfi coast does rather than as one smooth slope.
func _stand_sea_cliffs(spots: PackedVector4Array, shapes: PackedVector4Array,
		rolls: RandomNumberGenerator) -> void:
	var corner: Vector2 = _corner()
	var steps: Vector2i = Vector2i((_span() / SEA_CLIFF_STEP).floor())
	var kinds: Array[int] = [Crop.CLIFF_LONG, Crop.CLIFF_SHORT, Crop.FACE_WIDE, Crop.FACE_TALL]
	for row: int in range(steps.y):
		for column: int in range(steps.x):
			var spot: Vector2 = corner + (Vector2(float(column), float(row))
					+ Vector2(rolls.randf(), rolls.randf())) * SEA_CLIFF_STEP
			var roll: float = rolls.randf()
			var height: float = _height_at(spot)
			var drop: float = height - SEA_LEVEL
			if drop < 2.0 or drop > 26.0 or _region_at(spot) > 0.8:
				continue
			var fall: Vector2 = _downhill(spot)
			if fall.length() < COAST_STEEP or _read_field(_trail_gap, spot) < 12.0 \
					or _read_field(_river_gap, spot) < 20.0:
				continue
			var kind: int = kinds[mini(floori(roll * float(kinds.size())), kinds.size() - 1)]
			var radius: float = lerpf(5.0, 9.0, roll)
			var tall: float = maxf(drop * 0.9, radius)
			if not _lava_near(spot, radius + 3.0).is_empty():
				continue
			spots.append(Vector4(spot.x, spot.y, atan2(fall.x, fall.y) + (roll - 0.5) * 0.6,
					float(kind)))
			shapes.append(Vector4(radius, tall, _pale_at(spot), tall * 0.2))
	pass

# Whether the rock standing at a spot outside the desert is the pale limestone (1), or the dark
# stone of the volcano (0), which the rock's shader blackens into basalt.
func _pale_at(spot: Vector2) -> float:
	return 0.0 if _volcanic(_screen(spot)) > 0.5 else 1.0

# Whether a spot lies inside a pool's shore.
func _in_a_pool(spot: Vector2) -> bool:
	for index: int in range(_pools.size()):
		var pool: Vector4 = _pools[index]
		if spot.distance_to(Vector2(pool.x, pool.y)) < _pool_reach[index] \
				and _pool_inside(spot, index) > 0.0:
			return true
	return false

# Which way the finished ground falls at a spot, as its slope in metres a metre, on the map.
func _downhill(spot: Vector2) -> Vector2:
	var step: float = 2.0
	return -Vector2(_height_at(spot + Vector2(step, 0.0)) - _height_at(spot - Vector2(step, 0.0)),
			_height_at(spot + Vector2(0.0, step)) - _height_at(spot - Vector2(0.0, step))) \
			/ (step * 2.0)

# -------------------------------------------------------------------------------------------------

# Writes the heights, the ground map, every river's course and the outcrops.
func _write(crops: Array) -> void:
	var relief: Image = Image.create_from_data(COLUMNS, ROWS, false, Image.FORMAT_RF,
			_heights.to_byte_array())
	relief.convert(Image.FORMAT_RH)
	var error: Error = relief.save_exr(ProjectSettings.globalize_path(HEIGHT_PATH), true)
	print("heights written to %s: %s" % [HEIGHT_PATH, error_string(error)])
	var map: Image = Image.create_from_data(COLUMNS, ROWS, false, Image.FORMAT_RGBA8, _ground)
	error = map.save_png(ProjectSettings.globalize_path(GROUND_PATH))
	print("ground map written to %s: %s" % [GROUND_PATH, error_string(error)])
	for index: int in range(_courses.size()):
		_write_river(index)
	var layout: OutcropLayout = OutcropLayout.new()
	layout.spots = crops[0]
	layout.shapes = crops[1]
	error = ResourceSaver.save(layout, OUTCROPS_PATH)
	print("%d outcrops written to %s: %s" % [layout.spots.size(), OUTCROPS_PATH,
			error_string(error)])
	pass

# Writes one river's course along the surface of its water, from its spring to a little past its
# mouth, for a River node to lay its water along: a point every few steps, and one every step
# where the water falls faster than `COURSE_DROP` between them (down a beach to the sea), so the
# curve through them never stands the water over its banks; each at the lowest the water stands
# from it to the next, so the curve, which eases from one to the next, never stands over the water
# the bed was dug under.
func _write_river(index: int) -> void:
	var course: PackedVector3Array = _courses[index]
	var last: float = _mouths[index] + RIVER_PAST_COAST
	var kept: PackedInt32Array = PackedInt32Array()
	var levels: PackedFloat32Array = PackedFloat32Array()
	var walked: float = 0.0
	var written: float = INF
	for step: int in range(course.size()):
		if step > 0:
			walked += Vector2(course[step].x, course[step].y).distance_to(
					Vector2(course[step - 1].x, course[step - 1].y))
		if walked > last:
			break
		var level: float = _river_surface(index, walked)
		levels.append(level)
		var falling: bool = written - level > COURSE_DROP
		if step % 4 == 0 or step == course.size() - 1 or falling:
			kept.append(step)
			written = level
	var points: PackedVector3Array = PackedVector3Array()
	for place: int in range(kept.size()):
		var step: int = kept[place]
		var until: int = kept[place + 1] if place + 1 < kept.size() else step
		var lowest: float = levels[step]
		for between: int in range(step, until + 1):
			lowest = minf(lowest, levels[between])
		var middle: Vector2 = _world(Vector2(course[step].x, course[step].y))
		points.append(Vector3(middle.x, lowest, middle.y))
	var curve: Curve3D = Curve3D.new()
	for step: int in range(points.size()):
		var handle: Vector3 = (points[mini(step + 1, points.size() - 1)]
				- points[maxi(step - 1, 0)]) / 6.0
		handle.y = 0.0
		curve.add_point(points[step], -handle, handle)
	var error: Error = ResourceSaver.save(curve, RIVER_PATHS[index])
	print("river %d written to %s, %d points, its mouth %.0f m along: %s" % [index,
			RIVER_PATHS[index], points.size(), _mouths[index], error_string(error)])
	pass

# Writes the lava map over the volcano (`_lava_area()`, a texel a metre): how much of a texel is
# lava (red), how much of its glow reaches it (green), how volcanic the ground is (blue) and how
# hot the lava runs there (alpha); and the layout the LavaField lights and stirs it by: the lakes,
# a glow every `LAVA_LIGHT_STEP` down each flow, the vents and the mouths.
func _write_lava() -> void:
	var area: Rect2 = _lava_area()
	_lava_map.resize(LAVA_MAP_SIDE * LAVA_MAP_SIDE * 4)
	for row: int in range(LAVA_MAP_SIDE):
		for column: int in range(LAVA_MAP_SIDE):
			var spot: Vector2 = area.position + Vector2(float(column), float(row)) \
					+ Vector2.ONE * 0.5
			var lava: float = 0.0
			var glow: float = 0.0
			var heat: float = 0.0
			for body: Vector3 in _lava_near(spot, LAVA_GLOW):
				var inside: float = 1.0 - smoothstep(-0.5, 0.25, body.x)
				lava = maxf(lava, inside)
				glow = maxf(glow, body.z * pow(1.0 - smoothstep(0.0, LAVA_GLOW, body.x), 2.0))
				if inside > 0.0:
					heat = maxf(heat, body.z)
			var index: int = (row * LAVA_MAP_SIDE + column) * 4
			_lava_map[index] = roundi(lava * 255.0)
			_lava_map[index + 1] = roundi(glow * 255.0)
			_lava_map[index + 2] = roundi(_volcanic(_screen(spot)) * 255.0)
			_lava_map[index + 3] = roundi(heat * 255.0)
	var map: Image = Image.create_from_data(LAVA_MAP_SIDE, LAVA_MAP_SIDE, false,
			Image.FORMAT_RGBA8, _lava_map)
	var error: Error = map.save_png(ProjectSettings.globalize_path(LAVA_PATH))
	print("lava map written to %s: %s" % [LAVA_PATH, error_string(error)])
	var layout: LavaLayout = LavaLayout.new()
	layout.area = area
	for lake: int in range(LAVA_LAKES.size()):
		var middle: Vector2 = _world(Vector2(LAVA_LAKES[lake].x, LAVA_LAKES[lake].y))
		layout.lakes.append(Vector4(middle.x, middle.y, LAVA_LAKES[lake].z, _lake_levels[lake]))
	for index: int in range(_lava_courses.size()):
		var course: PackedVector3Array = _lava_courses[index]
		var marks: PackedFloat32Array = _lava_marks[index]
		var vent: Vector2 = _world(Vector2(course[0].x, course[0].y))
		layout.vents.append(Vector3(vent.x, course[0].z, vent.y))
		var next: float = LAVA_LIGHT_STEP * 0.5
		for step: int in range(course.size()):
			if marks[step] < next:
				continue
			var spot: Vector2 = _world(Vector2(course[step].x, course[step].y))
			layout.glows.append(Vector4(spot.x, course[step].z, spot.y, lerpf(1.0, LAVA_COOLEST,
					clampf(marks[step] / LAVA_COOLING, 0.0, 1.0))))
			next += LAVA_LIGHT_STEP
	for mouth: Vector2 in _lava_mouths:
		layout.mouths.append(Vector3(mouth.x, SEA_LEVEL, mouth.y))
	error = ResourceSaver.save(layout, LAVA_LAYOUT_PATH)
	print("lava layout written to %s, %d lakes and %d glows, its lakes at %s: %s" % [
			LAVA_LAYOUT_PATH, layout.lakes.size(), layout.glows.size(), _lake_levels,
			error_string(error)])
	pass

# The lava map at a spot on the map, read at the nearest texel; nothing off it.
func _lava_at(spot: Vector2) -> Color:
	var texel: Vector2i = Vector2i((spot - _lava_area().position).floor())
	if _lava_map.is_empty() or texel.x < 0 or texel.y < 0 or texel.x >= LAVA_MAP_SIDE \
			or texel.y >= LAVA_MAP_SIDE:
		return Color(0.0, 0.0, 0.0, 0.0)
	var index: int = (texel.y * LAVA_MAP_SIDE + texel.x) * 4
	return Color8(_lava_map[index], _lava_map[index + 1], _lava_map[index + 2],
			_lava_map[index + 3])

# Imports the ground just written, bakes the moon's shadows over it (bake_moon_shade.tscn, which
# reads the ground the world itself loads) and imports those, each as a copy of the engine.
func _bake_moon_shade() -> void:
	var project: String = ProjectSettings.globalize_path("res://")
	var output: Array = []
	OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--import"], output)
	OS.execute(OS.get_executable_path(), ["--headless", "--path", project,
			"res://world/terrain/bake_moon_shade.tscn"], output)
	OS.execute(OS.get_executable_path(), ["--headless", "--path", project, "--import"], output)
	for said: Variant in output:
		for line: String in str(said).split("\n"):
			if line.begins_with("moon shade"):
				print(line)
	pass

# Prints where each pool lies and how high its water stands, and the middle of every basin.
func _print_layout() -> void:
	for index: int in range(_pools.size()):
		var pool: Vector4 = _pools[index]
		print("pool %d at (%.1f, %.1f), size (%.1f, %.1f), water at %.2f m" % [index + 1, pool.x,
				pool.y, _pool_bounds[index].x * 2.0, _pool_bounds[index].y * 2.0,
				_pool_levels[index]])
	for basin: Vector3 in _basins:
		var middle: Vector2 = _world(Vector2(basin.x, basin.y))
		print("basin at (%.1f, %.1f), %.0f m across, floor at %.2f m" % [middle.x, middle.y,
				basin.z * 2.0, _height_at(middle)])
	pass

# Writes the map's aerial sheet: a shaded picture of the ground from above, north up,
# `SHEET_SPAN` metres across round the map's middle (WorldMap's `span` and `sheet_middle`).
func _write_sheet() -> void:
	var picture: Image = Image.create(SHEET_SIDE, SHEET_SIDE, false, Image.FORMAT_RGB8)
	var metres: float = SHEET_SPAN / float(SHEET_SIDE)
	var first: Vector2 = MIDDLE - Vector2.ONE * SHEET_SPAN * 0.5
	for row: int in range(SHEET_SIDE):
		for column: int in range(SHEET_SIDE):
			var spot: Vector2 = first + (Vector2(float(column), float(row)) + Vector2.ONE * 0.5) \
					* metres
			picture.set_pixel(column, row, _seen_from_above(spot))
	var error: Error = picture.save_png(ProjectSettings.globalize_path(SHEET_PATH))
	print("map sheet written to %s: %s" % [SHEET_PATH, error_string(error)])
	pass

# How a spot of the finished world looks from above on the map: the sea darkening with depth, a
# river or a pool, lava, or the ground's colour (white sand, grey rock, grass and soil, black ash
# reddened round the lava) lit from the north-west.
func _seen_from_above(spot: Vector2) -> Color:
	var height: float = _height_at(spot)
	if height < SEA_LEVEL:
		return Color(0.1, 0.25, 0.4).lerp(Color(0.02, 0.05, 0.12),
				clampf((SEA_LEVEL - height) / 10.0, 0.0, 1.0))
	if _read_field(_river_gap, spot) < RIVER_HALVES.min() or _in_a_pool(spot):
		return SHEET_WATER
	var lava: Color = _lava_at(spot)
	if lava.r > 0.5:
		return SHEET_LAVA
	var light: Vector3 = Vector3(-0.5, 0.7, -0.5).normalized()
	var fall: Vector2 = _downhill(spot)
	var facing: Vector3 = Vector3(fall.x, 1.0, fall.y).normalized()
	var shade: float = clampf(facing.dot(light), 0.0, 1.0) * 0.8 + 0.2
	var place: Vector2i = Vector2i(((spot - _corner()) / PIXEL).round()).clamp(Vector2i.ZERO,
			Vector2i(COLUMNS - 1, ROWS - 1))
	var index: int = (place.y * COLUMNS + place.x) * 4
	var rock: float = float(_ground[index]) / 255.0
	var life: float = float(_ground[index + 2]) / 255.0
	var region: float = float(_ground[index + 3]) / 255.0
	var tint: Color = Color(0.92, 0.9, 0.86).lerp(Color(0.5, 0.46, 0.52),
			1.0 - region if region > 0.5 else 1.0)
	if region < 0.5:
		tint = Color(0.5, 0.46, 0.52).lerp(Color(0.8, 0.76, 0.62), 1.0 - region * 2.0)
	tint = tint.lerp(Color(0.25, 0.45, 0.2), smoothstep(0.5, 0.8, life))
	tint = tint.lerp(Color(0.55, 0.45, 0.38), smoothstep(0.2, 0.35, life)
			* (1.0 - smoothstep(0.5, 0.7, life)))
	tint = tint.lerp(Color(0.35, 0.3, 0.38) if region > 0.25 else Color(0.85, 0.85, 0.82), rock)
	tint = tint.lerp(SHEET_ASH.lerp(SHEET_LAVA, lava.g * 0.5), lava.b)
	return tint * shade
