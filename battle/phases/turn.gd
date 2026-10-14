class_name PhaseTurn
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_ally: State = null
@export var after_foe: State = null
@export var after_queue: State = null
@export var after_end: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes the next unit off the queue and sends the turn to the player, or to the AI for a foe and
# for a creature, which acts on its own (SOURCE.md, Creation's Summon).
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	var cycle: TurnCycle = machine as TurnCycle
	if battle.runner.busy() or cycle.resting():
		return next_state
	elif battle.verdict() >= 0:
		return after_end

	var unit: Entity = cycle.next_unit()
	if unit == null:
		return after_queue
	if not cycle.open_turn(unit):
		cycle.close_turn()
		return next_state
	return after_ally if unit.team == Entity.Team.ALLY and unit.summon == null else after_foe
