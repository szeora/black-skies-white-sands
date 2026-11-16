class_name ShapeCircle
extends SpellShape

# A circle: a ring of Rún round its caster that strikes everything inside it at once, and
# stands a moment. Several of it stand round the caster, each its own radius out, the first
# straight ahead (Roberto's own example of what Divergence is to a circle). Several that join
# (Convergence) strike nothing themselves: they slide together onto the middle they stand
# round, and the one they become, larger, strikes there. It does not follow its caster once it
# is cast.

# =================================================================================================
# HOOKS
# =================================================================================================

# One stands on the caster; the nth of several stands its radius out, round them.
func arrange(part: SpellPart, index: int, origin: Transform3D, _aim: Node3D) -> Transform3D:
	if part.count <= 1:
		return origin
	var turned: Basis = origin.basis.rotated(Vector3.UP, TAU * float(index) / float(part.count))
	return Transform3D(turned, origin.origin - turned.z * part.radius())

# Its look is drawn as wide as the circle reaches.
func form_size(part: SpellPart) -> Vector3:
	return Vector3.ONE * part.radius()

# Stands the circle and strikes all round it, unless it is one of several that join.
func begin(body: Node3D) -> void:
	var ring: SpellBody = body as SpellBody
	ring.clock = 0.0
	ring.girth = form_size(ring.part)
	ring.take_form(look)
	if ring.gathering == null:
		ring.strike_round(ring.part.share, ring.part.radius())
	pass

# Stands its moment; one of several that join closes on where they meet.
func advance(body: Node3D, delta: float) -> bool:
	var ring: SpellBody = body as SpellBody
	if ring.gathering != null:
		return ring.close_in(delta)
	ring.clock += delta
	return ring.clock >= ring.part.lasts()
