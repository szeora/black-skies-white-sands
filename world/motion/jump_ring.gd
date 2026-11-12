class_name JumpRing
extends MeshInstance3D

# The ring a jump in the air leaves under the walker's feet: a hoop of light that opens out
# and fades in a third of a second, where the air was pushed off. Made where the walker stood
# as it jumped again, it stays there. A look of Roberto's to restyle.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const GROUP: StringName = &"motion_effects"
const LIFE: float = 0.35
const OPENS: Vector2 = Vector2(0.5, 2.5)
const GLOW: Color = Color(0.8, 0.86, 1.0)
const MOST_ALPHA: float = 0.7

# =================================================================================================
# METHODS
# =================================================================================================

# Leaves a ring at a point of the world, as a child of a node there.
static func leave(under: Node, at: Vector3) -> JumpRing:
	var made: JumpRing = JumpRing.new()
	under.add_child(made)
	made.global_position = at
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the hoop and its paint, and sets it opening and fading until it is gone.
func _ready() -> void:
	add_to_group(GROUP)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hoop: TorusMesh = TorusMesh.new()
	hoop.inner_radius = 0.44
	hoop.outer_radius = 0.5
	hoop.rings = 32
	hoop.ring_segments = 6
	mesh = hoop
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(GLOW, MOST_ALPHA)
	material_override = paint
	scale = Vector3(OPENS.x, 1.0, OPENS.x)
	var opening: Tween = create_tween()
	opening.set_parallel(true)
	opening.tween_property(self, "scale", Vector3(OPENS.y, 0.5, OPENS.y), LIFE) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	opening.tween_property(paint, "albedo_color:a", 0.0, LIFE)
	opening.chain().tween_callback(queue_free)
	pass
