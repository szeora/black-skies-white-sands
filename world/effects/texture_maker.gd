class_name EffectTextureMaker
extends SceneTree

# Bakes the two sheets every effect is drawn from, four grey pictures to a file, one a channel
# (texture packing), so an effect reads one sheet where it would have read four:
#
#   noise.png   tiling        R clouds · G cells · B streaks · A painted smoke
#   shapes.png  not tiling    R soft dot · G brush dab · B four-pointed star · A ring
#
# They are generated, as the interface's skin is, and are labelled placeholders: Roberto's own
# painted sheets replace them file for file, keeping what each channel holds. The smoke is the
# game's painted smoke (smoke.gdshaderinc: noise warped through itself), so an effect built
# from it reads as brushed. Run it after changing anything here, then import the project:
#
#   Godot --headless --path . --script res://world/effects/texture_maker.gd

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NOISE_PATH: String = "res://assets/textures/effects/noise.png"
const SHAPES_PATH: String = "res://assets/textures/effects/shapes.png"
const SIZE: int = 512
const STREAK_NARROW: int = 64
const CLOUD_GRAIN: float = 0.008
const CELL_GRAIN: float = 0.024
const STREAK_GRAIN: float = 0.016
const SMOKE_GRAIN: float = 0.006
const SMOKE_WARP: float = 48.0
const DAB_LONG: float = 1.5
const DAB_RAGGED: float = 0.4
const DAB_BRISTLES: float = 36.0
const STAR_THIN: float = 0.012
const RING_AT: float = 0.75
const RING_THIN: float = 0.07

# =================================================================================================
# HOOKS
# =================================================================================================

# Bakes both sheets and quits.
func _init() -> void:
	_save(_noise_sheet(), NOISE_PATH)
	_save(_shape_sheet(), SHAPES_PATH)
	quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Writes a sheet where the project keeps it, making its folder first.
func _save(sheet: Image, path: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	sheet.save_png(ProjectSettings.globalize_path(path))
	print("EffectTextureMaker wrote %s" % path)
	pass

# The tiling sheet: clouds, cells, streaks and painted smoke, one a channel.
func _noise_sheet() -> Image:
	var clouds: Image = _field(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, CLOUD_GRAIN, 4, 0.0, 11)
	var cells: Image = _field(FastNoiseLite.TYPE_CELLULAR, CELL_GRAIN, 1, 0.0, 23)
	var streaks: Image = _streaks()
	var smoke: Image = _field(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, SMOKE_GRAIN, 5, SMOKE_WARP, 37)
	var sheet: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for row: int in range(SIZE):
		for column: int in range(SIZE):
			sheet.set_pixel(column, row, Color(clouds.get_pixel(column, row).r,
					1.0 - cells.get_pixel(column, row).r, streaks.get_pixel(column, row).r,
					smoke.get_pixel(column, row).r))
	return sheet

# One tiling field of noise as a grey picture, stretched to use the whole range: a kind of
# noise, how fine, summed over how many octaves, warped through itself by so much.
func _field(kind: FastNoiseLite.NoiseType, grain: float, octaves: int, warp: float,
		seed_of: int, wide: int = SIZE) -> Image:
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.noise_type = kind
	noise.seed = seed_of
	noise.frequency = grain
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 \
			else FastNoiseLite.FRACTAL_NONE
	noise.fractal_octaves = octaves
	noise.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	noise.domain_warp_enabled = warp > 0.0
	noise.domain_warp_amplitude = warp
	noise.domain_warp_fractal_octaves = 3
	return noise.get_seamless_image(wide, SIZE, false, false, 0.25, true)

# Streaks along the sheet: a narrow field pulled out to the sheet's width, laid three times
# side by side first so that the pulling keeps its two ends meeting.
func _streaks() -> Image:
	var narrow: Image = _field(FastNoiseLite.TYPE_SIMPLEX_SMOOTH, STREAK_GRAIN, 3, 0.0, 53,
			STREAK_NARROW)
	var thrice: Image = Image.create(STREAK_NARROW * 3, SIZE, false, narrow.get_format())
	for copy: int in range(3):
		thrice.blit_rect(narrow, Rect2i(0, 0, STREAK_NARROW, SIZE),
				Vector2i(STREAK_NARROW * copy, 0))
	thrice.resize(SIZE * 3, SIZE, Image.INTERPOLATE_CUBIC)
	return thrice.get_region(Rect2i(SIZE, 0, SIZE, SIZE))

# The sheet of shapes: a soft dot, a brush's dab, a four-pointed star and a ring, one a
# channel, each fading to nothing before the sheet's edge.
func _shape_sheet() -> Image:
	var ragged: FastNoiseLite = FastNoiseLite.new()
	ragged.seed = 71
	ragged.frequency = 0.012
	var sheet: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for row: int in range(SIZE):
		for column: int in range(SIZE):
			var at: Vector2 = (Vector2(float(column), float(row)) + Vector2(0.5, 0.5)) \
					/ float(SIZE) * 2.0 - Vector2.ONE
			var away: float = at.length()
			var edge: float = 1.0 - smoothstep(0.85, 1.0, away)
			var rough: float = ragged.get_noise_2d(float(column), float(row))
			sheet.set_pixel(column, row, Color(exp(-away * away * 4.0) * edge,
					_dab(at, rough) * edge, _star(at) * edge,
					exp(-pow((away - RING_AT) / RING_THIN, 2.0))))
	return sheet

# A brush's dab at a point: longer than it is tall, its rim ragged, with the bristles' marks
# running along it.
func _dab(at: Vector2, rough: float) -> float:
	var reach: float = Vector2(at.x, at.y * DAB_LONG).length() + rough * DAB_RAGGED
	var body: float = 1.0 - smoothstep(0.5, 0.8, reach)
	var bristles: float = 0.75 + 0.25 * sin(at.y * DAB_BRISTLES + rough * 8.0)
	return clampf(body * bristles, 0.0, 1.0)

# A four-pointed star at a point: thin rays along both axes, as the night's bright stars have.
func _star(at: Vector2) -> float:
	var rays: float = STAR_THIN / (absf(at.x) * absf(at.y) + STAR_THIN)
	var fall: float = clampf(1.0 - at.length(), 0.0, 1.0)
	return clampf(rays * fall * fall, 0.0, 1.0)
