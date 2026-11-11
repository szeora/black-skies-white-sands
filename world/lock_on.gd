class_name LockOn
extends Node

# The leader's lock on a foe, after Elden Ring's (and the developer's soulslike-rpg): on the
# lock key it takes the foe nearest the middle of what the camera sees, in range and in plain
# sight; from then the camera keeps that foe ahead, the leader squares up to it while standing
# or walking (so walking is circling it) and swings toward it. A flick of the mouse or the right
# stick moves the lock to the next foe that way. It lets go on the key again, when the foe is
# too far or stays out of sight a moment, and when the leader is held; when the foe falls it
# goes to the next one about, or lets go with none. It names its foe to the walker (`quarry`)
# and the camera, and says so (`changed`) for the HUD's mark.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal changed(point: Node3D)

# -------------------------------------------------------------------------------------------------

const REACH: float = 24.0
const LET_GO: float = 32.0
const AHEAD: float = 0.5
const LOST_TIME: float = 0.75
const SIGHT_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.GROUND
const SIGHT_HIGH: float = 1.5
const FLICK: float = 96.0
const FLICK_STICK: float = 0.75
const FLICK_REST: float = 0.4
const FLICK_FADE: float = 4.0
const ASIDE: float = 0.5

# -------------------------------------------------------------------------------------------------

var target: Foe = null

var _unseen: float = 0.0
var _rest: float = 0.0
var _swipe: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Locks on the best foe in view, or lets go of the one held; whether a foe is held after it.
func toggle() -> bool:
	take(null if target != null else _best(null))
	return target != null

# Holds a foe, or none: tells the walker, the camera and whoever listens.
func take(foe: Foe) -> void:
	if foe == target:
		return
	target = foe
	_unseen = 0.0
	_swipe = 0.0
	var walker: Walker = get_parent() as Walker
	var point: Node3D = foe.hurt_box if foe != null else null
	walker.quarry = point
	var view: WorldCamera = get_viewport().get_camera_3d() as WorldCamera
	if view != null:
		view.watch(point)
	changed.emit(point)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeps the lock honest every tick: gone to the next foe when its own has fallen, let go when
# the leader is held, the foe is too far or has stayed out of sight; and moves it on a flick of
# the right stick.
func _physics_process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	_swipe = move_toward(_swipe, 0.0, FLICK * FLICK_FADE * delta)
	if target == null:
		return
	var leader: PlayerBody = get_parent() as PlayerBody
	if not is_instance_valid(target) or not target.lockable():
		take(_best(null))
		return
	if leader.is_frozen() or _gap_to(target) > LET_GO:
		take(null)
		return
	_unseen = 0.0 if _in_sight(target) else _unseen + delta
	if _unseen > LOST_TIME:
		take(null)
		return
	var stick: float = Input.get_axis(&"turn_left", &"turn_right")
	if absf(stick) > FLICK_STICK:
		_flick(signf(stick))
	pass

# Gathers the mouse's sideways motion while a foe is held: far enough one way, it is a flick.
func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null or target == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	_swipe += motion.relative.x
	if absf(_swipe) > FLICK:
		_flick(signf(_swipe))
		_swipe = 0.0
	pass

# Lets go as the leader leaves, so nothing goes on watching a foe.
func _exit_tree() -> void:
	target = null
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Moves the lock to the next foe to one side on the screen, no oftener than every `FLICK_REST`.
func _flick(side: float) -> void:
	if _rest > 0.0:
		return
	var next: Foe = _best(target, side)
	if next != null:
		_rest = FLICK_REST
		take(next)
	pass

# The foe to lock on: of those that can be, in reach, ahead of the camera and in plain sight,
# the one nearest the middle of the screen; or, moving off a foe held, the nearest on the screen
# to one side of it. None when there is none.
func _best(from: Foe, side: float = 0.0) -> Foe:
	var view: Camera3D = get_viewport().get_camera_3d()
	if view == null:
		return null
	var middle: Vector2 = get_viewport().get_visible_rect().size * 0.5
	if from != null and side != 0.0:
		middle = view.unproject_position(from.hurt_box.global_position)
	var found: Foe = null
	var nearest: float = INF
	for node: Node in get_tree().get_nodes_in_group(Foe.GROUP):
		var foe: Foe = node as Foe
		if foe == null or foe == from or not foe.lockable() or _gap_to(foe) > REACH:
			continue
		var at: Vector3 = foe.hurt_box.global_position
		var toward: Vector3 = (at - view.global_position).normalized()
		if toward.dot(-view.global_basis.z) < AHEAD or not _in_sight(foe):
			continue
		var off: Vector2 = view.unproject_position(at) - middle
		if side != 0.0 and off.x * side <= 0.0:
			continue
		var score: float = absf(off.x) + absf(off.y) * ASIDE
		if score < nearest:
			nearest = score
			found = foe
	return found

# How far a foe stands from the leader, on the level.
func _gap_to(foe: Foe) -> float:
	return Walker.flat(foe.hurt_box.global_position
			- (get_parent() as Node3D).global_position).length()

# Whether nothing solid stands between the leader's eyes and a foe.
func _in_sight(foe: Foe) -> bool:
	var leader: Node3D = get_parent() as Node3D
	return not SpaceQuery.blocked(leader.get_world_3d(), leader.global_position
			+ Vector3.UP * SIGHT_HIGH, foe.hurt_box.global_position, SIGHT_MASK)
