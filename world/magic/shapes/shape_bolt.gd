class_name ShapeBolt
extends SpellShape

# A bolt: it leaves the hand and flies the way its caster faces, striking what it meets. It is
# over when it strikes (unless it passes through), when it has gone its reach, or when
# something solid stops it. Several of it fan out from the hand, `spread` degrees apart. One
# that seeks turns toward what it was cast at as it flies. Coming back, it turns for its caster
# and strikes again on its way.
#
# Several that join (Convergence) curve in to where they meet (`meeting_point()`: on the way to
# what the spell was cast at, `meet` of the way there, or `meet` of their reach ahead) and end
# there, the one they become flying on toward it. A blow shared (Equilibrium) is divided among
# the foes in its path as it is cast.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HAND: Vector3 = Vector3(0.0, 0.1, -0.7)
const BACK: float = 1.0
const TURN_BACK: float = 12.0
const GATHER: float = 8.0
const ARRIVE: float = 0.75
const GATHER_REACH: float = 1.5
const SEEK_REACH: float = 18.0

# -------------------------------------------------------------------------------------------------

@export var box: Vector3 = Vector3(0.8, 0.8, 0.8)

# =================================================================================================
# METHODS
# =================================================================================================

# The share of the spell's blow one of it lands: its part's, divided among the foes in the path
# it is cast along (its width, its reach ahead) when its blow is shared.
func path_share(bolt: SpellBody) -> float:
	var span: float = bolt.part.span()
	return bolt.shared_in(bolt.part.share, Vector3(bolt.box.x, bolt.box.y, span),
			Vector3(0.0, 0.0, -span * 0.5))

# =================================================================================================
# HOOKS
# =================================================================================================

# The nth of several leaves the hand turned its share of the fan.
func arrange(part: SpellPart, index: int, origin: Transform3D, _aim: Node3D) -> Transform3D:
	var turned: float = (float(index) - float(part.count - 1) * 0.5) * spread
	return Transform3D(origin.basis.rotated(Vector3.UP, -deg_to_rad(turned)), origin * HAND)

# Several of it meet on the way to what the spell was cast at, `meet` of the way there, when
# that is within its reach; else `meet` of its reach straight ahead.
func meeting_point(part: SpellPart, origin: Transform3D, aim: Node3D) -> Vector3:
	var hand: Vector3 = origin * HAND
	if is_instance_valid(aim):
		var toward: Vector3 = aim.global_position + Vector3.UP * SpellBody.HIGH - hand
		if toward.length() <= part.span():
			return hand + toward * meet
	return hand - origin.basis.z * part.span() * meet

# Takes its size and its form, chooses what it goes for, and opens the hit box, its blow
# divided among the foes in its path when it is shared.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	bolt.flown = 0.0
	bolt.landed_once = false
	bolt.goal = null
	if bolt.gathering == null and bolt.part.seeks > 0.0:
		bolt.goal = bolt.target if is_instance_valid(bolt.target) \
				else bolt.fresh_foe(SEEK_REACH)
	bolt.box = box * bolt.part.size
	bolt.girth = form_size(bolt.part) * bolt.slimness()
	bolt.take_form(look)
	bolt.arm(path_share(bolt))
	pass

# Flies a tick, turning toward what it goes for if it seeks, or curving in to where the several
# it joins meet; done when it has struck, gone its reach, been stopped, or come where they meet.
func advance(body: Node3D, delta: float) -> bool:
	var bolt: SpellBody = body as SpellBody
	if bolt.landed_once and not bolt.pierces:
		return true
	if bolt.gathering != null:
		var meeting: Vector3 = bolt.gathering.point()
		_turn(bolt, meeting, GATHER * delta)
		var on: bool = bolt.fly(delta, false)
		bolt.flown += bolt.speed * delta
		var to_go: Vector3 = meeting - bolt.global_position
		return not on or to_go.length() <= ARRIVE or bolt.way.dot(to_go) < 0.0 \
				or bolt.flown >= bolt.part.span() * GATHER_REACH
	var going: bool = is_instance_valid(bolt.goal)
	if going:
		_turn(bolt, bolt.middle_of(bolt.goal), bolt.part.seeks * delta)
	var free: bool = bolt.fly(delta, not going)
	bolt.flown += bolt.speed * delta
	return not free or bolt.flown >= bolt.part.span()

# It struck something: it has landed, and lets go of what it was going for once that is
# struck, to fly on rather than turn back on it.
func on_hit(body: Node3D, hurt: Area3D) -> void:
	var bolt: SpellBody = body as SpellBody
	bolt.landed_once = true
	if is_instance_valid(bolt.goal) and hurt.get_parent() == bolt.goal:
		bolt.goal = null
	pass

# Turns for its caster, its hit box opened anew so that it strikes again on the way.
func turn_back(body: Node3D) -> bool:
	var bolt: SpellBody = body as SpellBody
	bolt.goal = bolt.caster
	bolt.flown = 0.0
	bolt.take_form(look)
	bolt.arm(bolt.part.share)
	return true

# Flies a tick toward its caster; back once it is within arm's reach, stopped, or gone twice
# its reach.
func come_back(body: Node3D, delta: float) -> bool:
	var bolt: SpellBody = body as SpellBody
	if not is_instance_valid(bolt.goal):
		return true
	var home: Vector3 = bolt.middle_of(bolt.goal)
	_turn(bolt, home, TURN_BACK * delta)
	var free: bool = bolt.fly(delta, false)
	bolt.flown += bolt.speed * delta
	return not free or bolt.global_position.distance_to(home) <= BACK \
			or bolt.flown >= bolt.part.span() * 2.0

# Closes the hit box.
func end(body: Node3D) -> void:
	(body as SpellBody).disarm()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Turns the bolt so much of the way toward a point, from none of it to all.
func _turn(bolt: SpellBody, point: Vector3, how_far: float) -> void:
	var toward: Vector3 = (point - bolt.global_position).normalized()
	bolt.head(bolt.way.slerp(toward, minf(how_far, 1.0)) if bolt.way.dot(toward) > -0.99
			else toward)
	pass
