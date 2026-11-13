class_name EffectLayer
extends MeshInstance3D

# One layer of an effect laid on a mesh: a shell, a ring, a crescent, a mark on the ground. Its
# material is one of the effect shaders (assets/shaders/effects/), which draws it from pictures
# sliding over the mesh; what changes as the effect runs is set here, on its node, as numbers a
# designer reads: when it comes in (`delay`), how long it lasts (`time`, or as long as its
# effect), how it grows (`from_size` to `to_size`), how it is eaten away (`from_gone` to
# `to_gone`), how it turns (`spin`) and how fast it comes up (`rise`). In an effect that is
# sustained it grows over its time and then holds, and is eaten only as the effect dies.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const AGE: StringName = &"age"
const GONE: StringName = &"gone"
const STRENGTH: StringName = &"strength"

# -------------------------------------------------------------------------------------------------

@export var delay: float = 0.0
@export var time: float = 0.0
@export var from_size: Vector3 = Vector3.ONE
@export var to_size: Vector3 = Vector3.ONE
@export var size_ease: float = 0.4
@export var from_gone: float = 0.0
@export var to_gone: float = 1.0
@export var gone_ease: float = 2.0
@export var rise: float = 0.0
@export var spin: float = 0.0

# -------------------------------------------------------------------------------------------------

var _turned: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the layer as it stands at an age of its effect, which lasts a time or is sustained,
# and is so far gone in its dying.
func show_at(age: float, whole: float, sustained: bool, dying: float) -> void:
	var own: float = age - delay
	var lasts: float = time if time > 0.0 else maxf(whole - delay, 0.001)
	visible = own >= 0.0 and (sustained or own <= lasts)
	if not visible:
		return
	var share: float = clampf(own / lasts, 0.0, 1.0)
	scale = from_size.lerp(to_size, ease(share, size_ease))
	if spin != 0.0:
		rotation.y = _turned + spin * TAU * own
	var eaten: float = lerpf(from_gone, to_gone, ease(dying if sustained else share, gone_ease))
	set_instance_shader_parameter(AGE, own)
	set_instance_shader_parameter(GONE, eaten)
	set_instance_shader_parameter(STRENGTH, clampf(own / rise, 0.0, 1.0) if rise > 0.0 else 1.0)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Remembers how it was turned in its scene, casts no shadow and is never interpolated between
# physics steps, since it is placed every frame.
func _ready() -> void:
	_turned = rotation.y
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	pass
