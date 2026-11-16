class_name Walker
extends CharacterBody3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TURN_RATE: float = 12.0
const STIR: float = 0.25
const TURN_FROM: float = 0.75
const FALL: float = 24.0
const STAIRS_LIFT: float = 0.3
const STAIRS_DROP: float = 0.6
const SNAP: float = 0.5
const STRIDE: float = 2.0
const FOOT_REACH: float = 24.0
const FOOT_DROP: float = 1.5
const FOOT_SIZE: float = 3.0
const FOOT_LIFT: float = 0.5
const FLOOR_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.GROUND
const GROUP: StringName = &"walkers"
const HURT_SAFE: float = 0.5
const LOUD_WALK: float = 6.0
const LOUD_RUN: float = 12.0
const LOUD_BURST: float = 18.0
const WADE_SLOW: float = 0.55
const WADE_HEARD: float = 0.08
const SWIM_FROM: float = 1.45
const WET_FROM: float = 0.03
const WET_SPLASH: float = 0.2
const WET_WHOLE: float = 2.4
const DRY_TIME: float = 45.0
const SWIM_UNTIL: float = 1.3
const SWIM_PACE: float = 0.55
const FLOAT_DEPTH: float = 0.4
const FLOAT_GRIP: float = 4.0
const FLOAT_RATE: float = 4.0
const LOOK_AHEAD: float = 0.75
const AIR_GRIP: float = 0.35
const AIR_DRAG: float = 8.0
const GROUND_DRAG: float = 32.0
const OVER_PACE: float = 1.0
const RUN_SCALE: float = 1.5
const LAND_HEARD: float = 3.0
const HISS_QUIET: float = -18.0
const WALL_WAYS: int = 8
const WALL_LIFT: float = 0.9
const WALL_BODY: float = 0.4
const WALL_STEEP: float = 0.3
const WALL_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.BARRIERS | PhysicsLayers.GROUND
const LEDGE_REACH: float = 0.6
const LEDGE_LEAST: float = 0.3
const LEDGE_MOST: float = 1.25
const LEDGE_IN: float = 0.45
const LEDGE_FLAT: float = 0.7
const CLIMB_FROM: float = 0.2
const CLIMB_SLOW: float = 0.6
const DESCENT_SLOW: float = 0.8
const GLANCE_STEP: float = 0.25
const GLANCE_REACH: float = 10.0
const MOUNT_PACE: float = 1.25
const TRAVEL_PACE: float = 2.25
const MOUNT_STEER: float = 2.0
const MOUNT_SURGE: float = 12.0
const MOUNT_REIN: float = 16.0
const MOUNT_TURN: float = 4.0

signal hurt(walker: Walker, hit: HitBox)
signal fell(walker: Walker)
signal mended(walker: Walker)
signal landed(walker: Walker, speed: float)

# -------------------------------------------------------------------------------------------------

@export var ground: StringName = &"sand"
@export var wade_limit: float = INF

# -------------------------------------------------------------------------------------------------

var heading: Vector3 = Vector3.FORWARD
var swimming: bool = false
var sliding: bool = false
var airborne: bool = false
var running: bool = false
var grade: float = 0.0
var water: Vector2 = Vector2(-INF, -INF)
var steed: Beast = null
var guise: Shape = null
var mount_kept: Beast = null
var shape_kept: Shape = null
var indoors: bool = false
var travel_mode: bool = false

var record: Character = null
var weapon: Weapon = null
var skills: Array[StringName] = []
var sword: SwordSkill = SwordSkill.new()
var down: bool = false
var blow_from: Vector3 = Vector3.ZERO
var input: MotionInput = MotionInput.new()
var air_dashed: bool = false
var air_jumped: bool = false
var wall_ran: bool = false
var wall_kicks: int = 0
var run_left: float = 0.0
var combo_step: int = 0
var pace_share: float = 1.0
var slide_spent: bool = false
var slide_window: float = 0.0
var quarry: Node3D = null

@onready var machine: StateMachine = %Machine
@onready var actions: StateMachine = %Actions
@onready var stamina: Stamina = %Stamina
@onready var hit_box: HitBox = %Hit
@onready var hurt_box: HurtBox = %Hurt
@onready var spell_book: SpellBook = get_node_or_null(^"%Spells") as SpellBook

var _tread: float = 0.0
var _treads: int = 0
var _foot: AudioStreamPlayer3D = null
var _falling: float = 0.0
var _chain_left: float = 0.0
var _safe_left: float = 0.0
var _slide: MotionSlide = null
var _swim: MotionState = null
var _moves: AudioStreamPlayer3D = null
var _hiss: AudioStreamPlayer3D = null
var _glance_clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the walker knows a skill of the tree, by its key: a way of moving it opens, a
# change to its swings. Only one dressed as the leader ever knows any.
func knows(skill: StringName) -> bool:
	return skills.has(skill)

# Takes what the skills of the tree give the walker: the ones it knows, and what they change
# about its swings.
func learn(known: Array[StringName], swings: SwordSkill) -> void:
	skills = known
	sword = swings if swings != null else SwordSkill.new()
	pass

# Says what this walker has to cross the world with: the
# mount a rider rides, which it starts on (but indoors, where it is kept outside for later), and
# the shape one with Shift may take, which it starts out of. With neither it walks. Told the same
# again, it stays as it is: whoever got down from their mount, or took their shape, is not put
# back by the trail re-forming after a fight.
func ways(mount: Beast, shape: Shape) -> void:
	if mount == mount_kept and shape == shape_kept:
		return
	mount_kept = mount
	shape_kept = shape
	take_shape(null)
	saddle(null if indoors or travel_mode else mount)
	pass

# Puts the walker on a mount, or back on its feet with none. Mounted it goes faster and jumps
# higher, but is steered like a horse: it comes round in an arc, gathers its pace and gives it up
# over a moment. It dashes the way it faces and jumps again in the air, as on foot, and never
# slides.
func saddle(kind: Beast) -> void:
	steed = kind
	_steady()
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.ride(kind)
	pass

# Climbs down from the mount over a time (Avatar.alight()), keeping it as theirs to get back on
# later, and hands the mount over to whoever keeps it meanwhile; null when not riding.
func alight(time: float) -> Creature:
	if steed == null:
		return null
	steed = null
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	return shown.alight(time) if shown != null else null

# Climbs onto a mount standing beside them over a time (Avatar.board()).
func board(horse: Creature, time: float) -> void:
	if horse == null:
		return
	steed = horse.beast
	_steady()
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.board(horse, time)
	pass

# Whether the walker is on a mount.
func riding() -> bool:
	return steed != null

# Changes the walker into a beast's shape, or back into its own with none: faster on land, and
# as fast in the water as out of it.
func take_shape(worn: Shape) -> void:
	guise = worn
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.shift(worn.beast if worn != null else null)
	pass

# Whether the walker wears a beast's shape.
func shaped() -> bool:
	return guise != null

# The gait multiplier for spectral travel horses, ordinary mounts or beast shapes.
func gait() -> float:
	if travel_mode and riding():
		return TRAVEL_PACE
	if riding() and not swimming:
		return MOUNT_PACE
	return guise.pace_scale if guise != null else 1.0

# A direction with its height dropped, for reasoning on the ground plane.
static func flat(way: Vector3) -> Vector3:
	return Vector3(way.x, 0.0, way.z)

# Takes one physics tick asked for a velocity on the level, with a grip. The walker reads the
# water it stands in, refills its stamina, hands the tick to its machine, whose state under way
# decides its velocity (walking, a jump, a dash, a slide, a swim, a mount's gait:
# `world/motion/states/`), moves, and then turns, lays footfalls and tells its body how it
# moves. Deep enough water takes it out of whatever it was doing into a swim, unless what it
# is doing keeps it over the water (flight, a run over it). It never walks
# into water deeper than its `wade_limit`.
func move(want: Vector3, grip: float, delta: float) -> void:
	water = WaterBody.deepest_at(get_tree(), global_position.x, global_position.z)
	stamina.refill(delta)
	if not input.held_crouch:
		slide_spent = false
	run_left = maxf(run_left - delta, 0.0)
	_safe_left = maxf(_safe_left - delta, 0.0)
	slide_window = maxf(slide_window - delta, 0.0)
	_chain_left = maxf(_chain_left - delta, 0.0)
	if _chain_left <= 0.0:
		combo_step = 0
	input.want = _held_back(Walker.flat(want))
	input.grip = grip
	input.held_jump_for = input.held_jump_for + delta if input.held_jump and airborne else 0.0
	grade = grade_along(Walker.flat(velocity) if Walker.flat(velocity).length() > STIR
			else input.want)
	if not swimming and not down and water.y > SWIM_FROM and _swim != null \
			and water.x - global_position.y > SWIM_FROM \
			and not (legs() != null and legs().over_water()):
		machine.change_state(_swim, true)
	actions.physics(delta)
	machine.physics(delta)
	_falling = maxf(-velocity.y, 0.0)
	move_and_slide()
	if airborne and not swimming and is_on_floor() and velocity.y <= 0.0:
		_touch_down()
	_turn(delta)
	_pace(delta)
	_soak(delta)
	_hush_slide()
	_show_motion()
	pass

# Presses an action for the walker (`MotionInput.JUMP`, `DASH`, `CROUCH`, `ATTACK`), a dash
# along a way:
# the state under way takes it this tick or a later one, while the press is fresh.
func press(action: StringName, way: Vector3 = Vector3.ZERO) -> void:
	if action == MotionInput.DASH:
		input.way = Walker.flat(way)
	input.buffer.record(action)
	pass

# Jumps now if the state under way lets it (off the ground, off a wall, or once more in the air
# for a charge); whether it did. A press that is not taken is dropped.
func jump() -> bool:
	return _command(MotionInput.JUMP)

# Dashes now along a way (the way it faces, given none, and always on a mount), on the ground or
# once in the air, for a charge of stamina; never while swimming or sliding. Whether it did.
func dash(way: Vector3) -> bool:
	input.way = Walker.flat(way)
	return _command(MotionInput.DASH)

# Whether it is bursting along a dash right now.
func dashing() -> bool:
	return machine != null and machine.current_state is MotionDash

# Drops into a slide now along the way it is going, if it goes fast enough or downhill; whether
# it did.
func slide() -> bool:
	return _command(MotionInput.CROUCH)

# How long the slide under way has lasted.
func slide_age() -> float:
	var slid: MotionSlide = legs() as MotionSlide
	return slid.age if sliding and slid != null else 0.0

# Makes the walker run on for a time, as it does out of a dash or a slide.
func run_for(time: float) -> void:
	run_left = maxf(run_left, time)
	pass

# Keeps the combo's count for a time: an attack pressed within it goes on from the next swing
# rather than from the first. None forgets the count at once.
func keep_chain(time: float) -> void:
	_chain_left = time
	if time <= 0.0:
		combo_step = 0
	pass

# Puts the walker out of reach of blows for a time: the first moment of a dash, the moment
# after a blow has landed.
func safe_for(time: float) -> void:
	_safe_left = maxf(_safe_left, time)
	pass

# A blow found the walker's hurt box. One with a Character behind it loses the blow's damage in
# Life (the Character's own, kept between fights), flashes, sounds and says so (`hurt`); with
# Life left it reels (ActionStagger; but not out of a swing, from a blow lighter than a
# skill of the tree lets it shrug off) and is out of reach of blows a moment; with none it falls
# (MotionDown) and says so (`fell`). Nothing lands on one already down or out of reach.
func take_blow(hit: HitBox) -> void:
	if down or record == null or _safe_left > 0.0:
		return
	record.life_lost = mini(record.life_lost + hit.damage, record.vitals().life)
	blow_from = hit.origin()
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.flash(Color.WHITE)
	AudioManager.play_sound(&"hit")
	hurt.emit(self, hit)
	if record.life_left() > 0:
		safe_for(HURT_SAFE)
		if not (hit.damage <= sword.poise and actions.current_state is ActionAttack):
			actions.change_state(actions.find(&"Stagger"), true)
		return
	actions.change_state(actions.find(&"Ready"), true)
	machine.change_state(machine.find(&"Down"), true)
	fell.emit(self)
	pass

# Gives the walker's Character back some Life, and says so for whoever shows it.
func mend(amount: int) -> void:
	if record == null or amount <= 0 or down:
		return
	record.mend(amount)
	mended.emit(self)
	pass

# Gets a fallen walker up again, with a little Life if it has none.
func rise() -> void:
	if not down:
		return
	if record != null:
		record.life_lost = mini(record.life_lost, record.vitals().life - 1)
	machine.change_state(legs().standing(), true)
	pass

# How far off the walker can be heard as it moves now, in metres: not at all standing still,
# crouching or down; near at a walk, further at a run, and furthest in a burst (a dash, a
# slide, a jump), in the air or swinging. It is what a band listens for.
func loudness() -> float:
	var state: MotionState = legs()
	if down or state == null or state is MotionCrouch:
		return 0.0
	if actions.current_state is ActionAttack or airborne or state.bursts():
		return LOUD_BURST
	var pace: float = Walker.flat(velocity).length()
	if pace < STIR:
		return 0.0
	return LOUD_RUN if running else LOUD_WALK

# Is told a blow is coming at it from somewhere, landing in so long: nothing to a walker that
# is steered by a player; a companion may answer it (Follower).
func sense_blow(_from: Node3D, _lands_in: float) -> void:
	pass

# The state the walker's legs are in: the way it moves.
func legs() -> MotionState:
	return machine.current_state as MotionState

# Whether what the walker is doing holds its legs, so that they take no press: a swing until
# its blow has landed.
func committed() -> bool:
	var doing: ActionState = actions.current_state as ActionState if actions != null else null
	return doing != null and doing.holds_legs()

# The level way from the walker to what it is locked on, or nothing with no lock.
func quarry_way() -> Vector3:
	if quarry == null or not is_instance_valid(quarry):
		return Vector3.ZERO
	var toward: Vector3 = Walker.flat(quarry.global_position - global_position)
	return toward.normalized() if toward.length() > 0.01 else Vector3.ZERO

# Leaves the ground, by a jump, a kick or a fall: the walker is in the air until it touches
# down again, and is no longer held to the floor it left. Being in the air is the walker's own
# to know (`airborne`), set here and unset as it lands after it has moved, so no state has to
# be the one under way at the moment of landing for the landing to be taken.
func take_off() -> void:
	airborne = true
	floor_snap_length = 0.0
	pass

# Gives back what a walker may do once in the air, as it lands or takes to the water.
func restore_air_moves() -> void:
	air_dashed = false
	air_jumped = false
	wall_ran = false
	wall_kicks = 0
	pass

# The way a wall within a reach of the walker faces, the nearest of them, or nothing: what it
# already leans on, else what a ring of rays from its middle finds standing steep enough to be
# a wall (a building, a cliff, a trunk).
func wall_near(reach: float) -> Vector3:
	if is_on_wall():
		return get_wall_normal()
	var from: Vector3 = global_position + Vector3.UP * WALL_LIFT
	var nearest: float = INF
	var found: Vector3 = Vector3.ZERO
	for index: int in range(WALL_WAYS):
		var turn: float = TAU * float(index) / float(WALL_WAYS)
		var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(), from,
				from + Vector3(cos(turn), 0.0, sin(turn)) * (reach + WALL_BODY), WALL_MASK,
				get_rid())
		if hit == null or absf(hit.get_normal().y) > WALL_STEEP:
			continue
		var gap: float = from.distance_to(hit.get_position())
		if gap < nearest:
			nearest = gap
			found = hit.get_normal()
	return found

# Whether it stands on built stone (the Tower's stairs, its stepped base, its floors) rather than
# on the ground: what lies just under its feet is in the group `stone`. Rayed for, not read off
# what it touched last step, since a walker standing still touches nothing.
func on_stairs() -> bool:
	if not is_on_floor():
		return false
	var from: Vector3 = global_position + Vector3.UP * STAIRS_LIFT
	var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(), from,
			from + Vector3.DOWN * (STAIRS_LIFT + STAIRS_DROP), FLOOR_MASK, get_rid())
	var found: Node = hit.get_collider() as Node if hit != null else null
	return found != null and found.is_in_group(TowerBuilding.STONE)

# Ends a slide, getting up again.
func stop_sliding() -> void:
	var slid: MotionSlide = legs() as MotionSlide
	if sliding and slid != null:
		machine.change_state(slid.standing(), true)
	pass

# A wanted pace as the ground and what the walker is doing let it be walked: the deeper the
# water the slower it wades, a steep climb or descent slows it (but never stairs, walked at full
# pace), and a swing keeps only its share of it (`pace_share`).
func paced(want: Vector3) -> Vector3:
	var held: Vector3 = want * pace_share
	if water.y > 0.0:
		return held * lerpf(1.0, WADE_SLOW, clampf(water.y / SWIM_FROM, 0.0, 1.0))
	if absf(grade) <= CLIMB_FROM or on_stairs():
		return held
	return held * lerpf(1.0, CLIMB_SLOW, smoothstep(CLIMB_FROM, 0.7, grade)) \
			* lerpf(1.0, DESCENT_SLOW, smoothstep(CLIMB_FROM, 0.7, -grade))

# How fast a walker meant to be on its feet falls this tick: not at all with the floor under it.
func drop_on_ground(delta: float) -> float:
	return 0.0 if is_on_floor() else velocity.y - FALL * delta

# How fast it was coming down as it last moved, which is how hard it lands.
func fall_speed() -> float:
	return _falling

# How steeply the ground rises along a way on the level, as rise over run, below zero falling;
# nothing off the ground or with no way.
func grade_along(way: Vector3) -> float:
	if not is_on_floor() or way.length() < 0.001:
		return 0.0
	var normal: Vector3 = get_floor_normal()
	return -Walker.flat(normal).dot(way.normalized()) / maxf(normal.y, 0.2)

# A mounted walker's way along the ground this step: it cannot turn on the spot, so its way comes
# round toward where it is asked to go at `MOUNT_STEER`, and its pace gathers at `MOUNT_SURGE`
# and is given up at `MOUNT_REIN`, never at once.
func reined(pace: Vector3, delta: float) -> Vector3:
	var now: Vector3 = Walker.flat(velocity)
	var way: Vector3 = now.normalized() if now.length() > STIR else heading
	var asked: float = pace.length()
	if asked > 0.01:
		var turn: float = lerp_angle(atan2(way.x, way.z), atan2(pace.x, pace.z),
				minf(MOUNT_STEER * rein() * delta, 1.0))
		way = Vector3(sin(turn), 0.0, cos(turn))
	var gain: float = (MOUNT_SURGE if asked > now.length() else MOUNT_REIN) * rein()
	return way * move_toward(now.length(), asked, gain * delta)

# How much more readily than the leader's this walker's mount answers the rein: as readily, for
# anyone but a follower, who has a place to keep.
func rein() -> float:
	return 1.0

# Plays one of the moves' own sounds (a jump, a landing, a dash) in 3D where the walker is.
func play_move_sound(key: StringName) -> void:
	var stream: AudioStream = AudioManager.get_sound(key)
	if stream == null:
		return
	if _moves == null:
		_moves = _sound_player("Moves")
	_moves.stream = stream
	_moves.play()
	pass

# Sets the sand hissing under a slide, for as long as it lasts.
func start_hiss() -> void:
	var hiss: AudioStream = AudioManager.get_sound(&"slide")
	if hiss == null:
		return
	if _hiss == null:
		_hiss = _sound_player("Hiss")
	_hiss.stream = hiss
	_hiss.play()
	pass

# The top of a ledge just ahead of the walker that it could climb onto, or nothing (a point
# that is not finite): a wall within `LEDGE_REACH` the way it faces, whose top lies between
# `LEDGE_LEAST` and `LEDGE_MOST` over its feet, flat enough to stand on, with room for its body.
func ledge_ahead() -> Vector3:
	var world: World3D = get_world_3d()
	var chest: Vector3 = global_position + Vector3.UP * WALL_LIFT
	var wall: PhysicsIntersectRayResult3D = SpaceQuery.ray(world, chest,
			chest + heading * (WALL_BODY + LEDGE_REACH), WALL_MASK, get_rid())
	if wall == null or absf(wall.get_normal().y) > WALL_STEEP:
		return Vector3.INF
	var past: Vector3 = wall.get_position() - Walker.flat(wall.get_normal()).normalized() \
			* LEDGE_IN
	var over: Vector3 = Vector3(past.x, global_position.y + LEDGE_MOST, past.z)
	var top: PhysicsIntersectRayResult3D = SpaceQuery.ray(world, over,
			over + Vector3.DOWN * (LEDGE_MOST - LEDGE_LEAST), WALL_MASK, get_rid())
	if top == null or top.get_normal().y < LEDGE_FLAT:
		return Vector3.INF
	var spot: Vector3 = top.get_position()
	var feet: CollisionShape3D = get_node(^"Feet") as CollisionShape3D
	if SpaceQuery.overlaps(world, feet.shape, Transform3D(Basis.IDENTITY, spot + feet.position
			+ Vector3.UP * 0.1), PhysicsLayers.WORLD | PhysicsLayers.BARRIERS, get_rid()):
		return Vector3.INF
	return spot

# Leaves a ring of light under the walker's feet, as it jumps again in the air.
func show_ring() -> void:
	JumpRing.leave(get_parent(), global_position)
	pass

# Has the body play a move's own one-off clip as the move begins; none plays nothing.
func show_clip(called: StringName) -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null and not called.is_empty():
		shown.play_motion(called)
	pass

# Has the upper body play an action's clip over a time, or over and over until it is let go,
# the legs keeping their own.
func show_action(called: StringName, over: float, looping: bool = false) -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null and not called.is_empty():
		shown.play_action(called, over, looping)
	pass

# Lets the upper body go back to what the whole body plays.
func stop_action() -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.stop_action()
	pass

# Puts a weapon in the walker's hand, or leaves it empty with none.
func arm(with: Weapon) -> void:
	weapon = with
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.hold(with.model if with != null else null, with.size if with != null else 1.0,
				with.turn if with != null else Vector3.ZERO)
	pass

# Lays the body down as it falls, or stands it up again.
func show_fall(fallen: bool) -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown == null:
		return
	if fallen:
		shown.stop_action()
		shown.topple(Foe.FALL_TIME)
	else:
		shown.get_up(Foe.SETTLE_TIME)
	pass

# Has the body spring into its jump.
func show_leap() -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.leap()
	pass

# Lays the body along the water, or stands it up again.
func show_swimming(on: bool) -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.set_swimming(on)
	pass

# Tells a swimming body where the surface stands, so it keeps its shoulders over it.
func float_body() -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.surface = water.x
	pass

# The ground material underfoot, rayed for below the walker, falling back to the export; water
# once the walker is wading deep enough to splash. On the terrain it is whatever the ground map
# says lies there (Terrain.footing_at()): sand, stone or grass.
func footing() -> StringName:
	if water.y > WADE_HEARD:
		return &"water"
	var from: Vector3 = global_position + Vector3.UP * FOOT_LIFT
	var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(get_world_3d(), from,
			from + Vector3.DOWN * FOOT_DROP, SpaceQuery.EVERYTHING, get_rid())
	var found: Node = hit.get_collider() as Node if hit != null else null
	var land: Terrain = found.get_parent() as Terrain if found != null else null
	if land != null:
		return land.footing_at(global_position.x, global_position.z)
	if found != null:
		for kind: StringName in AudioManager.GROUNDS:
			if found.is_in_group(kind):
				return kind
	return ground

# Points the walker along a direction at once, without easing.
func face(way: Vector3) -> void:
	var level: Vector3 = Walker.flat(way)
	if level.length() < 0.001:
		return
	heading = level.normalized()
	rotation.y = atan2(-heading.x, -heading.z)
	pass

# Turns the walker toward a direction by no more than an angle, in radians: how a spell held
# from the hand is turned, slowly (ActionCast).
func turn_toward(way: Vector3, most: float) -> void:
	var level: Vector3 = Walker.flat(way)
	if level.length() < 0.001:
		return
	var now: float = atan2(-heading.x, -heading.z)
	var step: float = clampf(angle_difference(now, atan2(-level.x, -level.z)), -most, most)
	face(Vector3.FORWARD.rotated(Vector3.UP, now + step))
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Every so often turns the head toward the nearest thing of interest close by — a Nightmare, a
# relic, someone to talk to (Avatar.INTERESTS) — or lets it settle when there is none.
func _process(delta: float) -> void:
	_glance_clock -= delta
	if _glance_clock > 0.0:
		return
	_glance_clock = GLANCE_STEP
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown != null:
		shown.look_toward(_interest(shown))
	pass

# Sets the floor snap so walking down a slope does not leave the ground, keeps the pace the same
# up a slope as down it, and joins the walkers the water ripples round.
func _ready() -> void:
	floor_snap_length = SNAP
	floor_constant_speed = true
	add_to_group(GROUP)
	machine.setup(self)
	actions.setup(self)
	hurt_box.damaged.connect(take_blow)
	_slide = machine.find(&"Slide") as MotionSlide
	_swim = machine.find(&"Swim") as MotionState
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Counts distance walked and lays a footfall every stride; a slide or a dash lays none, since
# nobody is stepping.
func _pace(delta: float) -> void:
	if not is_on_floor() or sliding or dashing():
		_tread = 0.0
		return
	_tread += Walker.flat(velocity).length() * delta
	if _tread < STRIDE:
		return
	_tread = 0.0
	_footfall()
	pass

# Plays the next footfall for the ground underfoot, in 3D where the walker stands.
func _footfall() -> void:
	var stream: AudioStream = AudioManager.get_footstep(footing(), _treads)
	_treads += 1
	if stream == null:
		return
	if _foot == null:
		_foot = _sound_player("Foot")
	_foot.stream = stream
	_foot.pitch_scale = 0.94 + 0.04 * float(posmod(_treads, 3))
	_foot.play()
	pass

# Keeps the slide's hiss as loud as the slide is fast, and lets it go once the slide ends.
func _hush_slide() -> void:
	if _hiss == null or not _hiss.playing:
		return
	if not sliding or airborne:
		_hiss.stop()
		return
	var slid: MotionSlide = legs() as MotionSlide
	if slid != null:
		_hiss.volume_db = lerpf(HISS_QUIET, 0.0, clampf(slid.speed / slid.most, 0.0, 1.0))
	pass

# A 3D voice on the walker for its steps and moves, made the first time one is needed.
func _sound_player(called: String) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = AudioStreamPlayer3D.new()
	voice.name = called
	voice.bus = AudioManager.SOUND_BUS
	voice.unit_size = FOOT_SIZE
	voice.max_distance = FOOT_REACH
	add_child(voice)
	return voice

# Where the nearest thing of interest within `GLANCE_REACH` is looked at, INF for nothing near;
# what is hidden, a boulder a pack lies as for one, draws no look.
func _interest(shown: Avatar) -> Vector3:
	var best: Vector3 = Vector3.INF
	var nearest: float = GLANCE_REACH
	for node: Node in get_tree().get_nodes_in_group(Avatar.INTERESTS):
		var spot: Node3D = node as Node3D
		if spot == null or spot == shown or not spot.is_visible_in_tree():
			continue
		var gap: float = spot.global_position.distance_to(global_position)
		if gap < nearest:
			nearest = gap
			best = spot.call(&"gaze_point") if spot.has_method(&"gaze_point") \
					else spot.global_position + Vector3.UP * Avatar.INTEREST_HEIGHT
	return best

# Tells the body how it moves, as the state under way shows it, so it plays the clip for it.
func _show_motion() -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	var state: MotionState = machine.current_state as MotionState
	if shown == null or swimming or state == null:
		return
	shown.set_motion(state.shown(), grade)
	pass

# Touches down: on its feet and held to the ground again, heard if it came down hard, and what
# it may do once in the air its own once more.
func _touch_down() -> void:
	airborne = false
	floor_snap_length = SNAP
	restore_air_moves()
	if _falling > LAND_HEARD:
		play_move_sound(&"land")
		landed.emit(self, _falling)
	pass

# Presses an action now: the state under way takes it, or it is dropped; whether it was taken.
func _command(action: StringName) -> bool:
	var before: MotionState = machine.current_state as MotionState
	if before == null:
		return false
	input.buffer.record(action)
	machine.change_state(before.answer(), true)
	input.buffer.clear(action)
	return machine.current_state != before

# Brings a walker out of a slide or a dash on the ground, as it gets on a mount.
func _steady() -> void:
	if machine == null or machine.current_state == null:
		return
	var state: MotionState = machine.current_state as MotionState
	if sliding or (state is MotionDash and not airborne):
		machine.change_state(state.standing(), true)
	pass

# Wets the body as high as the water reaches it (all of it while swimming, a splash over the
# waterline while wading), and lets it dry out over `DRY_TIME` once it is back on land.
func _soak(delta: float) -> void:
	var shown: Avatar = get_node_or_null(^"%Body") as Avatar
	if shown == null:
		return
	var line: float = shown.wet_line
	var amount: float = shown.wetness
	if water.y > WET_FROM:
		line = maxf(line, WET_WHOLE if swimming else water.y + WET_SPLASH)
		amount = 1.0
	elif amount > 0.0:
		amount = maxf(amount - delta / DRY_TIME, 0.0)
		line = line if amount > 0.0 else 0.0
	else:
		return
	shown.set_wet(line, amount)
	pass

# A wanted walk, stopped short where it would carry the walker into water deeper than it goes.
func _held_back(want: Vector3) -> Vector3:
	if wade_limit == INF or want.length_squared() < 0.0001:
		return want
	var ahead: Vector3 = global_position + want.normalized() * LOOK_AHEAD
	var there: float = WaterBody.deepest_at(get_tree(), ahead.x, ahead.z).y
	if there > wade_limit and there > water.y:
		return Vector3.ZERO
	return want

# Eases the walker around to face what it is locked on, while the way it moves squares up to
# it (standing, walking); otherwise eases the walker around to face the way it is actually
# moving, once it moves at something like a walk (`TURN_FROM`): never round to a shove from
# the crowd or a shuffle into place, which turn every way in a moment and would set it
# twitching. While what the walker does turns it itself (ActionState.steers()), nothing else.
func _turn(delta: float) -> void:
	var doing: ActionState = actions.current_state as ActionState if actions != null else null
	if doing != null and doing.steers():
		return
	var toward: Vector3 = quarry_way()
	var state: MotionState = legs()
	if toward != Vector3.ZERO and state != null and state.squares_up():
		heading = toward
		rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z),
				minf(TURN_RATE * delta, 1.0))
		return
	var motion: Vector3 = Walker.flat(velocity)
	if motion.length() < TURN_FROM:
		return
	heading = motion.normalized()
	var goal: float = atan2(-heading.x, -heading.z)
	var rate: float = MOUNT_TURN if riding() and not swimming else TURN_RATE
	rotation.y = lerp_angle(rotation.y, goal, minf(rate * delta, 1.0))
	pass
