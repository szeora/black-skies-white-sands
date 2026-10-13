class_name PhasePlayer
extends State

# The acting ally's turn (SOURCE.md, The turn): one Action, and the follow-up when that Action
# earns one, then the turn ends on its own once what was given has played out.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_player: State = null
@export var after_end: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Wakes the controller on the acting ally.
func enter() -> void:
	(actor as Battle).controller.begin_turn((machine as TurnCycle).current)
	pass

# Puts the controller to sleep and closes the turn.
func exit() -> void:
	(actor as Battle).controller.sleep()
	(machine as TurnCycle).close_turn()
	pass

# Waits while the player acts, and moves on once the unit has taken every Action its turn allows
# and the last has played out, or once the unit falls.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	var cycle: TurnCycle = machine as TurnCycle
	var unit: Entity = cycle.current
	if battle.runner.busy():
		return next_state
	elif battle.verdict() >= 0:
		return after_end
	elif unit == null or not unit.alive() or cycle.taken >= cycle.allowed():
		return after_player
	return next_state
