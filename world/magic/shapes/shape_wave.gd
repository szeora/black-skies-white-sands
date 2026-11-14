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

# Begins as a bolt does, then takes its width and passes through what it strikes.
func begin(body: Node3D) -> void:
	super.begin(body)
	var wave: SpellBody = body as SpellBody
	var wide: float = radius * 2.0 * wave.part.size
	wave.pierces = true
	wave.box = Vector3(wide, box.y, box.z)
	wave.girth = Vector3(wide / (LOOK_WIDE * 2.0), wave.part.size, wave.part.size)
	wave.arm(wave.part.share)
	pass
