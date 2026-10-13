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

const ECHO_SHARE: float = 0.5
const REGROWN: StringName = &"regrown"
const CALLED: StringName = &"called"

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
var taken: int = 0
var follow_up: bool = false

var _queue: Array[Entity] = []
var _rest: float = 0.0
var _stirred: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A copy of the roll sorted into turn order, fastest first, every creature right after whoever
# called it (SOURCE.md, Creation's Summon), and nobody who takes no turns (a decoy).
static func ordered(roll: Array[Entity]) -> Array[Entity]:
	var sorted: Array[Entity] = []
	for one: Entity in roll:
		if one.takes_turns() and (one.master == null or not roll.has(one.master)):
			sorted.append(one)
	sorted.sort_custom(TurnCycle._before)
	for one: Entity in roll:
		if one.takes_turns() and one.master != null and roll.has(one.master):
			var at: int = sorted.find(one.master)
			while at + 1 < sorted.size() and sorted[at + 1].master == one.master:
				at += 1
			sorted.insert(at + 1, one)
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

# Zeroes every pause and has the runner act nothing out, which is what skipping the staging does.
func rush() -> void:
	if battle != null:
		battle.runner.instant = true
	turn_pause = 0.0
	action_pause = 0.0
	enemy_pause = 0.0
	march_time = 0.0
	victory_pause = 0.0
	_rest = 0.0
	pass

# Notes an Action the acting unit has taken this turn, as it is given.
func note_taken() -> void:
	taken += 1
	pass

# Gives the acting unit the turn's one follow-up (SOURCE.md, The turn), which only its first
# Action earns: a follow-up never earns another.
func earn_follow_up() -> void:
	if taken == 1:
		follow_up = true
	pass

# How many Actions the acting unit may take this turn: its own (a boss's two), and the follow-up
# when its first Action earned one.
func allowed() -> int:
	if current == null:
		return 0
	return current.actions_per_turn() + (1 if follow_up else 0)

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

# Starts a round: everyone alive re-sorted into turn order (whoever was sent to the end of it
# last), nobody yet struck by anyone this round, and, as the fight opens, what everyone's rules
# do then.
func open_round() -> void:
	round_number += 1
	_queue = TurnCycle.ordered(battle.units())
	for unit: Entity in battle.everyone():
		unit.acts_last = false
		unit.struck_by.clear()
		unit.remember_round()
	round_opened.emit(round_number)
	queue_changed.emit(queue())
	if round_number == 1:
		for unit: Entity in battle.units():
			for one: Rule in unit.rules():
				battle.runner.react(one.on_fight_opened(unit, battle))
	_regrow()
	pass

# Brings a fallen creature back as a round opens, at a share of its Life, once a fight, for an
# owner whose creatures regrow (Regrowth).
func _regrow() -> void:
	for unit: Entity in battle.units():
		var share: float = unit.gift().regrows
		if share <= 0.0 or unit.counter(REGROWN) > 0:
			continue
		for creature: Entity in battle.servants_of(unit):
			if not creature.alive() and creature.counter(CALLED) > 0:
				unit.set_counter(REGROWN, 1)
				var made: Outcome = Outcome.natural()
				made.changes.append(StateChange.call_back(unit, creature,
						maxi(roundi(float(creature.vitals().life) * share), 1)))
				battle.runner.react(made)
				break
	pass

# Ends a round: what everyone's rules do as it closes.
func close_round() -> void:
	for unit: Entity in battle.units():
		for one: Rule in unit.rules():
			battle.runner.react(one.on_round_closed(unit, battle))
	pass

# The next living unit off the queue that takes turns, or null when the round is out.
func next_unit() -> Entity:
	while not _queue.is_empty():
		var unit: Entity = _queue.pop_front()
		if unit.alive() and unit.takes_turns():
			return unit
	return null

# Puts a unit at the head of the order, so many times over: it acts next, out of its own turn,
# which it still takes when that comes (a Summoner hurrying their creature on).
func cut_in(unit: Entity, turns: int = 1) -> void:
	if unit == null or not unit.alive():
		return
	for index: int in range(maxi(turns, 1)):
		_queue.push_front(unit)
	queue_changed.emit(queue())
	pass

# -------------------------------------------------------------------------------------------------

# Opens a turn (SOURCE.md, The pools: nothing refills on its own): Fracture takes its Power, its
# passives and the levels it wears act (Blaze, Dawn, Night), its companion bites whoever it is set
# on, what it wears for turns counts down, and a Broken unit comes back to its full poise once its
# lost turn has passed. The turn opens with nothing yet taken (`taken`) and no follow-up earned.
func open_turn(unit: Entity) -> bool:
	current = unit
	_stirred = false
	taken = 0
	follow_up = false
	unit.rallied = false
	unit.begin_turn()
	var skipping: bool = unit.skips() or (unit.titanic() and round_number % 2 == 0)
	battle.runner.react(unit.upkeep())
	battle.runner.react(unit.hunt())
	for one: Rule in unit.rules():
		battle.runner.react(one.on_turn_opened(unit, battle))
	_play_echoes(unit)
	unit.tick_conditions()
	if unit.poise <= 0 and unit.poise_most() > 0 and not unit.wears(Entity.broken_mark()):
		unit.poise = unit.poise_most()
		unit.rallied = true
	AudioManager.play_sound(&"turn")
	turn_opened.emit(unit)
	queue_changed.emit(queue())
	return not skipping

# Closes a turn, holding a beat if anything actually happened, and wearing its levels down a step
# (SOURCE.md, Elements).
func close_turn() -> void:
	var done: Entity = current
	current = null
	if done == null:
		return
	if _stirred:
		hold(turn_pause)
	if done.alive():
		for one: Rule in done.rules():
			battle.runner.react(one.on_turn_closed(done, battle))
	done.end_turn()
	done.wear_down()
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

# Plays every Action a unit has waiting to sound again (Long Echo, Refrain, Echoing Soul), each
# at half, for nothing, aimed as it was, as reactions, and forgets them; one whose mark has
# fallen, or that can no longer land, is dropped.
func _play_echoes(unit: Entity) -> void:
	var waiting: Array[Order] = unit.echo_orders.duplicate()
	unit.echo_orders.clear()
	for order: Order in waiting:
		if order.target != null and not order.target.alive():
			continue
		var again: Order = order.with_option(order.option)
		again.free = true
		again.scale = order.scale * ECHO_SHARE
		var made: Outcome = again.action.outcome(again, battle)
		if made.valid:
			made.order = null
			battle.runner.react(made)
	pass

# Notes that something happened this turn and holds a beat after the action.
func _on_settled() -> void:
	_stirred = true
	hold(action_pause)
	pass

# Turn order: whoever has just come back from being Broken first and whoever was sent to the end
# last, then initiative (Dexterity), then allies over foes, then roster order.
static func _before(a: Entity, b: Entity) -> bool:
	if a.rallied != b.rallied:
		return a.rallied
	elif a.acts_last != b.acts_last:
		return b.acts_last
	elif a.gift().acts_last != b.gift().acts_last:
		return b.gift().acts_last
	elif a.initiative != b.initiative:
		return a.initiative > b.initiative
	elif a.team != b.team:
		return a.team == Entity.Team.ALLY
	return a.rank < b.rank
