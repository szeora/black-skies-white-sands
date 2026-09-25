class_name PhaseFinish
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

var _clock: float = 0.0
var _closed: bool = false

# =================================================================================================
# HOOKS
# =================================================================================================

# Puts the controller to sleep and plays the victory beat.
func enter() -> void:
	var battle: Battle = actor as Battle
	battle.controller.sleep()
	battle.hail()
	_clock = 0.0
	_closed = (machine as TurnCycle).victory_pause <= 0.0
	if _closed:
		battle.finish()
	pass

# Holds the field for the victory pause, then closes the battle.
func process(delta: float) -> State:
	if _closed:
		return next_state
	_clock += delta
	if _clock < (machine as TurnCycle).victory_pause:
		return next_state
	_closed = true
	(actor as Battle).finish()
	return next_state

# The end of a battle cannot be cut short.
func interruptible() -> bool:
	return false
