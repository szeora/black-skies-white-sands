class_name ActionStagger
extends ActionState

# Reeling from a blow: knocked back from where it came, the legs held and whatever the walker
# was doing cut short, for a moment.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var time: float = 0.375
@export var knock: float = 6.0
@export var clip: StringName = &"hit"

# -------------------------------------------------------------------------------------------------

var _clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# A walker reeling takes no press.
func holds_legs() -> bool:
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Recoils from where the blow came, the legs stopped.
func enter() -> void:
	_clock = 0.0
	walker.pace_share = 0.0
	var away: Vector3 = Walker.flat(walker.global_position - walker.blow_from)
	if away.length() > 0.01 and not walker.airborne:
		away = away.normalized() * knock
		walker.velocity = Vector3(away.x, walker.velocity.y, away.z)
	walker.show_action(clip, time)
	pass

# Gives the legs their pace back.
func exit() -> void:
	walker.pace_share = 1.0
	walker.stop_action()
	pass

# Reels for its time.
func physics(delta: float) -> State:
	_clock += delta
	return waiting if _clock >= time else null
