class_name ShapeCircle
extends SpellShape

# A circle: a ring of Rún round its caster that strikes everything inside it at once, and
# stands a moment. Several of it stand round the caster, each its own radius out, the first
# straight ahead (Roberto's own example of what Divergence is to a circle); several that
# close on one point stand round what the spell was cast at instead. It does not follow its
# caster once it is cast.

# =================================================================================================
# HOOKS
# =================================================================================================

# One stands on the caster; the nth of several stands its radius out, round them.
func arrange(part: SpellPart, index: int, origin: Transform3D, aim: Node3D) -> Transform3D:
	var middle: Vector3 = origin.origin
	if part.gathers and part.count > 1 and is_instance_valid(aim):
		middle = aim.global_position + Vector3.UP * SpellBody.HIGH
	if part.count <= 1:
		return Transform3D(origin.basis, middle)
	var turned: Basis = origin.basis.rotated(Vector3.UP, TAU * float(index) / float(part.count))
	return Transform3D(turned, middle - turned.z * part.radius())

# Its look is drawn as wide as the circle reaches.
func form_size(part: SpellPart) -> Vector3:
	return Vector3.ONE * part.radius()

# Stands the circle and strikes all round it.
func begin(body: Node3D) -> void:
	var ring: SpellBody = body as SpellBody
	ring.clock = 0.0
	ring.girth = form_size(ring.part)
	ring.take_form(look)
	ring.strike_round(ring.part.share, ring.part.radius())
	pass

# Stands its moment.
func advance(body: Node3D, delta: float) -> bool:
	var ring: SpellBody = body as SpellBody
	ring.clock += delta
	return ring.clock >= ring.part.lasts()
