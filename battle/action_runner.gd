class_name ActionRunner
extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal began(outcome: Outcome)
signal stepped(step: Step)
signal struck(blow: Hit)
signal felled(unit: Entity)
signal broke(unit: Entity)
signal flowed(flow: PoolChange)
signal checked(gate: CheckGate)
signal weathered(weather: HazardChange)
signal ended(outcome: Outcome)
signal settled()

# -------------------------------------------------------------------------------------------------

const BLOW_TIME: float = 0.25
const TELL_TIME: float = 0.9
const FELL_TIME: float = 0.5
const TICK_TIME: float = 0.25
const SETTLE_LIMIT: int = 4096
const SHAKEN: Condition = preload("res://characters/conditions/shaken.tres")
const UNNERVED: Condition = preload("res://characters/conditions/unnerved.tres")
const NERVE_SHARE: int = 3
const BROKEN: Condition = preload("res://characters/conditions/broken.tres")
const BREAK_TINT: Color = Color(1.0, 0.55, 0.3)

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _formation: Formation = null
var _rolls: RandomNumberGenerator = null
var _stack: Array[ActionJob] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the runner to a battle, its formation and its seeded RNG.
func setup(battle: Battle) -> void:
	_battle = battle
	_formation = battle.formation
	_rolls = battle.rolls
	pass

# -------------------------------------------------------------------------------------------------

# Queues a chosen action, charging its cost to the actor before anything plays.
func push(outcome: Outcome) -> void:
	if not outcome.valid:
		return
	if outcome.order != null:
		outcome.order.actor.spend(outcome.cost, outcome.order.action.spell)
		if outcome.order.action.ends_turn:
			outcome.order.actor.drain()
		if outcome.order.action is Attack:
			outcome.order.actor.notes[&"attacked"] = true
	_stack.push_back(ActionJob.of(outcome))
	began.emit(outcome)
	pass

# Queues a free reaction, which costs nothing and is dropped if it would do nothing.
func react(outcome: Outcome) -> void:
	if outcome == null or not outcome.valid or outcome.barren():
		return
	_stack.push_back(ActionJob.of(outcome))
	began.emit(outcome)
	pass

# Whether anything is still playing out.
func busy() -> bool:
	return not _stack.is_empty()

# Runs the whole stack to the end at once, for headless play and the probes.
func resolve_all() -> void:
	var guard: int = 0
	while busy() and guard < SETTLE_LIMIT:
		_advance(TICK_TIME)
		guard += 1
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Steps the stack one frame while there is anything on it.
func _process(delta: float) -> void:
	if not busy():
		return
	_advance(delta)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Steps the top job, and pops it once it is done.
func _advance(delta: float) -> void:
	var job: ActionJob = _stack.back()
	match job.beat:
		ActionJob.Beat.EFFECT:
			_effect(job, delta)
		ActionJob.Beat.MOURN:
			_mourn(job, delta)
	if not job.is_done():
		return
	_stack.erase(job)
	ended.emit(job.outcome)
	if not busy():
		settled.emit()
	pass

# -------------------------------------------------------------------------------------------------

# One job's main beat: move, play the animation, then apply once the animation is out.
func _effect(job: ActionJob, delta: float) -> void:
	if job.outcome.barren():
		job.halt()
		return
	if not job.moved:
		job.moved = true
		_move(job.outcome)
		job.wind = maxf(_enact(job.outcome), TELL_TIME if job.outcome.order != null
				else BLOW_TIME)
	job.clock += delta
	if job.clock < job.wind:
		return
	job.mourn = _apply(job.outcome)
	if job.mourn:
		job.beat = ActionJob.Beat.MOURN
		job.clock = 0.0
		return
	job.halt()
	pass

# Plays the actor's animation for the action and returns how long to wait.
func _enact(outcome: Outcome) -> float:
	var order: Order = outcome.order
	if order == null or order.actor == null:
		return BLOW_TIME
	return order.actor.play_action(order.action)

# Walks every step, refusing what a steadfast unit resists, and lets watchers react.
func _move(outcome: Outcome) -> void:
	for step: Step in outcome.steps:
		if not step.unit.alive():
			continue
		elif step.forced and step.unit.steadfast():
			_rebuff(step.unit)
			continue
		_formation.place(step.unit, step.to)
		stepped.emit(step)
		for other: Entity in _battle.units():
			if other != step.unit:
				_each(other, func(one: Rule) -> Outcome: return one.on_move_seen(other, step, _battle))
	pass

# The refusal of a forced step, and whatever a condition pays for holding ground.
func _rebuff(unit: Entity) -> void:
	unit.show_popup("UNMOVED", Entity.POP_TINT)
	for one: Condition in unit.worn():
		if one.rebuff > 0:
			var made: Outcome = Outcome.natural()
			made.flows.append(PoolChange.restore(unit, Vitals.Pool.POWER, one.rebuff))
			react(made)
	pass

# Queues the reaction every one of a unit's live rules gives back from a hook.
func _each(unit: Entity, hook: Callable) -> void:
	for one: Rule in unit.rules():
		react(hook.call(one) as Outcome)
	pass

# The one place the world actually changes: blows, pools, conditions, hazards, loot, gates.
func _apply(outcome: Outcome) -> bool:
	var touched: Array[Entity] = []
	for blow: Hit in outcome.blows:
		if not blow.target.alive():
			continue
		blow.roll(_rolls)
		blow.target.wound(blow.amount)
		_wear_poise(blow)
		touched.append(blow.target)
		struck.emit(blow)
		_answer(blow)
	for flow: PoolChange in outcome.flows:
		if flow.unit.alive():
			_pour(flow)
			touched.append(flow.unit)
	for charm: ConditionChange in outcome.effects:
		if not charm.unit.alive():
			continue
		if charm.lifted:
			charm.unit.lift(charm.condition)
		else:
			charm.unit.adorn(charm.condition, charm.turns)
	for sky: HazardChange in outcome.weathers:
		sky.area.set_hazard(sky.hazard, sky.rounds, sky.source)
		weathered.emit(sky)
	for gain: Reward in outcome.gains:
		_take(gain)
	for echo: DelayedAction in outcome.echoes:
		echo.unit.echoes.append(echo)
	var mourned: bool = false
	for gate: CheckGate in outcome.gates:
		gate.roll(_rolls)
		checked.emit(gate)
		for one: SkillCheck in gate.checks:
			if one.critical:
				_each(one.actor, func(rule: Rule) -> Outcome:
						return rule.on_check_won(one.actor, one, _battle))
		var branch: Outcome = gate.then if gate.landed else gate.otherwise
		_move(branch)
		mourned = _apply(branch) or mourned
	for unit: Entity in touched:
		if unit.alive() or unit.down:
			continue
		elif unit.can_spare():
			unit.survive_at_one()
			continue
		_fell(unit)
		mourned = true
	return mourned

# What a landed blow sets off: the target's rules, then the striker's, then criticals.
func _answer(blow: Hit) -> void:
	if blow.missed:
		blow.target.show_popup("MISS", Entity.POP_TINT)
		return
	elif blow.amount <= 0:
		return
	blow.target.clear_unhurt_states()
	_each(blow.target, func(one: Rule) -> Outcome: return one.on_struck(blow.target, blow, _battle))
	if blow.source == null or blow.reflex:
		return
	if not blow.target.alive():
		blow.source.notes[&"downed"] = true
	_each(blow.source, func(one: Rule) -> Outcome:
			return one.on_hit_landed(blow.source, blow, _battle))
	if blow.critical:
		_each(blow.source, func(one: Rule) -> Outcome:
				return one.on_critical(blow.source, blow, _battle))
	pass

# Banks a reward into the party's bag, or takes a spent item out of it.
func _take(gain: Reward) -> void:
	if gain.lost and gain.item != null:
		_battle.inventory.remove(gain.item)
		return
	if gain.item != null:
		_battle.inventory.stow(gain.item)
	if gain.currency > 0:
		var much: int = gain.currency
		if gain.from != null:
			much = mini(much, gain.from.purse)
			gain.from.purse -= much
		_battle.inventory.earn(much)
	pass

# Moves a pool and notices the moment a unit's essence runs out.
func _pour(flow: PoolChange) -> void:
	var calm: bool = flow.unit.essence > 0
	flow.unit.flow(flow.pool, flow.amount)
	flowed.emit(flow)
	if calm and flow.unit.essence == 0 and flow.unit.vitals().essence > 0:
		_unhinge(flow.unit)
	if flow.pool == Vitals.Pool.LIFE and flow.amount < 0:
		flow.unit.clear_unhurt_states()
	pass

# What a broken mind costs: foes lose Life and nerve, companions take a lasting condition.
func _unhinge(unit: Entity) -> void:
	if unit.team == Entity.Team.FOE:
		var made: Outcome = Outcome.natural()
		made.flows.append(PoolChange.drain(unit, Vitals.Pool.LIFE,
				floori(unit.life / float(NERVE_SHARE))))
		made.effects.append(ConditionChange.upon(unit, UNNERVED))
		react(made)
		return
	var broken: Condition = SHAKEN
	for one: Rule in unit.rules():
		if one.break_condition(unit) != null:
			broken = one.break_condition(unit)
	unit.adorn(broken, broken.turns)
	pass

# What a landed blow costs a Nightmare's poise: one for striking its weakness, one for coming
# from a Flank, one for a critical. With none left it is Broken: it loses its next turn and takes
# half again the damage until then.
func _wear_poise(blow: Hit) -> void:
	var mark: Entity = blow.target
	if blow.missed or mark.poise <= 0 or not mark.alive() or mark.wears(BROKEN):
		return
	var wear: int = 0
	var deed: OffensiveAction = blow.deed as OffensiveAction
	if deed != null and mark.affinity(deed.kind) > 1.0:
		wear += 1
	if blow.source != null and blow.source.area != null \
			and blow.source.area.row == BattleArea.Row.FLANK:
		wear += 1
	if blow.critical:
		wear += 1
	if wear <= 0:
		return
	mark.poise = maxi(mark.poise - wear, 0)
	if mark.poise > 0:
		mark.show_popup("POISE -%d" % wear, BREAK_TINT)
		return
	mark.adorn(BROKEN, BROKEN.turns)
	mark.show_popup("BROKEN", BREAK_TINT)
	broke.emit(mark)
	pass

# Holds a beat over whoever just went down before the job ends.
func _mourn(job: ActionJob, delta: float) -> void:
	job.clock += delta
	if job.clock >= FELL_TIME:
		job.halt()
	pass

# Puts a unit down once, and lets everyone standing with them react.
func _fell(unit: Entity) -> void:
	if unit.down:
		return
	unit.down = true
	felled.emit(unit)
	for other: Entity in _battle.units():
		if other.area == unit.area and not other.hostile(unit):
			_each(other, func(one: Rule) -> Outcome: return one.on_ally_fell(other, unit, _battle))
	pass
