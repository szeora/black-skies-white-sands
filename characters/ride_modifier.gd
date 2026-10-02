class_name RideModifier
extends SkeletonModifier3D

# Sits a humanoid astride whatever it rides, over whatever clip it is playing: after the
# animation has posed the body, each thigh is turned to point down, out and forward and each
# shin to hang from the knee, so the arms and the back keep the clip (reins held, a sword swung,
# a spell cast) while the legs grip the mount. The directions are in the body's own frame, which
# on Godot's humanoid skeleton faces +z with its left hand toward +x.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LEGS: Array[Array] = [
	[&"LeftUpperLeg", &"LeftLowerLeg", &"LeftFoot", 1.0],
	[&"RightUpperLeg", &"RightLowerLeg", &"RightFoot", -1.0],
]

# -------------------------------------------------------------------------------------------------

@export var thigh: Vector3 = Vector3(0.5, -0.6, 0.6)
@export var shin: Vector3 = Vector3(0.1, -1.0, -0.25)

# =================================================================================================
# HOOKS
# =================================================================================================

# Turns the thighs and the shins to sit astride.
func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null:
		return
	for leg: Array in LEGS:
		var upper: int = skeleton.find_bone(leg[0])
		var lower: int = skeleton.find_bone(leg[1])
		var foot: int = skeleton.find_bone(leg[2])
		if upper < 0 or lower < 0 or foot < 0:
			continue
		var side: Vector3 = Vector3(leg[3], 1.0, 1.0)
		_aim(skeleton, upper, lower, thigh * side)
		_aim(skeleton, lower, foot, shin * side)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Turns one bone so that it points from its own joint toward a direction, in the skeleton's
# frame, whatever follows it following.
func _aim(skeleton: Skeleton3D, bone: int, tip: int, toward: Vector3) -> void:
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var now: Vector3 = skeleton.get_bone_global_pose(tip).origin - pose.origin
	if now.length_squared() < 0.000001 or toward.length_squared() < 0.000001:
		return
	pose.basis = Basis(Quaternion(now.normalized(), toward.normalized())) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
	pass
