class_name ShapeBolt
extends SpellShape

# A bolt: it leaves the hand and flies the way its caster faces, striking what it meets. It is
# over when it strikes (unless it passes through), when it has gone its reach, or when
# something solid stops it. Several of it fan out from the hand, `spread` degrees apart. One
# that seeks turns toward what it was cast at as it flies, and several that close on one point
# all turn toward it. Coming back, it turns for its caster and strikes again on its way.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HAND: Vector3 = Vector3(0.0, 0.1, -0.7)
const BACK: float = 1.0
const TURN_BACK: float = 12.0
const GATHER: float = 8.0
const SEEK_REACH: float = 18.0
const LOOK_REACH: float = 0.75

# -------------------------------------------------------------------------------------------------

@export var box: Vector3 = Vector3(0.8, 0.8, 0.8)

# =================================================================================================
# HOOKS
# =================================================================================================

# The nth of several leaves the hand turned its share of the fan.
func arrange(part: SpellPart, index: int, origin: Transform3D, _aim: Node3D) -> Transform3D:
	var turned: float = (float(index) - float(part.count - 1) * 0.5) * spread
	return Transform3D(origin.basis.rotated(Vector3.UP, -deg_to_rad(turned)), origin * HAND)

# Its look is small beside its size: a shell about a heart.
func form_reach(part: SpellPart) -> Vector3:
	return Vector3.ONE * LOOK_REACH * part.size

# Takes its size and its form, chooses what it goes for, and opens the hit box.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	bolt.flown = 0.0
	bolt.landed_once = false
	bolt.goal = null
	if _seeking(bolt) > 0.0:
		bolt.goal = bolt.target if is_instance_valid(bolt.target) \
				else bolt.fresh_foe(SEEK_REACH)
	bolt.box = box * bolt.part.size
	bolt.girth = form_size(bolt.part) * bolt.slimness()
	bolt.take_form(look)
	bolt.arm(bolt.part.share)
	pass

# Flies a tick, turning toward what it goes for if it seeks; done when it has struck, gone
# its reach or been stopped.
func advance(body: Node3D, delta: float) -> bool:
	var bolt: SpellBody = body as SpellBody
	if bolt.landed_once and not bolt.pierces:
		return true
	var going: bool = is_instance_valid(bolt.goal)
	if going:
		_turn(bolt, bolt.middle_of(bolt.goal), _seeking(bolt) * delta)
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

# How hard it turns toward what it goes for, in radians a second: its part's own seeking, or,
# for several that close on one point, at least enough to bring them together.
func _seeking(bolt: SpellBody) -> float:
	var closing: float = GATHER if bolt.part.gathers and bolt.part.count > 1 else 0.0
	return maxf(bolt.part.seeks, closing)

# Turns the bolt so much of the way toward a point, from none of it to all.
func _turn(bolt: SpellBody, point: Vector3, how_far: float) -> void:
	var toward: Vector3 = (point - bolt.global_position).normalized()
	bolt.head(bolt.way.slerp(toward, minf(how_far, 1.0)) if bolt.way.dot(toward) > -0.99
			else toward)
	pass
