class_name ActionRunner
extends Node

# The one place a fight changes. It holds a stack of jobs, one outcome each: a deed pushed by the
# player or the AI, or a reaction a rule or a turn's upkeep queues on top. Each job acts its deed
# out, then applies it — blows, pools, stacks, Conditions, spent items, checks — and gives any
# fall its own beat.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal began(outcome: Outcome)
signal struck(blow: Hit)
signal felled(unit: Entity)
signal fractured(unit: Entity)
signal flowed(flow: PoolChange)
signal dosed(dose: ElementChange)
signal checked(gate: CheckGate)
signal ended(outcome: Outcome)
signal settled()

# -------------------------------------------------------------------------------------------------

const BLOW_TIME: float = 0.25
const TELL_TIME: float = 0.9
const FELL_TIME: float = 0.5
const TICK_TIME: float = 0.25
const SETTLE_LIMIT: int = 4096
const FRACTURE_TINT: Color = Color(1.0, 0.55, 0.3)

# -------------------------------------------------------------------------------------------------

var _battle: Battle = null
var _rolls: RandomNumberGenerator = null
var _stack: Array[ActionJob] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the runner to a battle and its seeded RNG.
func setup(battle: Battle) -> void:
	_battle = battle
	_rolls = battle.rolls
	pass

# -------------------------------------------------------------------------------------------------

# Queues a chosen deed, charging its cost to the actor before anything plays. Readying a
# Defiance ends the turn; enacting one lets it go.
func push(outcome: Outcome) -> void:
	if outcome == null or not outcome.valid:
		return
	var order: Order = outcome.order
	if order != null and order.actor != null:
		order.actor.spend(outcome.cost, order.action.pool())
		if order.action.ends_turn or order.readying:
			order.actor.drain()
		if order.action.kind == Action.Kind.DEFIANCE and not order.readying:
			order.actor.release_hold()
		if order.action is Ability and (order.action as Ability).basic:
			order.actor.notes[&"attacked"] = true
		if not order.readying and _battle.cycle.current == order.actor:
			order.actor.notes[&"acted"] = true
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

# One job's main beat: play the animation, then apply once the animation is out.
func _effect(job: ActionJob, delta: float) -> void:
	if job.outcome.barren():
		job.halt()
		return
	if not job.moved:
		job.moved = true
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

# Plays the actor's animation for the deed and returns how long to wait.
func _enact(outcome: Outcome) -> float:
	var order: Order = outcome.order
	if order == null or order.actor == null:
		return BLOW_TIME
	return order.actor.play_action(order.action)

# Queues the reaction every one of a unit's live rules gives back from a hook.
func _each(unit: Entity, hook: Callable) -> void:
	for one: Rule in unit.rules():
		react(hook.call(one) as Outcome)
	pass

# The one place the world actually changes: blows, pools, stacks, conditions, items, a readied
# Defiance and the checks that gate the rest.
func _apply(outcome: Outcome) -> bool:
	var touched: Array[Entity] = []
	if outcome.holds != null and outcome.order != null:
		outcome.order.actor.hold(outcome.holds)
	for blow: Hit in outcome.blows:
		if not blow.target.alive():
			continue
		blow.roll(_rolls)
		blow.target.wound(blow.amount)
		if not blow.target.alive():
			blow.target.fell_to = blow.attribute
		_wear_poise(blow.target, _blow_wear(blow))
		touched.append(blow.target)
		struck.emit(blow)
		_answer(blow)
	for flow: PoolChange in outcome.flows:
		if flow.unit.alive():
			_pour(flow)
			touched.append(flow.unit)
	for dose: ElementChange in outcome.doses:
		if dose.unit.alive():
			dose.unit.add_stacks(dose.key, dose.amount, dose.source)
			dosed.emit(dose)
			if dose.amount > 0 and dose.unit.weak_to(dose.key):
				_wear_poise(dose.unit, 1)
	for charm: ConditionChange in outcome.effects:
		if not charm.unit.alive():
			continue
		if charm.lifted:
			charm.unit.lift(charm.condition)
		else:
			charm.unit.adorn(charm.condition, charm.turns)
	for gain: Reward in outcome.gains:
		_take(gain)
	var mourned: bool = false
	for gate: CheckGate in outcome.gates:
		gate.roll(_rolls)
		checked.emit(gate)
		for one: SkillCheck in gate.checks:
			if one.critical:
				_each(one.actor, func(rule: Rule) -> Outcome:
						return rule.on_check_won(one.actor, one, _battle))
		var branch: Outcome = gate.then if gate.landed else gate.otherwise
		mourned = _apply(branch) or mourned
	for unit: Entity in touched:
		if unit.alive() or unit.down:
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
	_battle.inventory.earn(gain.currency)
	pass

# Moves a pool, remembering the attribute behind a drain that takes the last of a unit's Life.
func _pour(flow: PoolChange) -> void:
	flow.unit.flow(flow.pool, flow.amount)
	if not flow.unit.alive():
		flow.unit.fell_to = flow.attribute
	flowed.emit(flow)
	if flow.pool == Vitals.Pool.LIFE and flow.amount < 0:
		flow.unit.clear_unhurt_states()
	pass

# How much poise one landed blow costs: one for a critical, one for a blow heavy enough on its own.
func _blow_wear(blow: Hit) -> int:
	if blow.missed or blow.amount <= 0:
		return 0
	var wear: int = 1 if blow.critical else 0
	if blow.target.heavy() > 0 and blow.amount >= blow.target.heavy():
		wear += 1
	return wear

# Wears a Nightmare's poise (GAME.md, Fracture). With none left it is Fractured: it loses its next
# turn and takes half again the damage until then, and the cycle makes its poise whole after.
func _wear_poise(mark: Entity, wear: int) -> void:
	var broken: Condition = Entity.fractured_mark()
	if wear <= 0 or mark.poise <= 0 or not mark.alive() or mark.wears(broken):
		return
	mark.poise = maxi(mark.poise - wear, 0)
	if mark.poise > 0:
		mark.show_popup("POISE -%d" % wear, FRACTURE_TINT)
		return
	mark.adorn(broken, broken.turns)
	mark.show_popup("FRACTURED", FRACTURE_TINT)
	fractured.emit(mark)
	pass

# Holds a beat over whoever just went down before the job ends.
func _mourn(job: ActionJob, delta: float) -> void:
	job.clock += delta
	if job.clock >= FELL_TIME:
		job.halt()
	pass

# Puts a unit down once, and lets everyone on its side react.
func _fell(unit: Entity) -> void:
	if unit.down:
		return
	unit.down = true
	felled.emit(unit)
	for other: Entity in _battle.units():
		if not other.hostile(unit):
			_each(other, func(one: Rule) -> Outcome: return one.on_ally_fell(other, unit, _battle))
	pass
