class_name TitleStage
extends Node3D

# The set the title stands before, after Deadlock's main menu, which shows its title in front of
# a backdrop built for it and never walked (Roberto, October 2026: the world itself showed the
# title badly, its horizon broken, its sky not black and its sand not white). Nothing stands in
# it: white sand under a black sky, the twin moons in it, and a horizon as straight as a rule,
# the dunes running evenly away from the eye and sinking into the flat long before the line
# where sand meets sky, which is the true horizon (the ground runs flat out to `FAR_REACH`).
# The dunes are drawn after a field of white gypsum dunes: every crest wanders a little and
# every dune stands a little taller or lower than its neighbours, each with a long back rising
# to a sharp brink and a steep slip face falling from it toward the eye.
#
# Its light is its own. The moons hang in the sky (`Moon`, sky only), while a key light from
# low behind the eye lights the scene alone (`Key`), casting no shadow (none ever runs under the
# title's menu): every slip face turned to it stands white, every back falls into the sky's
# cool shade, and the brink between them is a clean line. The sky is black with a breath of
# purple in it. Everything is placed by where it falls on the screen (`frame()`): the horizon
# at its share of the height, the moons at their place; the title lays its words, its menu and
# the lines it draws over the set against what the set reports (`horizon_y()`,
# `moons_middle()`, `orbit_round()`). The dunes are placeholders.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FAR_REACH: float = 60000.0
const ROWS: int = 420
const COLUMNS: int = 220
const SPREAD: float = deg_to_rad(64.0)
const STEEPEST: float = deg_to_rad(40.0)
const DUNE_HIGH: float = 3.0
const DUNE_APART: float = 26.0
const SLIP_SHARE: float = 0.22
const DUNE_TURN: float = deg_to_rad(10.0)
const CREST_WANDER: float = 9.0
const WANDER_SPAN: float = 70.0
const STATURE_SPAN: float = 110.0
const DUNES_FADE: float = 150.0
const DUNES_GONE: float = 360.0
const NOISE_SEED: int = 11

# -------------------------------------------------------------------------------------------------

@export var eye_high: float = 30.0
@export var horizon_share: float = 0.42
@export var moon_at: Vector2 = Vector2(0.76, 0.17)
@export var key_turn: float = -20.0
@export var key_rise: float = 10.0

# -------------------------------------------------------------------------------------------------

@onready var camera: Camera3D = %Camera
@onready var moon: DirectionalLight3D = %Moon
@onready var key: DirectionalLight3D = %Key
@onready var ground: MeshInstance3D = %Ground
@onready var sky: WorldEnvironment = %Sky

var _gaze: Vector3 = Vector3.FORWARD
var _laid: bool = false
var _noise: FastNoiseLite = null

# =================================================================================================
# METHODS
# =================================================================================================

# Places the set for a screen of a size: the eye, tilted so the horizon falls at its share of
# the height; the moons where they hang on the screen; the key light; and, once, the ground.
# The horizon is the sand's far edge, and the eye is tilted so that edge falls exactly between
# two rows of the window's pixels (the nearest to its share): an edge inside a row leaves that
# row half sand and half sky, a hairline of its own tone that shows wherever the title's flair
# has made both sides of it alike (Roberto saw it white at 2550 by 1438). Runs again whenever
# the window changes size.
func frame(screen: Vector2) -> void:
	var rows: float = maxf(float(get_window().size.y) * get_viewport().scaling_3d_scale, 1.0)
	var share: float = roundf(horizon_share * rows) / rows
	var tilt: float = atan(eye_high / FAR_REACH) \
			+ atan((1.0 - 2.0 * share) * tan(deg_to_rad(camera.fov) * 0.5))
	_gaze = Vector3(0.0, -sin(tilt), -cos(tilt))
	camera.global_position = Vector3(0.0, eye_high, 0.0)
	camera.look_at(camera.global_position + _gaze, Vector3.UP)
	camera.reset_physics_interpolation()
	var up_there: Vector3 = camera.project_ray_normal(screen * moon_at)
	moon.global_basis = Basis.looking_at(-up_there, Vector3.UP)
	key.global_basis = Basis.from_euler(Vector3(-deg_to_rad(key_rise), deg_to_rad(key_turn),
			0.0))
	if not _laid:
		_raise_ground()
	pass

# How high the sand stands at a point of the set: dune after dune, a little aslant the view
# (`DUNE_TURN`), every crest wandering (`CREST_WANDER` over `WANDER_SPAN`) and every dune a
# little taller or lower than the next (over `STATURE_SPAN`), sinking into the flat from
# `DUNES_FADE` and gone by `DUNES_GONE`; flat everywhere beyond.
func ground_at(x: float, z: float) -> float:
	var rise: float = 1.0 - smoothstep(DUNES_FADE, DUNES_GONE, Vector2(x, z).length())
	if rise <= 0.0:
		return 0.0
	var toward: float = z * cos(DUNE_TURN) - x * sin(DUNE_TURN)
	var along: float = x * cos(DUNE_TURN) + z * sin(DUNE_TURN)
	var bend: float = CREST_WANDER * _wander().get_noise_2d(along / WANDER_SPAN,
			toward / (WANDER_SPAN * 3.0))
	var stature: float = 0.75 + 0.25 * _wander().get_noise_2d(x / STATURE_SPAN + 40.0,
			z / STATURE_SPAN)
	return DUNE_HIGH * rise * stature * _profile((toward + bend) / DUNE_APART)

# Where the horizon falls on the screen, in pixels from the top: the line the sand is drawn up
# to, its far edge, which stands a little under where a sand without end would meet the sky.
func horizon_y() -> float:
	return camera.unproject_position(Walker.flat(_gaze).normalized() * FAR_REACH).y

# Where the middle between the twin moons falls on the screen.
func moons_middle() -> Vector2:
	return camera.unproject_position(camera.global_position + moon.global_basis.z * FAR_REACH)

# How far from the moons' middle a circle through all four of their tips runs, in pixels: the
# moons' own measure in the sky (`moon_size`, `moon_apart`) as the chart draws its own moons
# (SkyChart.moon_round(), Widgets.crescent_tip()).
func orbit_round() -> float:
	var paint: ShaderMaterial = sky.environment.sky.sky_material as ShaderMaterial
	var size: float = float(paint.get_shader_parameter(&"moon_size"))
	var apart: float = float(paint.get_shader_parameter(&"moon_apart"))
	var tip: Vector2 = Widgets.crescent_tip()
	var reach: float = size * Vector2(apart / size * 0.5 + tip.x, tip.y).length()
	var middle: Vector3 = moon.global_basis.z
	var aside: Vector3 = middle.cross(Vector3.UP).normalized()
	var edge: Vector3 = (middle * cos(reach) + aside * sin(reach)).normalized()
	return moons_middle().distance_to(camera.unproject_position(camera.global_position
			+ edge * FAR_REACH))

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The noise the crests wander by and the dunes grow by, always the same (`NOISE_SEED`).
func _wander() -> FastNoiseLite:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.seed = NOISE_SEED
		_noise.frequency = 1.0
		_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		_noise.fractal_octaves = 2
	return _noise

# The height of a dune, from 0 in its trough to 1 at its brink, a share of the way through it
# toward the eye: the long back rising evenly and rounding over toward the brink yet still
# climbing at it, so the brink stays sharp, then the slip face falling steeply from it and
# easing out at its foot (`SLIP_SHARE`).
func _profile(wave: float) -> float:
	var through: float = wave - floorf(wave)
	var brink: float = 1.0 - SLIP_SHARE
	if through < brink:
		var climb: float = through / brink
		return 0.5 * climb + 0.5 * climb * climb * (3.0 - 2.0 * climb)
	return pow(1.0 - (through - brink) / SLIP_SHARE, 1.3)

# Lays the ground as one fan of rows out from the eye, the rows spaced evenly in the angle they
# are seen at (so as close on the screen near the horizon as at the foot of it), the far ones
# flat to the horizon, each point at the sand's height there and turned as the points round it
# run. The last row runs straight across the view and not round the eye, so the sand's far edge
# is one level line from side to side of the screen, which `horizon_y()` reports exactly.
func _raise_ground() -> void:
	_laid = true
	var points: PackedVector3Array = PackedVector3Array()
	points.resize(ROWS * COLUMNS)
	var flattest: float = atan(eye_high / FAR_REACH)
	for row: int in range(ROWS):
		var seen: float = lerpf(STEEPEST, flattest, float(row) / float(ROWS - 1))
		var reach: float = eye_high / tan(seen)
		for column: int in range(COLUMNS):
			var turn: float = lerpf(-SPREAD, SPREAD, float(column) / float(COLUMNS - 1))
			var x: float = sin(turn) * reach
			var z: float = -cos(turn) * reach
			if row == ROWS - 1:
				x = tan(turn) * reach
				z = -reach
			points[row * COLUMNS + column] = Vector3(x, ground_at(x, z), z)
	var normals: PackedVector3Array = PackedVector3Array()
	normals.resize(ROWS * COLUMNS)
	var corners: PackedInt32Array = PackedInt32Array()
	corners.resize((ROWS - 1) * (COLUMNS - 1) * 6)
	var at: int = 0
	for row: int in range(ROWS):
		for column: int in range(COLUMNS):
			var here: int = row * COLUMNS + column
			var across: Vector3 = points[row * COLUMNS + mini(column + 1, COLUMNS - 1)] \
					- points[row * COLUMNS + maxi(column - 1, 0)]
			var along: Vector3 = points[mini(row + 1, ROWS - 1) * COLUMNS + column] \
					- points[maxi(row - 1, 0) * COLUMNS + column]
			normals[here] = across.cross(along).normalized()
			if row == ROWS - 1 or column == COLUMNS - 1:
				continue
			for corner: int in [here, here + COLUMNS, here + 1, here + 1, here + COLUMNS,
					here + COLUMNS + 1]:
				corners[at] = corner
				at += 1
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = corners
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ground.mesh = made
	pass
