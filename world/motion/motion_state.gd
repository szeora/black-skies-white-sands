class_name MotionState
extends State

# One way a walker moves: standing, walking, a jump, a dash, a slide. Each is a node under the
# walker's Machine, decides the walker's velocity for the tick in `physics()` (the walker moves
# right after, so what is decided is felt the same tick), and returns the state to go on to.
# Every state knows its siblings by their node names, found once on the machine's roster: a
# machine without one of them simply never goes there. What a press leads to is decided in one
# place for all of them, the tables below, never in a ladder of each state's own. A state's own
# numbers are its exports, tuned on its node in `world/walker.tscn`; `cost` is what entering it
# takes from the walker's stamina, `clip` the one-off clip the body plays as it begins, `opener`
# the swing an attack pressed during it is (none: the combo's next), and `armed` whether an
# attack can be made out of it at all. These states are the walker's legs; what it does
# meanwhile is its other machine's (ActionState), and while that holds the legs no press is
# answered (`answer()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var cost: float = 0.0
@export var clip: StringName = &""
@export var opener: AttackMove = null
@export var armed: bool = true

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
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The presses a walker on its feet answers: a jump, free; a dash the way asked or faced, for
# its charge; and on crouch, free, a slide where the ground falls away under it as it goes (a
# slope or a stair, downwards) or in the moment after a dash or a climb over a ledge, on any
# ground, as in Deadlock (never again on a crouch still held from a slide that ended), or
# anywhere else a crouch, for as long as the key is held.
func ground_table() -> State:
	if not walker.is_on_floor():
		return null
	if jump != null and input.buffer.consume(MotionInput.JUMP):
		return jump
	if input.buffer.has(MotionInput.DASH) and _pays_for(dash):
		input.buffer.consume(MotionInput.DASH)
		return dash
	if input.held_crouch or input.buffer.has(MotionInput.CROUCH):
		input.buffer.consume(MotionInput.CROUCH)
		if slide != null and not walker.slide_spent and (slide.can_begin()
				or (walker.slide_window > 0.0
				and Walker.flat(walker.velocity).length() >= slide.least)):
			slide.begin_moving()
			return slide
		return crouch if input.held_crouch else null
	return null

# The presses a walker in the air answers, never on a mount: with jump held and a ledge just
# ahead, no higher than it can reach, it climbs onto it, free; a jump kicks off a wall within
# reach, free, or else jumps again in the air, once and for its charge; a dash bursts once, for
# its charge. A press it cannot answer waits, and is a jump as it lands.
func air_table() -> State:
	if walker.riding():
		return null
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
	if input.buffer.has(MotionInput.DASH) and not walker.air_dashed and _pays_for(air_dash):
		input.buffer.consume(MotionInput.DASH)
		return air_dash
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

# Whether a state is there to go to and the walker's stamina paid what it costs.
func _pays_for(state: MotionState) -> bool:
	return state != null and walker.stamina.spend(state.cost)
