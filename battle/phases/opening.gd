class_name PhaseOpening
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_opening: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Holds while both sides march on from the wings.
func enter() -> void:
	var cycle: TurnCycle = machine as TurnCycle
	cycle.hold((actor as Battle).open_stage())
	pass

# Waits out the march, then starts the first round.
func process(_delta: float) -> State:
	if (machine as TurnCycle).resting():
		return next_state
	return after_opening
