class_name ShapeWave
extends ShapeBolt

# A wave: a crescent as wide as twice its radius that sweeps ahead of its caster and passes
# through everything in its way. It flies as a bolt does, and comes back as one.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOK_WIDE: float = 1.5

# =================================================================================================
# HOOKS
# =================================================================================================

# Its look is drawn as wide as the wave is.
func form_size(part: SpellPart) -> Vector3:
	return Vector3(radius * part.size / LOOK_WIDE, part.size, part.size)

# Begins as a bolt does, then takes its width and passes through what it strikes, its blow
# divided among the foes in its wide path when it is shared.
func begin(body: Node3D) -> void:
	super.begin(body)
	var wave: SpellBody = body as SpellBody
	wave.pierces = true
	wave.box = Vector3(radius * 2.0 * wave.part.size, box.y, box.z)
	wave.girth = form_size(wave.part)
	wave.arm(path_share(wave))
	pass
