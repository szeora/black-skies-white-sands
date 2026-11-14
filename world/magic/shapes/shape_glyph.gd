class_name ShapeGlyph
extends SpellShape

# A glyph: a mark set on the ground at the aim (on what the spell was cast at, when that is
# within its reach, else its reach ahead of the caster), which strikes everything on it a
# moment after it is set. Several of it lie in a row across the aim, a little more than their
# own width apart.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const APART: float = 2.25
const NEAR_AIM: float = 1.5

# -------------------------------------------------------------------------------------------------

@export var report: StringName = &"beat"

# =================================================================================================
# HOOKS
# =================================================================================================

# Where the nth of several is set: on the aim, so far to its side.
func arrange(part: SpellPart, index: int, origin: Transform3D, aim: Node3D) -> Transform3D:
	var point: Vector3 = origin.origin - origin.basis.z * part.span()
	if is_instance_valid(aim) and Walker.flat(aim.global_position - origin.origin).length() \
			<= part.span() * NEAR_AIM:
		point = Vector3(aim.global_position.x, origin.origin.y, aim.global_position.z)
	var across: float = (float(index) - float(part.count - 1) * 0.5) * part.radius() * APART
	return Transform3D(origin.basis, point + origin.basis.x * across)

# Its look is drawn as wide as the glyph reaches.
func form_size(part: SpellPart) -> Vector3:
	return Vector3.ONE * part.radius()

# Sets the seal.
func begin(body: Node3D) -> void:
	var seal: SpellBody = body as SpellBody
	seal.clock = 0.0
	seal.girth = form_size(seal.part)
	seal.take_form(look)
	pass

# Waits its moment, then strikes all that stands on it.
func advance(body: Node3D, delta: float) -> bool:
	var seal: SpellBody = body as SpellBody
	seal.clock += delta
	if seal.clock < seal.part.lasts():
		return false
	seal.strike_round(seal.part.share, seal.part.radius())
	seal.display(report, seal.part.radius())
	return true
