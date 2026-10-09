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
# The dunes do not stop where the ground goes flat (Roberto, October 2026: they vanished at the
# title's words): from `DUNES_WIDEN` on they stand further and further apart, so that each is
# still seen over several rows of the screen however far it lies (`FAR_BAND` of the eye's
# height at the horizon itself), and where they are too far to be raised they are painted into
# the sand instead (`title_sand.gdshader`), fainter and fainter up to the horizon. The ground
# hands the shader what it needs with every point: its place among the dunes (`_wave()`), which
# also shapes the raised ones, and how much of a painted dune shows there (`_painted()`).
#
# The night's chart is drawn into the set, on a plate that stands in it (`Orbit`,
# `title_chart.gdshader`; Roberto, October 2026: a circle laid over the picture did not really
# encompass the moons, which stand in perspective, and there was to be more of it in the sky).
# It faces the eye from far off the way the moons lie: the chart's circle through the four tips
# of the two, and a wider one of another design round both. The title says in what inks it is
# drawn (`ink_orbit()`). Nothing is drawn on the sand: a circle laid round the menu there, in the
# same hand, he had taken away.
#
# Its light is its own. The moons hang in the sky (`Moon`, sky only), while a key light from
# low behind the eye lights the scene alone (`Key`), casting no shadow (none ever runs under the
# title's menu): every slip face turned to it stands white, every back falls into the sky's
# cool shade, and the brink between them is a clean line. The sky is black with a breath of
# purple in it. Everything is placed by where it falls on the screen (`frame()`): the horizon
# at its share of the height, the moons at their place; the title lays its words, its menu and
# what it draws over the set against what the set reports (`horizon_y()`, `moons_middle()`).
# The dunes are placeholders.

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
const DUNES_WIDEN: float = 192.0
const PAINTED_FROM: float = 256.0
const FAR_BAND: float = 0.01
const FAR_WHOLE: float = 0.08
const FAR_GONE: float = 0.008
const FAR_UNEVEN: float = 0.5
const FAR_SWELL: float = 0.5
const NOISE_SEED: int = 11
const ORBIT_FAR: float = 40000.0
const ORBIT_OUTER: float = 1.3
const PLATE_ROOM: float = 1.125
const NAMED_MOST: int = 8
const OPEN: float = deg_to_rad(20.0)
const OUTER_OPEN: float = deg_to_rad(8.0)
const RING_SHARE: float = 0.04
const STAR_SHARE: float = 0.07

# -------------------------------------------------------------------------------------------------

@export var eye_high: float = 30.0
@export var horizon_share: float = 0.42
@export var moon_at: Vector2 = Vector2(0.76, 0.17)
@export var nebula_at: Vector2 = Vector2(0.06, 0.1)
@export var key_turn: float = -20.0
@export var key_rise: float = 10.0

# -------------------------------------------------------------------------------------------------

@onready var camera: Camera3D = %Camera
@onready var moon: DirectionalLight3D = %Moon
@onready var key: DirectionalLight3D = %Key
@onready var ground: MeshInstance3D = %Ground
@onready var sky: WorldEnvironment = %Sky
@onready var orbit: MeshInstance3D = %Orbit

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
	var night: ShaderMaterial = sky.environment.sky.sky_material as ShaderMaterial
	night.set_shader_parameter(&"wash_focus", camera.project_ray_normal(screen * nebula_at))
	moon.global_basis = Basis.looking_at(-up_there, Vector3.UP)
	key.global_basis = Basis.from_euler(Vector3(-deg_to_rad(key_rise), deg_to_rad(key_turn),
			0.0))
	var paint: ShaderMaterial = ground.material_override as ShaderMaterial
	var glow: Color = sky.environment.ambient_light_color.srgb_to_linear() \
			* sky.environment.ambient_light_energy
	paint.set_shader_parameter(&"ambient", Vector3(glow.r, glow.g, glow.b))
	paint.set_shader_parameter(&"exposure", sky.environment.tonemap_exposure)
	paint.set_shader_parameter(&"brink", 1.0 - SLIP_SHARE)
	_hang_orbit()
	if not _laid:
		_raise_ground()
	pass

# Draws the circles round the moons in the inks of the sky's ground: their lines in one, the
# stars in the wider one's breaks in another, each as strong as the interface would show it on
# that sky (`linear_share()`), the lines so many pixels thick.
func ink_orbit(line: Color, mark: Color, thick: float) -> void:
	var night: ShaderMaterial = sky.environment.sky.sky_material as ShaderMaterial
	var tint: Variant = night.get_shader_parameter(&"deep_tint")
	var on: Color = tint as Color if tint is Color else Color.BLACK
	var paint: ShaderMaterial = orbit.material_override as ShaderMaterial
	paint.set_shader_parameter(&"ink", Color(line, 1.0))
	paint.set_shader_parameter(&"strength", TitleStage.linear_share(line, on))
	paint.set_shader_parameter(&"mark_strength", TitleStage.linear_share(mark, on))
	paint.set_shader_parameter(&"thick", thick)
	pass

# Stands a star of the sky's own at each point of the screen named, so bright (1 is as bright
# as a star of the field comes): the stars a constellation drawn over the set joins are then
# the sky's, lit and glowing as every other, and not marks on an empty sky (Roberto, October
# 2026). At most `NAMED_MOST`, the sky's shader keeping room for no more.
func light_stars(points: PackedVector2Array, lights: PackedFloat32Array) -> void:
	var named: PackedVector4Array = []
	named.resize(NAMED_MOST)
	var count: int = mini(points.size(), NAMED_MOST)
	for index: int in range(count):
		var way: Vector3 = camera.project_ray_normal(points[index])
		named[index] = Vector4(way.x, way.y, way.z, lights[index])
	var night: ShaderMaterial = sky.environment.sky.sky_material as ShaderMaterial
	night.set_shader_parameter(&"named_stars", named)
	night.set_shader_parameter(&"named_count", count)
	pass

# How high the sand stands at a point of the set: dune after dune, a little aslant the view
# (`DUNE_TURN`), every crest wandering (`_wave()`) and every dune a little taller or lower than
# the next (over `STATURE_SPAN`), sinking into the flat from `DUNES_FADE` and gone by
# `DUNES_GONE`; flat everywhere beyond, where the dunes are painted.
func ground_at(x: float, z: float) -> float:
	var rise: float = 1.0 - smoothstep(DUNES_FADE, DUNES_GONE, Vector2(x, z).length())
	if rise <= 0.0:
		return 0.0
	var stature: float = 0.75 + 0.25 * _wander().get_noise_2d(x / STATURE_SPAN + 40.0,
			z / STATURE_SPAN)
	return DUNE_HIGH * rise * stature * _profile(_wave(x, z))

# Where the horizon falls on the screen, in pixels from the top: the line the sand is drawn up
# to, its far edge, which stands a little under where a sand without end would meet the sky.
func horizon_y() -> float:
	return camera.unproject_position(Walker.flat(_gaze).normalized() * FAR_REACH).y

# Where the middle between the twin moons falls on the screen.
func moons_middle() -> Vector2:
	return camera.unproject_position(camera.global_position + moon.global_basis.z * FAR_REACH)

# How far from the way the moons lie the four tips of the two stand, as the tangent of the
# angle between: the moons' own measure in the sky (`moon_size`, `moon_apart`), each tip where
# the chart draws its own moons' (SkyChart.moon_round(), Widgets.crescent_tip()).
func tips_reach() -> float:
	var paint: ShaderMaterial = sky.environment.sky.sky_material as ShaderMaterial
	var size: float = float(paint.get_shader_parameter(&"moon_size"))
	var apart: float = float(paint.get_shader_parameter(&"moon_apart"))
	var tip: Vector2 = Widgets.crescent_tip()
	return Vector2(apart * 0.5 + tip.x * size, tip.y * size).length()

# How much of an ink to mix in for it to show as the interface would show it on a ground, in a
# picture mixed in linear light: the interface mixes its own in the screen's, where the same
# share of a pale ink is far fainter on the dark and of a dark one far stronger on the white.
static func linear_share(ink: Color, on: Color) -> float:
	var bare: float = on.srgb_to_linear().get_luminance()
	var whole: float = Color(ink, 1.0).srgb_to_linear().get_luminance()
	var shown: float = on.lerp(Color(ink, 1.0), ink.a).srgb_to_linear().get_luminance()
	return ink.a if is_equal_approx(whole, bare) \
			else clampf((shown - bare) / (whole - bare), 0.0, 1.0)

# =================================================================================================
# HOOKS
# =================================================================================================

# Carries the sky's clock on, so its washes drift and its stars turn (GameEnvironment).
func _process(delta: float) -> void:
	GameEnvironment.turn_sky_clock(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Hangs the circles round the moons: a plate facing the eye from `ORBIT_FAR` off the way the
# moons lie, level with the two of them, its first circle through their four tips and its
# second `ORBIT_OUTER` as wide, with room round that for the stars in its breaks.
func _hang_orbit() -> void:
	var toward: Vector3 = moon.global_basis.z
	var across: Vector3 = toward.cross(Vector3.UP).normalized()
	var side: float = tips_reach() * ORBIT_OUTER * PLATE_ROOM * ORBIT_FAR * 2.0
	orbit.global_transform = Transform3D(Basis(across * side, across.cross(toward) * side,
			-toward), camera.global_position + toward * ORBIT_FAR)
	var paint: ShaderMaterial = orbit.material_override as ShaderMaterial
	var inner: float = 1.0 / (ORBIT_OUTER * PLATE_ROOM)
	paint.set_shader_parameter(&"inner", inner)
	paint.set_shader_parameter(&"outer", 1.0 / PLATE_ROOM)
	paint.set_shader_parameter(&"open", OPEN)
	paint.set_shader_parameter(&"ring", inner * RING_SHARE)
	paint.set_shader_parameter(&"outer_open", OUTER_OPEN)
	paint.set_shader_parameter(&"star", inner * STAR_SHARE)
	paint.set_shader_parameter(&"waist", Widgets.STAR_WAIST)
	pass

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

# A point's place among the dunes: less by one for every dune between it and the eye, its
# fraction how far through its own dune it lies toward the eye (`_profile()`). The dunes are
# counted across their crests, which run a little aslant the view (`DUNE_TURN`) and wander
# (`CREST_WANDER` over `WANDER_SPAN`, both growing with the dunes so a far crest wanders as
# much of its own width as a near one); the far ones, which are painted, are also set unevenly
# apart (`FAR_UNEVEN` of a dune either way), since even ones read as ruled lines.
func _wave(x: float, z: float) -> float:
	var ahead: float = maxf(x * sin(DUNE_TURN) - z * cos(DUNE_TURN), 0.0)
	var along: float = x * cos(DUNE_TURN) + z * sin(DUNE_TURN)
	var count: float = _dunes_to(ahead)
	var span: float = WANDER_SPAN * maxf(ahead / DUNES_WIDEN, 1.0)
	var bend: float = CREST_WANDER / DUNE_APART * _wander().get_noise_2d(along / span,
			-count * DUNE_APART / (WANDER_SPAN * 3.0))
	var uneven: float = FAR_UNEVEN * smoothstep(DUNES_WIDEN, DUNES_WIDEN * 2.0, ahead) \
			* _wander().get_noise_2d(count * 0.3 + 20.0, along / span * 0.5)
	return bend + uneven - count

# How many dunes lie between the eye's foot and a line so far ahead of it: `DUNE_APART` apart
# as far as `DUNES_WIDEN`, and from there each wider than the last by what keeps it in sight,
# a dune at a distance `far` being `far * (far * FAR_BAND / eye_high + even)` across (the first
# part is what a dune must span to be seen over `FAR_BAND` of the eye's height, the second
# joins the two reckonings where they meet).
func _dunes_to(ahead: float) -> float:
	if ahead <= DUNES_WIDEN:
		return ahead / DUNE_APART
	var slow: float = FAR_BAND / eye_high
	var even: float = DUNE_APART / DUNES_WIDEN - slow * DUNES_WIDEN
	return DUNES_WIDEN / DUNE_APART + (log(ahead / (slow * ahead + even))
			- log(DUNES_WIDEN / (slow * DUNES_WIDEN + even))) / even

# How much of a painted dune shows at a point of the flat, given its place among the dunes:
# none where the dunes still stand (as far as `PAINTED_FROM`: a painted fold on a raised back
# darkens it to a line), the whole of it where they have just sunk into the flat, and less and
# less from there to the horizon (from `FAR_WHOLE` of the eye's height under it down to
# `FAR_GONE`), where the sand is left plain for the sky to meet; and along its length a dune
# swells and thins (`FAR_SWELL`), as the raised ones stand taller and lower.
func _painted(x: float, z: float, wave: float) -> float:
	var far: float = Vector2(x, z).length()
	var under: float = eye_high / maxf(far, 1.0)
	var along: float = x * cos(DUNE_TURN) + z * sin(DUNE_TURN)
	var swell: float = 1.0 - FAR_SWELL * (0.5 + 0.5 * _wander().get_noise_2d(
			along / maxf(far, 1.0) * 2.0 + 90.0, wave * 0.8))
	return smoothstep(PAINTED_FROM, DUNES_GONE, far) * swell \
			* clampf((under - FAR_GONE) / (FAR_WHOLE - FAR_GONE), 0.0, 1.0)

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
# run, and carrying its place among the dunes and how much of a painted one shows there for the
# sand's shader. The last row runs straight across the view and not round the eye, so the sand's
# far edge is one level line from side to side of the screen, which `horizon_y()` reports
# exactly.
func _raise_ground() -> void:
	_laid = true
	var points: PackedVector3Array = PackedVector3Array()
	points.resize(ROWS * COLUMNS)
	var dunes: PackedVector2Array = PackedVector2Array()
	dunes.resize(ROWS * COLUMNS)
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
			var wave: float = _wave(x, z)
			dunes[row * COLUMNS + column] = Vector2(wave, _painted(x, z, wave))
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
	arrays[Mesh.ARRAY_TEX_UV] = dunes
	arrays[Mesh.ARRAY_INDEX] = corners
	var made: ArrayMesh = ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ground.mesh = made
	pass
