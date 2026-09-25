class_name TurnCycle
extends StateMachine

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal round_opened(number: int)
signal turn_opened(unit: Entity)
signal turn_closed(unit: Entity)
signal queue_changed(queue: Array[Entity])

# -------------------------------------------------------------------------------------------------

@export var turn_pause: float = 2.0
@export var action_pause: float = 0.75
@export var enemy_pause: float = 0.75
@export var march_time: float = 1.1
@export var victory_pause: float = 1.6

# -------------------------------------------------------------------------------------------------

var battle: Battle = null
var round_number: int = 0
var current: Entity = null

var _queue: Array[Entity] = []
var _rest: float = 0.0
var _stirred: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A copy of the roll sorted into turn order, fastest first.
static func ordered(roll: Array[Entity]) -> Array[Entity]:
	var sorted: Array[Entity] = roll.duplicate()
	sorted.sort_custom(TurnCycle._before)
	return sorted

# -------------------------------------------------------------------------------------------------

# Binds the cycle to a battle and starts its phase machine.
func start(field: Battle) -> void:
	battle = field
	field.runner.settled.connect(_on_settled)
	setup(field)
	pass

# Pauses the cycle for at least this long, so beats never shorten each other.
func hold(time: float) -> void:
	_rest = maxf(_rest, time)
	pass

# Zeroes every pause, which is what skipping the staging does.
func rush() -> void:
	turn_pause = 0.0
	action_pause = 0.0
	enemy_pause = 0.0
	march_time = 0.0
	victory_pause = 0.0
	_rest = 0.0
	pass

# Whether the cycle is waiting out a pause.
func resting() -> bool:
	return _rest > 0.0

# Who is still to act this round, minus anyone who has fallen.
func queue() -> Array[Entity]:
	var living: Array[Entity] = []
	for unit: Entity in _queue:
		if unit.alive():
			living.append(unit)
	return living

# -------------------------------------------------------------------------------------------------

# Starts a round: everyone alive re-sorted into turn order.
func open_round() -> void:
	round_number += 1
	_queue = TurnCycle.ordered(battle.units())
	round_opened.emit(round_number)
	queue_changed.emit(queue())
	pass

# Ends a round by ticking every hazard on the field and stirring whatever the battleground does
# on its own.
func close_round() -> void:
	battle.runner.push(battle.formation.tick_hazards())
	battle.stir_events(round_number)
	pass

# The next living unit off the queue, or null when the round is out.
func next_unit() -> Entity:
	while not _queue.is_empty():
		var unit: Entity = _queue.pop_front()
		if unit.alive():
			return unit
	return null

# -------------------------------------------------------------------------------------------------

# Opens a turn: refills energy, pays upkeep, fires turn-start rules and any delayed action, and
# brings a Broken unit back to its full poise once its lost turn has passed.
func open_turn(unit: Entity) -> bool:
	current = unit
	_stirred = false
	unit.notes.erase(&"rallies")
	unit.begin_turn()
	unit.renew()
	var skipping: bool = unit.skips()
	battle.runner.react(unit.upkeep())
	for one: Rule in unit.rules():
		battle.runner.react(one.on_turn_start(unit, battle))
	var calls: Array[DelayedAction] = unit.echoes.duplicate()
	unit.echoes.clear()
	for echo: DelayedAction in calls:
		battle.runner.react(echo.action.echo(unit, echo, battle))
	unit.tick_conditions()
	if unit.poise <= 0 and unit.poise_most() > 0 and not unit.wears(Entity.BROKEN):
		unit.poise = unit.poise_most()
		unit.notes[&"rallies"] = true
	AudioManager.play_sound(&"turn")
	turn_opened.emit(unit)
	queue_changed.emit(queue())
	return not skipping

# Closes a turn, holding a beat if anything actually happened, keeping what Energy the unit may
# carry over, and expiring what lapsed.
func close_turn() -> void:
	var done: Entity = current
	current = null
	if done == null:
		return
	if _stirred:
		hold(turn_pause)
	var keep: int = mini(done.energy, done.carry())
	if keep > 0:
		done.notes[&"kept"] = keep
	done.expire_states()
	turn_closed.emit(done)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Counts the pause down, then steps the phase machine.
func process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	super.process(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Notes that something happened this turn and holds a beat after the action.
func _on_settled() -> void:
	_stirred = true
	hold(action_pause)
	pass

# Turn order: whoever just got back up from being Broken first, then initiative, then allies over
# foes, then roster order.
static func _before(a: Entity, b: Entity) -> bool:
	if a.notes.has(&"rallies") != b.notes.has(&"rallies"):
		return a.notes.has(&"rallies")
	elif a.initiative != b.initiative:
		return a.initiative > b.initiative
	elif a.team != b.team:
		return a.team == Entity.Team.ALLY
	return a.rank < b.rank
