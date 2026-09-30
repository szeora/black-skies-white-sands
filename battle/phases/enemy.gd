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

# The enemy's turn: the next step of what it declared (or what takes its place), committed, and
# the step taken off, again until none is left; a unit that declared nothing plans until nothing
# is worth doing.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	var cycle: TurnCycle = machine as TurnCycle
	var unit: Entity = cycle.current
	if battle.runner.busy():
		return next_state
	elif battle.verdict() >= 0:
		return after_end
	elif unit == null or not unit.alive():
		return after_enemy
	elif cycle.resting():
		return next_state
	var plan: Outcome = unit.tactics().plan(unit, battle)
	if plan == null:
		unit.declared.clear()
		return after_enemy
	if not unit.declared.is_empty():
		unit.declared.pop_front()
	battle.commit(plan)
	return next_state
