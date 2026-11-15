class_name MotionState
extends State

# One way a walker moves: standing, walking, a jump, a dash, a slide. Each is a node under the
# walker's Machine, decides the walker's velocity for the tick in `physics()` (the walker moves
# right after, so what is decided is felt the same tick), and returns the state to go on to. Every
# state knows its siblings by their node names, found once on the machine's roster: a machine
# without one of them simply never goes there. What a press leads to is decided in one place for
# all of them, the tables below, never in a ladder of each state's own. A state's own numbers are
# its exports, tuned on its node in `world/walker.tscn`; `cost` is what entering it takes from the
# walker's stamina, `clip` the one-off clip the body plays as it begins, `opener` the swing an
# attack pressed during it is (none: the combo's next), and `armed` whether an attack can be made
# out of it at all. A state a skill of the tree opens names that skill (`skill`), and no table goes
# to it until the walker knows it (`_open()`): a way of moving learnt is a node here, never a
# switch on the walker. These states are the walker's legs; what it does meanwhile is its other
# machine's (ActionState), and while that holds the legs no press is answered (`answer()`).
# A rider's mount bursts as the walker does on foot, on nodes of its own with a horse's numbers
# (`RideDash`, `RideAirJump`, `RideAirDash`, `RideDashJump`; Roberto, November 2026, after Elden
# Ring's spectral steed), and does nothing else a walker in the air or on its feet may do.
# A rider fights from the saddle (Roberto, November 2026): whatever state the legs are in, an
# attack made riding is the mount's sweep (`opener_now()`, `sweeps()`), and a spell takes
# longer to cast (`cast_share`, `cast_share_now()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var cost: float = 0.0
@export var clip: StringName = &""
@export var opener: AttackMove = null
@export var armed: bool = true
@export var skill: StringName = &""
@export var cast_share: float = 1.0

# -------------------------------------------------------------------------------------------------

var walker: Walker = null
var input: MotionInput = null

var idle: MotionState = null
var walk: MotionState = null
var run: MotionState = null
var jump: MotionState = null
var air_jump: MotionState = null
var dash_jump: MotionState = null
var fall: MotionState = null
var wall_kick: MotionWallKick = null
var dash: MotionState = null
var air_dash: MotionState = null
var slide: MotionSlide = null
var crouch: MotionState = null
var mantle: MotionMantle = null
var swim: MotionState = null
var ride: MotionState = null
var charge: MotionState = null
var blink: MotionState = null
var long_slide: MotionSlide = null
var fly: MotionFly = null
var slow_fall: MotionGlide = null
var slam: MotionState = null
var wall_run: MotionWallRun = null
var stride: MotionStride = null
var ride_dash: MotionState = null
var ride_air_jump: MotionState = null
var ride_air_dash: MotionState = null
var ride_dash_jump: MotionState = null

# =================================================================================================
# METHODS
# =================================================================================================

# What the state under way does with the presses waiting in the buffer, asked the moment one is
# made and again every tick; null to leave them waiting.
func react() -> State:
	return null

# What this state does with the presses waiting, unless what the walker is doing holds its
# legs: then they wait on, and are answered the moment it lets go.
func answer() -> State:
	return null if walker.committed() else react()

# Whether going into this state from another is a burst that ends what the upper body was
# doing in its recovery: a jump, a dash, a kick, a slide.
func bursts() -> bool:
	return false

# Whether a walker locked on a foe keeps facing it while this state lasts, whichever way it
# goes: standing and walking do, so that walking is circling the foe.
func squares_up() -> bool:
	return false

# How the body is shown moving while this state lasts.
func shown() -> Avatar.Motion:
	return Avatar.Motion.GROUND

# Whether a walker in this state is in the air.
func aerial() -> bool:
	return false

# Whether a walker in this state keeps over water deep enough to swim in, and so is not
# taken into a swim.
func over_water() -> bool:
	return false

# The slide a walker drops into now: the one that runs on while its Energy lasts, once it
# knows how, or the plain one.
func slide_now() -> MotionSlide:
	return long_slide if _open(long_slide) else slide

# The dash a walker on its feet bursts into now: its mount's, riding; else the one that strikes
# what it passes, once it knows how, or the plain one.
func dash_now() -> MotionState:
	if walker.riding():
		return ride_dash
	return charge if _open(charge) else dash

# The dash a walker in the air bursts into now: its mount's, riding; else the one no blow
# reaches, once it knows how, or the plain one.
func air_dash_now() -> MotionState:
	if walker.riding():
		return ride_air_dash
	return blink if _open(blink) else air_dash

# The jump a walker takes again in the air now: its mount's, riding, or its own.
func air_jump_now() -> MotionState:
	return ride_air_jump if walker.riding() else air_jump

# The jump a walker springs out of a dash with now: its mount's, riding, or its own.
func dash_jump_now() -> MotionState:
	return ride_dash_jump if walker.riding() else dash_jump

# The swing an attack pressed now is, out of this state: the mount's sweep, riding, to the
# side a foe is on; else this state's own opener, or none for the combo's next.
func opener_now() -> AttackMove:
	if walker.riding() and ride is MotionRide:
		return (ride as MotionRide).sweep()
	return opener

# Whether every swing out of this state now is the one it opens with, however it is pressed,
# and none of the combo's: a rider sweeps, and sweeps again.
func sweeps() -> bool:
	return walker.riding() and ride is MotionRide

# How many times longer a spell takes to cast out of this state now: the mount's own share,
# riding, or this state's.
func cast_share_now() -> float:
	return ride.cast_share if walker.riding() and ride != null else cast_share

# The state a walker on its feet belongs in right now: riding on a mount, running or walking
# where it is asked to go, standing otherwise.
func standing() -> MotionState:
	if walker.riding() and ride != null:
		return ride
	if input.want.length_squared() < 0.0001:
		return idle
	return run if walker.running and run != null else walk

# Whether the ground has gone from under the walker for long enough to call it a fall.
func is_falling() -> bool:
	return not walker.is_on_floor() and walker.velocity.y < -Walker.FALL * 0.25

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns the walker it moves, what the walker is asked, and its sibling states.
func init() -> void:
	walker = actor as Walker
	input = walker.input
	idle = machine.find(&"Idle") as MotionState
	walk = machine.find(&"Walk") as MotionState
	run = machine.find(&"Run") as MotionState
	jump = machine.find(&"Jump") as MotionState
	air_jump = machine.find(&"AirJump") as MotionState
	dash_jump = machine.find(&"DashJump") as MotionState
	fall = machine.find(&"Fall") as MotionState
	wall_kick = machine.find(&"WallKick") as MotionWallKick
	dash = machine.find(&"Dash") as MotionState
	air_dash = machine.find(&"AirDash") as MotionState
	slide = machine.find(&"Slide") as MotionSlide
	crouch = machine.find(&"Crouch") as MotionState
	mantle = machine.find(&"Mantle") as MotionMantle
	swim = machine.find(&"Swim") as MotionState
	ride = machine.find(&"Ride") as MotionState
	charge = machine.find(&"Charge") as MotionState
	blink = machine.find(&"Blink") as MotionState
	long_slide = machine.find(&"LongSlide") as MotionSlide
	fly = machine.find(&"Fly") as MotionFly
	slow_fall = machine.find(&"Glide") as MotionGlide
	slam = machine.find(&"Slam") as MotionState
	wall_run = machine.find(&"WallRun") as MotionWallRun
	stride = machine.find(&"Stride") as MotionStride
	ride_dash = machine.find(&"RideDash") as MotionState
	ride_air_jump = machine.find(&"RideAirJump") as MotionState
	ride_air_dash = machine.find(&"RideAirDash") as MotionState
	ride_dash_jump = machine.find(&"RideDashJump") as MotionState
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The presses a walker on its feet answers: a jump, free; a dash the way asked or faced, for
# its charge; and on crouch, free, a slide where the ground falls away under it as it goes (a
# slope or a stair, downwards) or in the moment after a dash or a climb over a ledge, on any
# ground, as in Deadlock (never again on a crouch still held from a slide that ended), or
# anywhere else a crouch, for as long as the key is held. One who knows how runs on over
# water it comes to at a run, for as long as its Energy lasts (MotionStride).
func ground_table() -> State:
	if _open(stride) and stride.can_begin():
		return stride
	if not walker.is_on_floor():
		return null
	if jump != null and input.buffer.consume(MotionInput.JUMP):
		return jump
	if input.buffer.has(MotionInput.DASH) and _pays_for(dash_now()):
		input.buffer.consume(MotionInput.DASH)
		return dash_now()
	if input.held_crouch or input.buffer.has(MotionInput.CROUCH):
		input.buffer.consume(MotionInput.CROUCH)
		var sliding: MotionSlide = slide_now()
		if sliding != null and not walker.slide_spent and (sliding.can_begin()
				or (walker.slide_window > 0.0
				and Walker.flat(walker.velocity).length() >= sliding.least)):
			sliding.begin_moving()
			return sliding
		return crouch if input.held_crouch else null
	return null

# The presses a walker in the air answers. A rider's mount answers two, each once before it
# lands and each for a charge: a jump taken again in the air, and a dash (`_mounted_air_table()`).
# On foot: with jump held and a ledge just
# ahead, no higher than it can reach, it climbs onto it, free; a jump kicks off a wall within
# reach, free, or else jumps again in the air, once and for its charge; a dash bursts once, for
# its charge; and, for one who knows how, crouch dives it at the ground for a charge
# (MotionSlam), a wall beside it as it goes is run along, once (MotionWallRun), and coming
# down at a run on water it runs on over it (MotionStride). A press it cannot answer waits,
# and is a jump as it lands.
func air_table() -> State:
	if walker.riding():
		return _mounted_air_table()
	if _open(slam) and input.buffer.has(MotionInput.CROUCH) and _pays_for(slam):
		input.buffer.consume(MotionInput.CROUCH)
		return slam
	if _open(wall_run) and wall_run.can_begin():
		return wall_run
	if _open(stride) and stride.can_land():
		return stride
	if mantle != null and input.held_jump:
		var top: Vector3 = walker.ledge_ahead()
		if top.is_finite():
			input.buffer.consume(MotionInput.JUMP)
			mantle.begin(top)
			return mantle
	if input.buffer.has(MotionInput.JUMP):
		var wall: Vector3 = walker.wall_near(wall_kick.reach) if wall_kick != null \
				else Vector3.ZERO
		if wall != Vector3.ZERO:
			input.buffer.consume(MotionInput.JUMP)
			wall_kick.begin(wall)
			return wall_kick
		if not walker.air_jumped and _pays_for(air_jump):
			input.buffer.consume(MotionInput.JUMP)
			return air_jump
	if input.buffer.has(MotionInput.DASH) and not walker.air_dashed \
			and _pays_for(air_dash_now()):
		input.buffer.consume(MotionInput.DASH)
		return air_dash_now()
	return null

# What jump held on in the air leads to, for one who knows how: flight, while its Energy pays
# for it (MotionFly), or else a slow fall once it is falling (MotionGlide). Asked by a jump and
# by a fall, after their presses.
func hover_table() -> State:
	if walker.riding() or not input.held_jump:
		return null
	if _open(fly) and input.held_jump_for >= fly.hold and walker.stamina.affords(fly.least):
		return fly
	if _open(slow_fall) and input.held_jump_for >= slow_fall.hold \
			and walker.velocity.y < 0.0:
		return slow_fall
	return null

# One tick on its feet: its pace eased toward the one asked, as the ground lets it be walked.
# Going faster than it is asked to (out of a dash, a slide, a landing at speed) it does not
# drop to that pace at once: it sheds the speed over a moment, coming round to the way asked.
func step_on_ground(delta: float) -> void:
	var now: Vector3 = Walker.flat(walker.velocity)
	var goal: Vector3 = walker.paced(input.want)
	var glide: Vector3 = now.lerp(goal, minf(input.grip * delta, 1.0))
	if now.length() > goal.length() + Walker.OVER_PACE:
		var way: Vector3 = now.normalized()
		if goal.length() > 0.01:
			way = way.lerp(goal.normalized(), minf(input.grip * delta, 1.0))
			way = way.normalized() if way.length() > 0.01 else goal.normalized()
		glide = way * maxf(now.length() - Walker.GROUND_DRAG * delta, goal.length())
	walker.velocity = Vector3(glide.x, walker.drop_on_ground(delta), glide.z)
	pass

# One tick in the air: it falls, steering only a little, and keeps what speed it left the ground
# with beyond the pace asked, losing it slowly, so a dash or a slide carries through a jump.
func step_in_air(delta: float) -> void:
	var now: Vector3 = Walker.flat(walker.velocity)
	var goal: Vector3 = walker.paced(input.want)
	var carried: float = maxf(now.length() - Walker.AIR_DRAG * delta, 0.0)
	if carried > goal.length():
		goal = (goal.normalized() if goal.length() > 0.01 else now.normalized()) * carried
	var glide: Vector3 = now.lerp(goal, minf(input.grip * delta * Walker.AIR_GRIP, 1.0))
	walker.velocity = Vector3(glide.x, walker.velocity.y - Walker.FALL * delta, glide.z)
	pass

# The level way a move was asked along, or the way the walker faces when it was asked none.
func asked_way() -> Vector3:
	var level: Vector3 = Walker.flat(input.way)
	return level.normalized() if level.length() > 0.01 else walker.heading

# The presses a rider's mount answers in the air: a jump again, once and for its charge, and a
# dash, once and for its charge. It kicks off no wall, climbs no ledge and dives at no ground.
func _mounted_air_table() -> State:
	if input.buffer.has(MotionInput.JUMP) and not walker.air_jumped \
			and _pays_for(air_jump_now()):
		input.buffer.consume(MotionInput.JUMP)
		return air_jump_now()
	if input.buffer.has(MotionInput.DASH) and not walker.air_dashed \
			and _pays_for(air_dash_now()):
		input.buffer.consume(MotionInput.DASH)
		return air_dash_now()
	return null

# Whether a state is there to go to and the walker's stamina paid what it costs.
func _pays_for(state: MotionState) -> bool:
	return state != null and walker.stamina.spend(state.cost)

# Whether a state is there to go to and the walker knows the skill that opens it, if any.
func _open(state: MotionState) -> bool:
	return state != null and (state.skill.is_empty() or walker.knows(state.skill))
