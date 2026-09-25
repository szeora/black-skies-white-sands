class_name PhaseClose
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_close: State = null
@export var after_end: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Closes the round on the cycle.
func enter() -> void:
	(machine as TurnCycle).close_round()
	pass

# Waits out the runner, then ends the battle or opens the next round.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	if battle.runner.busy():
		return next_state
	elif battle.verdict() >= 0:
		return after_end
	return after_close
