class_name MotionState
extends State

# One way a walker moves: standing, walking, a jump, a dash, a slide. Each is a node under the
# walker's Machine, decides the walker's velocity for the tick in `physics()` (the walker moves
# right after, so what is decided is felt the same tick), and returns the state to go on to.
# Every state knows its siblings by their node names, found once on the machine's roster: a
# machine without one of them simply never goes there. What a press leads to is decided in one
# place for all of them, the tables below, never in a ladder of each state's own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var walker: Walker = null
var input: MotionInput = null

var idle: MotionState = null
var walk: MotionState = null
var run: MotionState = null
var jump: MotionState = null
var fall: MotionState = null
var dash: MotionState = null
var air_dash: MotionState = null
var slide: MotionSlide = null
var swim: MotionState = null
var ride: MotionState = null

# =================================================================================================
# METHODS
# =================================================================================================

# What the state under way does with the presses waiting in the buffer, asked the moment one is
# made and again every tick; null to leave them waiting.
func react() -> State:
	return null

# How the body is shown moving while this state lasts.
func shown() -> Avatar.Motion:
	return Avatar.Motion.GROUND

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

# The walker touches down: it holds to the ground again, heard if it came down hard, its dash in
# the air its own once more; returns the state it lands in.
func land() -> State:
	walker.airborne = false
	walker.air_dashed = false
	walker.floor_snap_length = Walker.SNAP
	if walker.fall_speed() > Walker.LAND_HEARD:
		walker.play_move_sound(&"land")
	return standing()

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
	fall = machine.find(&"Fall") as MotionState
	dash = machine.find(&"Dash") as MotionState
	air_dash = machine.find(&"AirDash") as MotionState
	slide = machine.find(&"Slide") as MotionSlide
	swim = machine.find(&"Swim") as MotionState
	ride = machine.find(&"Ride") as MotionState
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The presses a walker on its feet answers: a jump; a dash the way asked or faced, which on
# ground falling away that way (but never on stairs) drops into a slide instead; a slide along
# the way it goes, a little faster than it went.
func ground_table() -> State:
	if not walker.is_on_floor():
		return null
	if input.buffer.consume(MotionInput.JUMP):
		return jump
	if input.buffer.has(MotionInput.DASH) and walker.dash_rest <= 0.0:
		input.buffer.consume(MotionInput.DASH)
		var level: Vector3 = _asked_way()
		walker.dash_rest = Walker.DASH_REST
		if slide != null and walker.grade_along(level) < Walker.DASH_SLIDE_FROM \
				and not walker.on_stairs():
			slide.begin(level, maxf(Walker.flat(walker.velocity).length(),
					Walker.DASH_SPEED * 0.5))
			return slide
		return dash
	if input.buffer.consume(MotionInput.SLIDE):
		var moving: Vector3 = Walker.flat(walker.velocity)
		if slide != null and moving.length() >= Walker.SLIDE_LEAST and not walker.on_stairs():
			slide.begin(moving.normalized(), moving.length() * Walker.SLIDE_BOOST)
			return slide
	return null

# The presses a walker in the air answers: a dash, once before it lands.
func air_table() -> State:
	if input.buffer.has(MotionInput.DASH) and walker.dash_rest <= 0.0 \
			and not walker.air_dashed and air_dash != null:
		input.buffer.consume(MotionInput.DASH)
		return air_dash
	return null

# One tick on its feet: its pace eased toward the one asked, as the ground lets it be walked.
func step_on_ground(delta: float) -> void:
	var glide: Vector3 = Walker.flat(walker.velocity).lerp(walker.paced(input.want),
			minf(input.grip * delta, 1.0))
	walker.velocity = Vector3(glide.x, walker.drop_on_ground(delta), glide.z)
	pass

# One tick in the air: it keeps its way, steering only a little, and falls.
func step_in_air(delta: float) -> void:
	var glide: Vector3 = Walker.flat(walker.velocity).lerp(walker.paced(input.want),
			minf(input.grip * delta * Walker.AIR_GRIP, 1.0))
	walker.velocity = Vector3(glide.x, walker.velocity.y - Walker.FALL * delta, glide.z)
	pass

# The level way a dash was asked along, or the way the walker faces when it was asked none.
func _asked_way() -> Vector3:
	var level: Vector3 = Walker.flat(input.way)
	return level.normalized() if level.length() > 0.01 else walker.heading
