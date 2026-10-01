class_name PhaseEnemy
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_enemy: State = null
@export var after_end: State = null

var _taken: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Holds for the enemy pause, so their turn is watchable, and counts its actions from none.
func enter() -> void:
	var cycle: TurnCycle = machine as TurnCycle
	cycle.hold(cycle.enemy_pause)
	_taken = 0
	pass

# Closes the turn.
func exit() -> void:
	(machine as TurnCycle).close_turn()
	pass

# The enemy's turn: the next step of what it declared (or what takes its place), committed, and
# the step taken off, again until none is left; a unit that declared nothing plans until nothing
# is worth doing. Either way it takes no more actions than a turn may be declared with
# (Tactics.STEPS_MOST), so an action that costs nothing can never hold the turn for ever.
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
	var plan: Outcome = unit.tactics().plan(unit, battle) if _taken < Tactics.STEPS_MOST \
			else null
	if plan == null:
		unit.declared.clear()
		return after_enemy
	if not unit.declared.is_empty():
		unit.declared.pop_front()
	_taken += 1
	battle.commit(plan)
	return next_state
