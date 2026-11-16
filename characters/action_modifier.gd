class_name ActionModifier
extends SkeletonModifier3D

# Plays a clip on a humanoid's upper body alone, over whatever its legs are doing: the back, the
# neck and head and both arms (every bone from the Spine up, by Godot's humanoid names) take
# their turns from the clip, eased in and out, after the animation has posed the whole body.
# It is what lets a walker swing while it walks, runs, dashes, slides or falls: the legs keep
# the clip of the way it moves, and only the torso acts. The Avatar hands it the clip. A clip
# played looping (a pose held while a beam is: ActionCast) runs over and over until it is let go.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ROOT: StringName = &"Spine"
const BLEND: float = 0.125

# -------------------------------------------------------------------------------------------------

var _clip: Animation = null
var _rate: float = 1.0
var _time: float = 0.0
var _weight: float = 0.0
var _looping: bool = false
var _mapped: bool = false
var _tracks: PackedInt32Array = PackedInt32Array()
var _bones: PackedInt32Array = PackedInt32Array()

# =================================================================================================
# METHODS
# =================================================================================================

# Plays a clip on the upper body at a rate, from its start, once or over and over until it is
# let go, and returns how long it lasts once.
func play(clip: Animation, rate: float = 1.0, looping: bool = false) -> float:
	_clip = clip
	_rate = maxf(rate, 0.01)
	_time = 0.0
	_looping = looping
	_mapped = false
	return clip.length / _rate

# Lets the upper body go back to what the whole body plays, easing out.
func stop() -> void:
	if _clip != null:
		_looping = false
		_time = maxf(_time, _clip.length - BLEND * _rate)
	pass

# Whether a clip is playing on the upper body.
func playing() -> bool:
	return _clip != null

# =================================================================================================
# HOOKS
# =================================================================================================

# Turns every upper bone toward where the clip has it at this moment, by the weight the clip
# has eased to, and lets go once it has played out and eased away.
func _process_modification_with_delta(delta: float) -> void:
	var skeleton: Skeleton3D = get_skeleton()
	if skeleton == null or _clip == null:
		return
	if not _mapped:
		_map(skeleton)
	_time += delta * _rate
	if _looping and _time >= _clip.length:
		_time = fposmod(_time, _clip.length)
	var ending: bool = not _looping and _time >= _clip.length - BLEND * _rate
	_weight = move_toward(_weight, 0.0 if ending else 1.0, delta / BLEND)
	if _time >= _clip.length and _weight <= 0.0:
		_clip = null
		return
	var moment: float = minf(_time, _clip.length)
	for index: int in range(_bones.size()):
		var posed: Quaternion = skeleton.get_bone_pose_rotation(_bones[index])
		skeleton.set_bone_pose_rotation(_bones[index], posed.slerp(
				_clip.rotation_track_interpolate(_tracks[index], moment), _weight))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Finds the clip's turning tracks that move an upper bone of this skeleton, and those bones.
func _map(skeleton: Skeleton3D) -> void:
	_mapped = true
	_tracks.clear()
	_bones.clear()
	var root: int = skeleton.find_bone(ROOT)
	for track: int in range(_clip.get_track_count()):
		if _clip.track_get_type(track) != Animation.TYPE_ROTATION_3D:
			continue
		var path: NodePath = _clip.track_get_path(track)
		if path.get_subname_count() == 0:
			continue
		var bone: int = skeleton.find_bone(path.get_subname(0))
		var above: int = bone
		while above >= 0 and above != root:
			above = skeleton.get_bone_parent(above)
		if bone >= 0 and above == root and root >= 0:
			_tracks.append(track)
			_bones.append(bone)
	pass
