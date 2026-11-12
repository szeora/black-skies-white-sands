class_name MotionSlide
extends MotionState

# A slide down the ground, free: begun on crouch by a walker on the move with the ground falling
# away under it (`from_grade`: a slope or a stair, downwards), and on any ground out of a dash
# or a climb over a ledge, or in the moment after either. Otherwise on the level the same key
# crouches (MotionCrouch). It runs on at the bottom while it has speed and
# crouch is held, and a jump out of it keeps its speed. Every slide
# ends: the ground's grip on it grows the longer it lasts (`wear`), so even one fed by a long
# descent slows in the end and stands the walker up, to slide again on a fresh press. A second
# node is this same script: `LongSlide`, which a skill of the tree opens in its place, runs on
# over level ground at the speed it has for as long as the walker's Energy pays for it
# (`drain`, in charges a second), and ends as any slide does once that is spent.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var from_grade: float = -0.15
@export var least: float = 1.5
@export var boost: float = 1.25
@export var pull: float = 30.0
@export var friction: float = 4.0
@export var wear: float = 3.0
@export var most: float = 16.0
@export var steer: float = 1.5
@export var hold: float = 0.5
@export var run_after: float = 1.5
@export var drain: float = 0.0

# -------------------------------------------------------------------------------------------------

var way: Vector3 = Vector3.FORWARD
var speed: float = 0.0
var age: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the walker, as it moves now, may drop into a slide: under way, and going down.
func can_begin() -> bool:
	return can_begin_along(Walker.flat(walker.velocity))

# Whether a walker going a way at a pace would slide: fast enough to, with the ground falling
# away along that way.
func can_begin_along(moving: Vector3) -> bool:
	return moving.length() >= least and walker.grade_along(moving) < from_grade

# Sets the slide about to begin off along the way the walker goes, a little faster than it went.
func begin_moving() -> void:
	var moving: Vector3 = Walker.flat(walker.velocity)
	begin(moving.normalized(), moving.length() * boost)
	pass

# Says along which way and how fast the slide about to begin sets off.
func begin(along: Vector3, at_speed: float) -> void:
	way = along
	speed = minf(at_speed, most)
	pass

# Sliding, a walker can still jump out of it.
func react() -> State:
	if walker.is_on_floor() and jump != null and input.buffer.consume(MotionInput.JUMP):
		return jump
	return null

# A slide is a burst.
func bursts() -> bool:
	return true

# A slide is shown as one.
func shown() -> Avatar.Motion:
	return Avatar.Motion.SLIDE

# =================================================================================================
# HOOKS
# =================================================================================================

# Drops into the slide along its way, the sand hissing under it.
func enter() -> void:
	age = 0.0
	walker.sliding = true
	walker.face(way)
	walker.start_hiss()
	pass

# Gets up again, and runs on a moment; crouch still held slides no more until it is let go.
func exit() -> void:
	walker.sliding = false
	walker.slide_spent = true
	walker.run_for(run_after)
	pass

# Runs on down its way: turning only slowly toward where it is steered, pulled faster by ground
# falling away ahead and worn down by the ground's grip, which grows as the slide lasts, up to
# the fastest a slide goes. It ends off the ground, once crouch is let go (but never before
# `hold`), and of itself once it slows to a walk.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	if is_falling():
		return fall
	if not input.held_crouch and age > hold:
		return standing()
	age += delta
	if input.want.length() > 0.01:
		way = way.slerp(input.want.normalized(), minf(steer * delta, 1.0))
	var descent: float = -walker.grade_along(way)
	var fed: bool = drain > 0.0 and walker.stamina.spend(drain * delta)
	var grip: float = 0.0 if fed else friction + wear * age
	speed = clampf(speed + (descent * pull - grip) * delta, 0.0, most)
	walker.velocity = Vector3(way.x * speed, walker.drop_on_ground(delta), way.z * speed)
	return standing() if speed < least else null
