class_name SpellGathering
extends RefCounted

# Several of a part of a spell closing on one point and becoming one, larger (Convergence:
# SpellPart.joins; Roberto, November 2026: three beams rejoin as a larger beam). A casting has
# one for each part whose several join, in each making of it (SpellCasting.gathering_for()):
# however many of the part that making makes (`expected`, SpellPlan.many_of()) come to it as
# they begin (`join()`), each saying where its shape would have them meet; they meet at the
# middle of those (`point()`), so siblings meet where their shape says and the bursts of three
# bolts where the three ended. Each goes there its shape's way (a bolt curves in, a circle
# slides, a beam is laid bent) and says when it is there or has ended on the way (`arrive()`);
# once every one that came has, and none is still to come, the one they become is made there
# (SpellBody.cast_joined(): held from the hand, for a beam), facing on toward what the spell
# was cast at. One still to come is waited for no longer than `WAIT`, counted by those that
# wait (`wait()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WAIT: float = 1.5

# -------------------------------------------------------------------------------------------------

var part: SpellPart = null
var expected: int = 0
var lineage: int = 0
var came: Array[SpellBody] = []
var points: PackedVector3Array = PackedVector3Array()
var done: bool = false

# -------------------------------------------------------------------------------------------------

var plan: SpellPlan = null
var caster: Walker = null
var target: Node3D = null
var room: Node = null
var lesser: float = 1.0
var aside: float = 0.0
var facing: Basis = Basis.IDENTITY
var tally: Array[Node3D] = []
var casting: SpellCasting = null

var _arrived: Array[SpellBody] = []
var _waited: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# A gathering of so many of a part, in one making of a casting.
func _init(of: SpellPart, many: int, making: int) -> void:
	part = of
	expected = many
	lineage = making
	pass

# One of the several has begun, and says where its shape would have them meet; the first to
# come gives what the one they become is cast with.
func join(body: SpellBody, meeting: Vector3) -> void:
	if came.has(body):
		return
	if came.is_empty():
		plan = body.plan
		caster = body.caster
		target = body.target
		room = body.get_parent()
		lesser = body.lesser
		aside = body.aside
		facing = body.origin.basis
		tally = body.struck
		casting = body.casting
	came.append(body)
	points.append(meeting)
	pass

# Where the several meet: the middle of where each would have them meet.
func point() -> Vector3:
	var sum: Vector3 = Vector3.ZERO
	for meeting: Vector3 in points:
		sum += meeting
	return sum / float(maxi(points.size(), 1))

# Whether every one of the several has come, or the first has waited long enough for the rest.
func closed() -> bool:
	return came.size() >= expected or _waited >= WAIT

# One of the several waits a tick for the rest to come.
func wait(delta: float) -> void:
	_waited += delta
	pass

# One of the several is where they meet, or ended on its way: once every one that came is,
# and none is still to come, the one they become is made.
func arrive(body: SpellBody) -> void:
	if done or not came.has(body) or _arrived.has(body):
		return
	_arrived.append(body)
	if closed() and _arrived.size() >= came.size():
		done = true
		SpellBody.cast_joined(self)
	pass
