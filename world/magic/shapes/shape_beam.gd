class_name ShapeBeam
extends SpellShape

# A beam: a line of light held from the hand for its time, as long as its reach or as far as
# the first thing solid, striking everything along it every `beat`. It stays with its caster
# while it lasts, turning as they turn. Several of it fan out from the hand, `spread` degrees
# apart.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HAND: Vector3 = Vector3(0.0, 0.1, -0.7)

# -------------------------------------------------------------------------------------------------

@export var beat: float = 0.2
@export var thick: float = 0.8

# =================================================================================================
# HOOKS
# =================================================================================================

# The nth of several leaves the hand turned its share of the fan.
func arrange(part: SpellPart, index: int, origin: Transform3D, _aim: Node3D) -> Transform3D:
	var turned: float = (float(index) - float(part.count - 1) * 0.5) * spread
	return Transform3D(origin.basis.rotated(Vector3.UP, -deg_to_rad(turned)), origin * HAND)

# Its look is drawn as long as the beam reaches.
func form_size(part: SpellPart) -> Vector3:
	return Vector3(part.size, part.size, part.span())

# Its look reaches half its length either way of its middle, which lies half its length out.
func form_reach(part: SpellPart) -> Vector3:
	return Vector3(thick * part.size, thick * part.size, part.span() * 0.5)

# The middle of its look lies half its length out from the hand.
func form_middle(part: SpellPart) -> Vector3:
	return Vector3(0.0, 0.0, -part.span() * 0.5)

# Lays the beam out and takes its form.
func begin(body: Node3D) -> void:
	var beam: SpellBody = body as SpellBody
	beam.clock = 0.0
	beam.beat_at = 0.0
	beam.pierces = true
	_lay(beam)
	beam.take_form(look)
	pass

# Stays with its caster, strikes along its length on every beat, and is done at its time.
func advance(body: Node3D, delta: float) -> bool:
	var beam: SpellBody = body as SpellBody
	beam.reseat()
	_lay(beam)
	if beam.clock >= beam.beat_at:
		beam.beat_at += beat
		var wide: float = thick * beam.part.size
		beam.arm(beam.part.share, Vector3(wide, wide, beam.flown), true,
				Vector3(0.0, 0.0, -beam.flown * 0.5))
	beam.clock += delta
	return beam.clock >= beam.part.lasts()

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Works out how long the beam is now (its body's `flown`): its reach, or as far as the first
# thing solid in its way; and makes its form that long.
func _lay(beam: SpellBody) -> void:
	var far: Vector3 = beam.global_position + beam.way * beam.part.span()
	var stopped: PhysicsIntersectRayResult3D = SpaceQuery.ray(beam.get_world_3d(),
			beam.global_position, far, PhysicsLayers.WORLD)
	beam.flown = beam.global_position.distance_to(stopped.get_position()) if stopped != null \
			else beam.part.span()
	beam.girth = Vector3(beam.part.size, beam.part.size, beam.flown)
	pass
