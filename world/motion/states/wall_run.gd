class_name MotionWallRun
extends MotionState

# A run along a wall (a skill of Change's): a walker in the air going fast enough beside a wall,
# along it, once its leap has all but stopped rising (`rise_most`, so that a jump beside a wall is
# still a jump), runs on it for a moment (`time`), hardly falling (`sink`), once before it lands; a
# jump kicks off the wall as from any (MotionWallKick), and when the moment is up, or the wall
# ends, it falls. Every number is a placeholder for Roberto to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var reach: float = 0.75
@export var least: float = 8.0
@export var rise_most: float = 3.0
@export var along: float = 0.75
@export var speed: float = 9.0
@export var sink: float = 1.0
@export var time: float = 1.0

# -------------------------------------------------------------------------------------------------

var _left: float = 0.0
var _way: Vector3 = Vector3.FORWARD

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the walker, as it moves now, would run along a wall: in the air and no longer rising
# fast, not having done so since it left the ground, fast enough, with a wall within reach that it
# goes along rather than at.
func can_begin() -> bool:
	if not walker.airborne or walker.wall_ran or walker.velocity.y > rise_most:
		return false
	var moving: Vector3 = Walker.flat(walker.velocity)
	if moving.length() < least:
		return false
	var wall: Vector3 = Walker.flat(walker.wall_near(reach))
	return wall != Vector3.ZERO and absf(moving.normalized().dot(wall.normalized())) < along

# Running on a wall, a jump kicks off it.
func react() -> State:
	if wall_kick == null or not input.buffer.has(MotionInput.JUMP):
		return null
	var wall: Vector3 = walker.wall_near(reach)
	if wall == Vector3.ZERO:
		return null
	input.buffer.consume(MotionInput.JUMP)
	wall_kick.begin(wall)
	return wall_kick

# A run along a wall is a burst.
func bursts() -> bool:
	return true

# A run along a wall is shown as a sprint.
func shown() -> Avatar.Motion:
	return Avatar.Motion.SPRINT

# A run along a wall is in the air.
func aerial() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets off along the wall the way the walker was going, the one such run it has before it
# lands.
func enter() -> void:
	_left = time
	walker.wall_ran = true
	_way = _along(Walker.flat(walker.wall_near(reach)), Walker.flat(walker.velocity))
	walker.face(_way)
	pass

# Runs on along the wall, hardly falling, until its moment is up, the wall ends, or it comes
# down on the ground.
func physics(delta: float) -> State:
	if not walker.airborne:
		return standing()
	var asked: State = answer()
	if asked != null:
		return asked
	_left -= delta
	var wall: Vector3 = Walker.flat(walker.wall_near(reach))
	if _left <= 0.0 or wall == Vector3.ZERO:
		return fall
	_way = _along(wall, _way)
	walker.velocity = Vector3(_way.x * speed, -sink, _way.z * speed)
	return null

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The level way along a wall that lies nearest a way of going.
func _along(wall: Vector3, going: Vector3) -> Vector3:
	var facing: Vector3 = wall.normalized()
	var level: Vector3 = going - facing * going.dot(facing)
	return level.normalized() if level.length() > 0.01 else walker.heading
