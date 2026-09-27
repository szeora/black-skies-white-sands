class_name LeanModifier
extends SkeletonModifier3D

# Bends a humanoid's back over whatever clip it is playing: forward into a steep climb, back
# against a steep descent. It turns the Spine and the Chest (Godot's humanoid names, which every
# model the game dresses in is retargeted to) about the body's own right, half each, after the
# animation has posed them. The Avatar sets `lean` in radians, forward positive, and eases it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BONES: Array[StringName] = [&"Spine", &"Chest"]

# -------------------------------------------------------------------------------------------------

@export var lean: float = 0.0

var _bones: PackedInt32Array = PackedInt32Array()

# =================================================================================================
# HOOKS
# =================================================================================================

# Turns the back's bones about the body's right by the lean, shared between them.
func _process_modification_with_delta(_delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or absf(lean) < 0.001:
		return
	if _bones.is_empty():
		for called: StringName in BONES:
			var bone: int = skeleton.find_bone(called)
			if bone >= 0:
				_bones.append(bone)
	var right: Vector3 = skeleton.global_basis.inverse() * _body_right(skeleton)
	for bone: int in _bones:
		var local: Vector3 = skeleton.get_bone_global_pose(bone).basis.inverse() * right
		if local.length_squared() < 0.0001:
			continue
		var turned: Quaternion = skeleton.get_bone_pose_rotation(bone) \
				* Quaternion(local.normalized(), -lean / float(_bones.size()))
		skeleton.set_bone_pose_rotation(bone, turned)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The body's right in the world: the right of the node the model is worn on.
func _body_right(skeleton: Skeleton3D) -> Vector3:
	var wearer: Node3D = skeleton
	while wearer.get_parent() is Node3D and not wearer is Avatar:
		wearer = wearer.get_parent() as Node3D
	return wearer.global_basis.x.normalized()
