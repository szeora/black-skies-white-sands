class_name PhaseEnemy
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_enemy: State = null
@export var after_end: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Holds for the enemy pause, so their turn is watchable.
func enter() -> void:
	var cycle: TurnCycle = machine as TurnCycle
	cycle.hold(cycle.enemy_pause)
	pass

# Closes the turn.
func exit() -> void:
	(machine as TurnCycle).close_turn()
	pass

# The enemy's turn: plan, then commit the plan, which lets anyone holding a Defiance answer it
# first. Whatever it does spends what it declared, whether it was that deed or the declaration
# was dropped; readying a Defiance ends the turn.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	var cycle: TurnCycle = machine as TurnCycle
	var unit: Entity = cycle.current
	if battle.runner.busy() or battle.committing():
		return next_state
	elif battle.verdict() >= 0:
		return after_end
	elif unit == null or not unit.alive() or unit.held != null:
		return after_enemy
	elif cycle.resting():
		return next_state
	var plan: Outcome = unit.tactics().plan(unit, battle)
	if plan == null:
		unit.declared = null
		return after_enemy
	unit.declared = null
	battle.commit(plan)
	return next_state
