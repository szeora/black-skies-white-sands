class_name MotionDown
extends MotionState

# Fallen: a walker whose Life ran out lies where it fell, takes no press and no blow, and
# strikes nothing, until whoever decides such things raises it (`Walker.rise()`).

# =================================================================================================
# HOOKS
# =================================================================================================

# Falls: laid on the ground, out of reach of blows.
func enter() -> void:
	walker.down = true
	walker.hurt_box.set_active(false)
	walker.velocity = Vector3(0.0, walker.velocity.y, 0.0)
	walker.show_fall(true)
	pass

# Gets up: on its feet and within reach of blows again.
func exit() -> void:
	walker.down = false
	walker.hurt_box.set_active(true)
	walker.show_fall(false)
	pass

# Lies still, falling only as far as the ground.
func physics(delta: float) -> State:
	walker.velocity = Vector3(0.0, walker.drop_on_ground(delta), 0.0)
	return null
