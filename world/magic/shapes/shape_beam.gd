class_name ShapeBeam
extends SpellShape

# A beam: a line of light held from the hand for its time, as long as its reach or as far as
# the first thing solid, striking everything along it every `beat` (quicker for a quicker
# beam). It stays with its caster while it lasts, turning as they turn, and it is held (its
# file's `held`; Roberto, November 2026): its caster stands rooted in a casting pose until it
# goes out, turned toward where the camera looks by no more than its `turn` a second
# (ActionCast). Several of it fan out from the hand, `spread` degrees apart.
#
# What the steps make of it builds on the beam itself (Roberto, November 2026): **several that
# rejoin** (Convergence) run out on their share of the fan to a bend (`knee` of their reach)
# and back in to where they meet (`meet` of it), the middle one straight there, each laid as
# a leg or two (`segment()`; the second leg a body of its own), and from where they meet the
# one they become, larger, runs on a beam's reach (`SpellPart.ahead`), held as they are.
# **It ends at its tip** (`end_point()`), where Calamity bursts. **It stays where it was last
# laid** (Perpetuity), let go of by the hand, striking on along its length. **It comes back
# by being drawn into the hand** (Regression), striking along what is left of it. A blow
# **shared** (Equilibrium) is divided among the foes along it at every beat.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HAND: Vector3 = Vector3(0.0, 0.1, -0.7)
const BACK_TIME: float = 0.4

# -------------------------------------------------------------------------------------------------

@export var beat: float = 0.2
@export var thick: float = 0.8
@export var knee: float = 0.3

# =================================================================================================
# METHODS
# =================================================================================================

# How many straight legs the nth of several is laid as: two for one that bends back to where
# several rejoin, else one.
func legs_of(part: SpellPart, index: int) -> int:
	return 2 if _rejoins(part) and not is_zero_approx(_turned(part, index)) else 1

# The two ends of a leg of the nth of several, from where it comes (the caster's middle,
# facing as they face). Every one begins where its part begins: at the hand, or as far ahead
# of it as several met to become it (`SpellPart.ahead`). One of several that rejoin runs out on
# its share of the fan to its bend and back in to where they meet, the middle one straight
# there; any other runs its reach on its share of the fan.
func segment(part: SpellPart, index: int, leg: int, origin: Transform3D) -> PackedVector3Array:
	var forward: Vector3 = -origin.basis.z
	var start: Vector3 = origin * HAND + forward * part.ahead
	var turned: float = deg_to_rad(_turned(part, index))
	var way: Vector3 = forward.rotated(Vector3.UP, -turned)
	if not _rejoins(part):
		return PackedVector3Array([start, start + way * part.span()])
	var meeting: Vector3 = origin * HAND + forward * meeting_ahead(part)
	if is_zero_approx(turned):
		return PackedVector3Array([start, meeting])
	var knee_at: Vector3 = start + way * (part.span() * knee / cos(turned))
	return PackedVector3Array([start, knee_at]) if leg == 0 \
			else PackedVector3Array([knee_at, meeting])

# =================================================================================================
# HOOKS
# =================================================================================================

# The nth of several leaves the hand turned its share of the fan.
func arrange(part: SpellPart, index: int, origin: Transform3D, _aim: Node3D) -> Transform3D:
	var turned: float = _turned(part, index)
	return Transform3D(origin.basis.rotated(Vector3.UP, -deg_to_rad(turned)), origin * HAND)

# Its look is drawn as long as the beam reaches.
func form_size(part: SpellPart) -> Vector3:
	return Vector3(part.size, part.size, part.span())

# Every leg the nth of several is laid as, each as long as it runs.
func pieces(part: SpellPart, index: int, origin: Transform3D) -> Array[Transform3D]:
	var found: Array[Transform3D] = []
	for leg: int in range(legs_of(part, index)):
		var ends: PackedVector3Array = segment(part, index, leg, origin)
		var length: float = maxf(ends[0].distance_to(ends[1]), 0.001)
		var facing: Basis = Basis.looking_at((ends[1] - ends[0]) / length)
		found.append(Transform3D(facing * Basis.from_scale(Vector3(part.size, part.size,
				length)), ends[0]))
	return found

# Several of it meet this far ahead of the hand, where the one they become begins: `meet` of
# their reach past where they begin.
func meeting_ahead(part: SpellPart) -> float:
	return part.ahead + part.span() * meet

# Where several of it meet: that far ahead of the hand.
func meeting_point(part: SpellPart, origin: Transform3D, _aim: Node3D) -> Vector3:
	return origin * HAND - origin.basis.z * meeting_ahead(part)

# It ends at its tip.
func end_point(body: Node3D) -> Vector3:
	var beam: SpellBody = body as SpellBody
	return beam.global_position + beam.way * beam.flown

# Lays the beam out and takes its form; one of several that rejoin has its second leg made, and
# is where they meet at once, so the one they become is held from the hand as soon as they all
# are.
func begin(body: Node3D) -> void:
	var beam: SpellBody = body as SpellBody
	beam.clock = 0.0
	beam.beat_at = 0.0
	beam.pierces = true
	if beam.gathering != null and beam.leg == 0 and legs_of(beam.part, beam.place) > 1:
		beam.bend()
	_lay(beam)
	beam.take_form(look)
	if beam.gathering != null:
		beam.gathering.arrive(beam)
	pass

# Stays with its caster, strikes along its length on every beat, and is done at its time.
func advance(body: Node3D, delta: float) -> bool:
	var beam: SpellBody = body as SpellBody
	beam.reseat()
	_lay(beam)
	if beam.clock >= beam.beat_at:
		beam.beat_at += beat / maxf(beam.part.speed, 0.01)
		_strike(beam, beam.part.share)
	beam.clock += delta
	return beam.clock >= beam.part.lasts()

# It is drawn back into the hand, striking again along what is left of it.
func turn_back(body: Node3D) -> bool:
	var beam: SpellBody = body as SpellBody
	beam.clock = 0.0
	beam.beat_at = 0.0
	return true

# One tick of being drawn back: as long as the share of its time left, striking on its beats;
# back once none is left.
func come_back(body: Node3D, delta: float) -> bool:
	var beam: SpellBody = body as SpellBody
	beam.reseat()
	_lay(beam)
	var left: float = 1.0 - clampf(beam.clock / BACK_TIME, 0.0, 1.0)
	beam.flown *= left
	beam.girth.z = beam.flown
	if beam.clock >= beam.beat_at:
		beam.beat_at += beat / maxf(beam.part.speed, 0.01)
		_strike(beam, beam.part.share)
	beam.clock += delta
	return beam.clock >= BACK_TIME

# A beam that stays on stays as itself.
func stays_as_itself() -> bool:
	return true

# It stays where it was last laid, let go of by the hand, as itself.
func stay(body: Node3D) -> bool:
	(body as SpellBody).held = false
	return true

# A beat of it staying: a blow along its length.
func strike_on(body: Node3D) -> bool:
	var beam: SpellBody = body as SpellBody
	_strike(beam, beam.part.linger_share)
	return true

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How many degrees the nth of several is turned from the middle of the fan.
func _turned(part: SpellPart, index: int) -> float:
	return (float(index) - float(part.count - 1) * 0.5) * spread

# Whether several of it rejoin: they are several, and they join.
func _rejoins(part: SpellPart) -> bool:
	return part.joins != null and part.count > 1

# Works out where one leg of the beam runs now and how long it is (its body's `flown`): the
# leg's whole length, or as far as the first thing solid in its way; and stands the body at
# the leg's start, facing along it, its form that long.
func _lay(beam: SpellBody) -> void:
	var ends: PackedVector3Array = segment(beam.part, beam.place, beam.leg, beam.origin)
	var length: float = maxf(ends[0].distance_to(ends[1]), 0.001)
	var heading: Vector3 = (ends[1] - ends[0]) / length
	var stopped: PhysicsIntersectRayResult3D = SpaceQuery.ray(beam.get_world_3d(), ends[0],
			ends[1], PhysicsLayers.WORLD)
	beam.flown = ends[0].distance_to(stopped.get_position()) if stopped != null else length
	beam.global_transform = Transform3D(Basis.looking_at(heading) if absf(heading.y) < 0.99
			else beam.global_basis, ends[0])
	beam.way = heading
	beam.girth = Vector3(beam.part.size, beam.part.size, beam.flown)
	pass

# One blow along the beam's length at a share, divided among the foes along it when its blow
# is shared.
func _strike(beam: SpellBody, portion: float) -> void:
	var wide: float = thick * beam.part.size
	beam.strike_along(portion, Vector3(wide, wide, beam.flown),
			Vector3(0.0, 0.0, -beam.flown * 0.5))
	pass
