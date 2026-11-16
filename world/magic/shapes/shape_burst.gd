class_name ShapeBurst
extends SpellShape

# A burst: a blow that breaks out all round where the spell is, at once, and holds a moment.
# It is what a spell ends in (Calamity), never a shape a mage chooses. It breaks out again
# after its moment as often as its caster's modifiers have bursts repeat, at the share they
# give a repeat. Several of it break out round the point, each its own radius out. Several that
# join (Convergence) only flare where they are, with no blow, and close on their middle, where
# the one they become, larger, breaks out.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FLARE: float = 0.5

# =================================================================================================
# HOOKS
# =================================================================================================

# One breaks out on the point; the nth of several its radius out, round it.
func arrange(part: SpellPart, index: int, origin: Transform3D, _aim: Node3D) -> Transform3D:
	if part.count <= 1:
		return origin
	var turned: Basis = origin.basis.rotated(Vector3.UP, TAU * float(index) / float(part.count))
	return Transform3D(turned, origin.origin - turned.z * part.radius())

# Its look is drawn as wide as the burst reaches.
func form_size(part: SpellPart) -> Vector3:
	return Vector3.ONE * part.radius()

# Breaks out; one of several that join only flares where it is.
func begin(body: Node3D) -> void:
	var blast: SpellBody = body as SpellBody
	blast.clock = 0.0
	blast.again = blast.plan.burst_repeats
	if blast.gathering != null:
		blast.take_form(&"")
		blast.display(look, blast.part.radius() * FLARE)
		return
	_break_out(blast, 1.0)
	pass

# Done once it has held its moment, and every repeat of it after; one of several that join
# closes on where they meet.
func advance(body: Node3D, delta: float) -> bool:
	var blast: SpellBody = body as SpellBody
	if blast.gathering != null:
		return blast.close_in(delta)
	blast.clock += delta
	if blast.clock < blast.part.lasts():
		return false
	if blast.again <= 0:
		return true
	blast.again -= 1
	blast.clock = 0.0
	_break_out(blast, blast.plan.burst_repeat_share)
	return false

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The burst itself, at a share of its part's own: one blow all round, shown as wide as it
# reaches.
func _break_out(blast: SpellBody, portion: float) -> void:
	blast.take_form(&"")
	blast.strike_round(blast.part.share * portion, blast.part.radius())
	blast.display(look, blast.part.radius())
	pass
