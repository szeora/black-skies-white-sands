class_name FoeCircle
extends FoeState

# Standing off from its prey while it waits its turn: it keeps its temper's `ring` from them,
# and by its temper's `flank` walks round them one way or the other instead of standing, so a
# band surrounds the party rather than queue in front of it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TIME: Vector2 = Vector2(0.6, 1.4)

# -------------------------------------------------------------------------------------------------

var _left: float = 0.0
var _side: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Chooses how long to stand off, and whether to walk round its prey and which way.
func enter() -> void:
	var rolls: RandomNumberGenerator = foe.band.rolls
	_left = rolls.randf_range(TIME.x, TIME.y)
	_side = 0.0
	if rolls.randf() < foe.temper.flank:
		_side = 1.0 if rolls.randf() < 0.5 else -1.0
	pass

# Keeps its distance, walking round its prey, for its time; then thinks again.
func physics(delta: float) -> State:
	var prey: Walker = foe.target
	_left -= delta
	if _left <= 0.0 or prey == null or not is_instance_valid(prey) or prey.down \
			or not foe.fighting():
		return chase
	var toward: Vector3 = Walker.flat(prey.global_position - foe.global_position)
	var way: Vector3 = toward.normalized()
	var keep_off: float = clampf(toward.length() - foe.temper.ring, -1.0, 1.0)
	foe.face(prey.global_position, delta)
	foe.step((way * keep_off + way.cross(Vector3.UP) * _side) * foe.band.walk_speed * 2.0,
			delta)
	return null
