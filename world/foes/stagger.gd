class_name FoeStagger
extends FoeState

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var time: float = 0.5

# -------------------------------------------------------------------------------------------------

var _clock: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Reels from a blow: knocked back from where it came.
func enter() -> void:
	_clock = 0.0
	var away: Vector3 = Walker.flat(foe.global_position - foe.blow_from)
	away = away.normalized() if away.length() > 0.01 else foe.global_basis.z
	foe.velocity = Vector3(away.x * Foe.KNOCK, foe.velocity.y, away.z * Foe.KNOCK)
	foe.body.play_motion(&"hit")
	pass

# Reels for its time, the knock running out, then takes up the fight again.
func physics(delta: float) -> State:
	_clock += delta
	foe.step(Vector3.ZERO, delta)
	return chase if _clock >= time else null
