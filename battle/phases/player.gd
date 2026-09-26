class_name PhasePlayer
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_player: State = null
@export var after_end: State = null

var _asked: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Marks the turn as passed, which the HUD's End Turn button calls.
func end_turn() -> void:
	_asked = true
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wakes the controller on the acting ally.
func enter() -> void:
	_asked = false
	(actor as Battle).controller.begin_turn((machine as TurnCycle).current)
	pass

# Puts the controller to sleep and closes the turn.
func exit() -> void:
	(actor as Battle).controller.sleep()
	(machine as TurnCycle).close_turn()
	pass

# Waits while the player acts, and moves on once they pass, ready a Defiance, or have nothing
# left they can do.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	var unit: Entity = (machine as TurnCycle).current
	if battle.runner.busy() or battle.committing():
		return next_state
	elif battle.verdict() >= 0:
		return after_end
	elif _asked or unit == null or not unit.alive() or unit.held != null \
			or not battle.can_act(unit):
		return after_player
	return next_state
