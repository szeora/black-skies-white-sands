class_name GazeModifier
extends SkeletonModifier3D

# Turns a humanoid's head toward something of interest over whatever clip it is playing: the
# Neck and the Head (Godot's humanoid names, which every model the game dresses in is retargeted
# to) turn about the body's own up and right after the animation has posed them, the neck taking
# `NECK_SHARE` of it and the head the rest. The Avatar hands it a point in the world (`target`,
# INF for none); it turns no further than `MOST_TURN` degrees to either side and `MOST_TILT` up
# or down, lets go of anything further round than `BEHIND`, and eases there and back so a glance
# never snaps.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NECK: StringName = &"Neck"
const HEAD: StringName = &"Head"
const NECK_SHARE: float = 0.4
const MOST_TURN: float = 70.0
const MOST_TILT: float = 30.0
const BEHIND: float = 110.0
const EASE: float = 4.0

# -------------------------------------------------------------------------------------------------

var target: Vector3 = Vector3.INF

var _turn: float = 0.0
var _tilt: float = 0.0
var _neck: int = -1
var _head: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# How far the head is turned now, in radians, positive to the body's left.
func turned() -> float:
	return _turn

# =================================================================================================
# HOOKS
# =================================================================================================

# Eases the turn and the tilt toward the target, or back to straight ahead without one, and
# turns the neck and the head by them.
func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	if _head < 0:
		_neck = skeleton.find_bone(NECK)
		_head = skeleton.find_bone(HEAD)
		if _head < 0:
			return
	var goal: Vector2 = _aim(skeleton)
	var glide: float = 1.0 - exp(-EASE * delta)
	_turn = lerpf(_turn, goal.x, glide)
	_tilt = lerpf(_tilt, goal.y, glide)
	if absf(_turn) < 0.001 and absf(_tilt) < 0.001:
		return
	var body: Basis = _body_basis(skeleton)
	var up: Vector3 = skeleton.global_basis.inverse() * body.y
	var right: Vector3 = skeleton.global_basis.inverse() * body.x
	var shares: Dictionary[int, float] = {_head: 1.0 - NECK_SHARE}
	if _neck >= 0:
		shares[_neck] = NECK_SHARE
	else:
		shares[_head] = 1.0
	for bone: int in shares:
		var pose: Basis = skeleton.get_bone_global_pose(bone).basis.inverse()
		var turned_by: Quaternion = Quaternion((pose * up).normalized(), _turn * shares[bone]) \
				* Quaternion((pose * right).normalized(), _tilt * shares[bone])
		skeleton.set_bone_pose_rotation(bone, skeleton.get_bone_pose_rotation(bone) * turned_by)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The turn and the tilt that would face the target from the head, held within their limits;
# none for no target or one behind.
func _aim(skeleton: Skeleton3D) -> Vector2:
	if not target.is_finite():
		return Vector2.ZERO
	var head: Vector3 = skeleton.global_transform * skeleton.get_bone_global_pose(_head).origin
	var way: Vector3 = _body_basis(skeleton).inverse() * (target - head)
	var flat: float = Vector2(way.x, way.z).length()
	if flat < 0.01:
		return Vector2.ZERO
	var turn: float = atan2(-way.x, -way.z)
	if absf(turn) > deg_to_rad(BEHIND):
		return Vector2.ZERO
	return Vector2(clampf(turn, -deg_to_rad(MOST_TURN), deg_to_rad(MOST_TURN)),
			clampf(atan2(way.y, flat), -deg_to_rad(MOST_TILT), deg_to_rad(MOST_TILT)))

# The body's own frame in the world, with no scale: that of the node the model is worn on, which
# looks along its -z.
func _body_basis(skeleton: Skeleton3D) -> Basis:
	var wearer: Node3D = skeleton
	while wearer.get_parent() is Node3D and not wearer is Avatar:
		wearer = wearer.get_parent() as Node3D
	return wearer.global_basis.orthonormalized()
