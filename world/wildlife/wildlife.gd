class_name Wildlife
extends Node3D

# The small life of the world round the party, kept stocked while they walk: flocks wheeling
# overhead (bats over the forest and the mountains, birds over the sands), schools of fish
# circling in any water deep enough to hold them, frogs croaking at the edge of the rivers and
# pools, and fireflies drifting and blinking over the green of the forest and the mountains, a
# soft glow the bloom catches. Every creature is stocked a little way off in a spot that suits it
# (Flock, School, Frog) and let go once it is left well behind or has fled. Placeholders all: the
# fish and the frogs Quaternius's models (assets/models/wildlife), the flyers silhouettes built in
# code, for Roberto's own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FROG: PackedScene = preload("res://assets/models/wildlife/frog.glb")
const FISH: Array[PackedScene] = [preload("res://assets/models/wildlife/fish_a.glb"),
		preload("res://assets/models/wildlife/fish_b.glb"),
		preload("res://assets/models/wildlife/fish_c.glb")]
const STOCK_EVERY: float = 0.5
const SEED: int = 4079
const SCHOOL_TRIES: int = 2
const FROG_TRIES: int = 3
const FLOCKS_MOST: int = 2
const FLOCK_FROM: float = 25.0
const FLOCK_TO: float = 50.0
const FLOCK_GONE: float = 120.0
const FLOCK_HIGH: float = 9.0
const BAT_TINT: Color = Color(0.14, 0.12, 0.17)
const GULL_TINT: Color = Color(0.78, 0.78, 0.84)
const SCHOOLS_MOST: int = 3
const SCHOOL_FROM: float = 8.0
const SCHOOL_TO: float = 40.0
const SCHOOL_GONE: float = 70.0
const SCHOOL_DEPTH: float = 0.9
const FROGS_MOST: int = 5
const FROG_FROM: float = 8.0
const FROG_TO: float = 32.0
const FROG_GONE: float = 50.0
const FROG_REACH: float = 1.5
const BANK_STEP: float = 0.5
const BANK_STEPS: int = 12
const BANK_RISE: float = 0.05
const FIREFLIES: int = 160
const FIREFLY_FIELD: Vector3 = Vector3(26.0, 2.5, 26.0)
const FIREFLY_GLOW: Color = Color(0.78, 1.0, 0.45)
const GREEN_UNDER: float = 0.75

# -------------------------------------------------------------------------------------------------

@export var terrain: Terrain = null

var subject: Node3D = null
var rolls: RandomNumberGenerator = RandomNumberGenerator.new()

var _flocks: Array[Flock] = []
var _schools: Array[School] = []
var _frogs: Array[Frog] = []
var _fireflies: GPUParticles3D = null
var _clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Takes the body the wildlife is kept round.
func follow(one: Node3D) -> void:
	subject = one
	_clock = 0.0
	pass

# How many of each kind are about now: flocks, schools and frogs.
func census() -> Vector3i:
	return Vector3i(_flocks.size(), _schools.size(), _frogs.size())

# =================================================================================================
# HOOKS
# =================================================================================================

# Seeds its randomness, so a walk replays alike, and readies the fireflies.
func _ready() -> void:
	rolls.seed = SEED
	_fireflies = _make_fireflies()
	add_child(_fireflies)
	pass

# Keeps the fireflies over the subject where the land is green, and every little while lets go of
# what is left behind or has fled and stocks what is missing.
func _process(delta: float) -> void:
	if subject == null or not is_instance_valid(subject):
		return
	var at: Vector3 = subject.global_position
	_fireflies.global_position = at + Vector3.UP * FIREFLY_FIELD.y * 0.5
	_fireflies.emitting = _green(at)
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = STOCK_EVERY
	_let_go(at)
	_stock(at)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lets go of every creature left well behind, and every school and frog that has fled.
func _let_go(at: Vector3) -> void:
	for flock: Flock in _flocks.duplicate():
		if Walker.flat(flock.global_position - at).length() > FLOCK_GONE:
			_flocks.erase(flock)
			flock.queue_free()
	for school: School in _schools.duplicate():
		if school.done or Walker.flat(school.global_position - at).length() > SCHOOL_GONE:
			_schools.erase(school)
			school.queue_free()
	for frog: Frog in _frogs.duplicate():
		if frog.done or Walker.flat(frog.global_position - at).length() > FROG_GONE:
			_frogs.erase(frog)
			frog.queue_free()
	pass

# Stocks one missing creature of each kind a step, where a spot a little way off suits it (a
# frog gets a few tries, as few spots are banks).
func _stock(at: Vector3) -> void:
	if _flocks.size() < FLOCKS_MOST:
		_add_flock(at)
	if _schools.size() < SCHOOLS_MOST:
		_add_school(at)
	for attempt: int in range(FROG_TRIES):
		if _frogs.size() < FROGS_MOST and _add_frog(at):
			break
	pass

# A flock a way off, bats where the land is green and birds over the sands, wheeling high.
func _add_flock(at: Vector3) -> void:
	var spot: Vector3 = at + _somewhere(FLOCK_FROM, FLOCK_TO)
	var flock: Flock = Flock.new()
	flock.name = "Flock%d" % rolls.randi()
	flock.terrain = terrain
	add_child(flock)
	flock.global_position = Vector3(spot.x, terrain.height_at(spot.x, spot.z), spot.z)
	if _green(spot):
		flock.gather(true, rolls.randi_range(3, 6), BAT_TINT, FLOCK_HIGH, rolls)
	else:
		flock.gather(false, rolls.randi_range(4, 8), GULL_TINT, FLOCK_HIGH * 1.4, rolls)
	_flocks.append(flock)
	pass

# A school where the water is deep enough, a little under its surface; none when no try finds one.
func _add_school(at: Vector3) -> void:
	for attempt: int in range(SCHOOL_TRIES):
		var spot: Vector3 = at + _somewhere(SCHOOL_FROM, SCHOOL_TO)
		var water: Vector2 = WaterBody.deepest_at(get_tree(), spot.x, spot.z)
		if water.y < SCHOOL_DEPTH:
			continue
		var school: School = School.new()
		school.name = "School%d" % rolls.randi()
		add_child(school)
		school.global_position = Vector3(spot.x, water.x - minf(water.y * 0.4, 0.25), spot.z)
		school.gather(FISH, rolls.randi_range(4, 8), 0.4, PI, rolls)
		_schools.append(school)
		return
	pass

# A frog on the bank of a water where the land is green, facing back into it: a spot in the
# water is found, then the nearest ground a step or two out from it that stands over the water's
# level (the terrain's own heights, cheap to ask, where a water's depth is not); none when the try
# finds none; whether it seated one.
func _add_frog(at: Vector3) -> bool:
	var spot: Vector3 = at + _somewhere(FROG_FROM, FROG_TO)
	var water: Vector2 = WaterBody.deepest_at(get_tree(), spot.x, spot.z)
	if not _green(spot) or water.y < 0.2:
		return false
	for turn: int in range(8):
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * float(turn) / 8.0)
		for step: int in range(1, BANK_STEPS + 1):
			var bank: Vector3 = spot + way * float(step) * BANK_STEP
			var ground: float = terrain.height_at(bank.x, bank.z)
			if ground < water.x + BANK_RISE:
				continue
			var pond: Vector3 = bank - way * FROG_REACH
			var frog: Frog = Frog.new()
			frog.name = "Frog%d" % rolls.randi()
			add_child(frog)
			frog.sit(Vector3(bank.x, ground, bank.z), Vector3(pond.x, water.x, pond.z), FROG, 0.22,
					PI)
			_frogs.append(frog)
			return true
	return false

# An offset on the level a random way round, between two distances.
func _somewhere(least: float, most: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, rolls.randf_range(0.0, TAU)) \
			* rolls.randf_range(least, most)

# Whether the land at a spot is green: the forest, the mountains, anything but the sands.
func _green(at: Vector3) -> bool:
	return terrain != null and terrain.region_at(at.x, at.z) < GREEN_UNDER

# The fireflies: small motes of light drifting slowly in a field round the subject, each fading in,
# blinking and fading out again, lit bright enough for the bloom to halo them.
func _make_fireflies() -> GPUParticles3D:
	var motes: GPUParticles3D = GPUParticles3D.new()
	motes.name = "Fireflies"
	motes.amount = maxi(roundi(float(FIREFLIES) * Settings.draw_reach() * Settings.draw_reach()),
			1)
	motes.lifetime = 7.0
	motes.preprocess = 7.0
	motes.local_coords = false
	motes.visibility_aabb = AABB(-FIREFLY_FIELD, FIREFLY_FIELD * 2.0)
	var motion: ParticleProcessMaterial = ParticleProcessMaterial.new()
	motion.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	motion.emission_box_extents = FIREFLY_FIELD
	motion.gravity = Vector3.ZERO
	motion.direction = Vector3.UP
	motion.spread = 180.0
	motion.initial_velocity_min = 0.05
	motion.initial_velocity_max = 0.3
	motion.turbulence_enabled = true
	motion.turbulence_noise_strength = 0.6
	motion.turbulence_noise_scale = 3.0
	var blink: Gradient = Gradient.new()
	blink.offsets = PackedFloat32Array([0.0, 0.15, 0.3, 0.45, 0.6, 0.8, 1.0])
	blink.colors = PackedColorArray([Color(FIREFLY_GLOW, 0.0), Color(FIREFLY_GLOW, 1.0),
			Color(FIREFLY_GLOW, 0.2), Color(FIREFLY_GLOW, 1.0), Color(FIREFLY_GLOW, 0.1),
			Color(FIREFLY_GLOW, 0.9), Color(FIREFLY_GLOW, 0.0)])
	var ramp: GradientTexture1D = GradientTexture1D.new()
	ramp.gradient = blink
	motion.color_ramp = ramp
	motes.process_material = motion
	var mote: QuadMesh = QuadMesh.new()
	mote.size = Vector2.ONE * 0.16
	var soft: Gradient = Gradient.new()
	soft.offsets = PackedFloat32Array([0.0, 0.18, 1.0])
	soft.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.55),
			Color(1.0, 1.0, 1.0, 0.0)])
	var dot: GradientTexture2D = GradientTexture2D.new()
	dot.gradient = soft
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 32
	dot.height = 32
	var glow: StandardMaterial3D = StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.vertex_color_use_as_albedo = true
	glow.albedo_texture = dot
	glow.albedo_color = Color(1.6, 1.6, 1.6)
	glow.disable_receive_shadows = true
	mote.material = glow
	motes.draw_pass_1 = mote
	return motes
