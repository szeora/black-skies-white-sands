class_name PhaseRound
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_round: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Opens the round on the cycle.
func enter() -> void:
	(machine as TurnCycle).open_round()
	pass

# Falls straight through to the first turn.
func process(_delta: float) -> State:
	return after_round
