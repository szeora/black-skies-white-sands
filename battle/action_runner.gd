class_name ActionRunner
extends Node

# The one place a fight changes. It holds a stack of jobs, one outcome each: a deed pushed by the
# player or the AI, or a reaction a rule or a turn's upkeep queues on top. Each job acts its deed
# out, then applies it — blows, pools, stacks, Conditions, spent items — and gives any fall its
# own beat.
#
# How a deed is acted out follows how it is delivered (Action.delivered()). In melee the actor
# runs up to the target (`charged`), strikes, the outcome landing part of the way through the
# swing, and runs home (`withdrew`). At range the cast plays where they stand and, part of the
# way through it, a Projectile flies to every target (`loosed`), the outcome landing as it
# arrives. In place the deed plays where they stand. Every mark is worked out when the job first
# moves and counted on the job's clock, so nothing shown ever decides what happens or when:
# `instant` skips all of it, which resolve_all() and a rushed fight use.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal began(outcome: Outcome)
signal struck(blow: Hit)
signal felled(unit: Entity)
signal broke(unit: Entity)
signal flowed(flow: PoolChange)
signal dosed(dose: ElementChange)
signal ended(outcome: Outcome)
signal settled()
signal charged(actor: Entity, at: Vector3)
signal withdrew(actor: Entity)
signal loosed(shot: Projectile, actor: Entity, alone: bool)

# -------------------------------------------------------------------------------------------------

const BLOW_TIME: float = 0.25
const TELL_TIME: float = 0.9
const FELL_TIME: float = 0.5
const TICK_TIME: float = 0.25
const SETTLE_LIMIT: int = 4096
const BREAK_TINT: Color = Color(1.0, 0.55, 0.3)
const RUN_SPEED: float = 14.0
const RUN_LEAST: float = 0.5
const RUN_MOST: float = 1.0
const RUN_SHORT: float = 1.0
const RUN_LIMIT: float = 0.75
const BACK_SHARE: float = 0.75
const STRIKE_GAP: float = 1.5
const STRIKE_SHARE: float = 0.5
const RECOVER_TIME: float = 0.5
const RELEASE_SHARE: float = 0.5
const SHOT_SPEED: float = 24.0
const FLIGHT_LEAST: float = 0.25
const FLIGHT_MOST: float = 0.75
const SETTLE_TIME: float = 0.25

# -------------------------------------------------------------------------------------------------

var instant: bool = false
var last_laid: StringName = &""

var _battle: Battle = null
var _rolls: RandomNumberGenerator = null
var _stack: Array[ActionJob] = []
var _round_orders: Array[Order] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the runner to a battle and its seeded RNG, and forgets with every turn which element was
# laid last and with every round what was done in it.
func setup(battle: Battle) -> void:
	_battle = battle
	_rolls = battle.rolls
	battle.cycle.turn_opened.connect(func(_unit: Entity) -> void: last_laid = &"")
	battle.cycle.round_opened.connect(func(_number: int) -> void: _round_orders.clear())
	pass

# -------------------------------------------------------------------------------------------------

# Queues a chosen deed, charging its Power and any Essence to the actor before anything plays.
func push(outcome: Outcome) -> void:
	if outcome == null or not outcome.valid:
		return
	var order: Order = outcome.order
	if order != null and order.actor != null:
		order.actor.spend(outcome.cost, outcome.essence)
		if Entity.is_attack(order.listed()):
			order.actor.notes[&"attacked"] = true
		_round_orders.append(order)
	_stack.push_back(ActionJob.of(outcome))
	began.emit(outcome)
	pass

# The last Action anyone on a unit's side but the unit itself took this round, as it was listed
# (an empowered one as the Action it came from), leaving out items and anything that itself
# repeats another; null when nobody has acted.
func last_deed_beside(unit: Entity) -> Action:
	for index: int in range(_round_orders.size() - 1, -1, -1):
		var order: Order = _round_orders[index]
		var deed: Action = order.listed()
		if order.actor != unit and is_instance_valid(order.actor) \
				and not order.actor.hostile(unit) and not deed is Use and not deed is Echo:
			return deed
	return null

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

# Runs the whole stack to the end at once, acting nothing out, for headless play and the probes.
func resolve_all() -> void:
	var guard: int = 0
	var was: bool = instant
	instant = true
	while busy() and guard < SETTLE_LIMIT:
		_advance(TICK_TIME)
		guard += 1
	instant = was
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
	_effect(job, delta)
	if not job.is_done():
		return
	_stack.erase(job)
	ended.emit(job.outcome)
	if not busy():
		settled.emit()
	pass

# -------------------------------------------------------------------------------------------------

# One job's beat, every mark of it counted on its clock: the marks are set when it first moves,
# the animation starts, a ranged deed looses, the outcome lands (holding a beat over anyone it
# put down, and stepping aside for whatever reaction it set off), a melee actor turns for home,
# and it ends.
func _effect(job: ActionJob, delta: float) -> void:
	if job.outcome.barren():
		job.halt()
		return
	if not job.moved:
		job.moved = true
		_stage(job)
	job.clock += delta
	if not job.swung and job.clock >= job.strike_at:
		job.swung = true
		_enact(job.outcome)
	if not job.loosed and job.clock >= job.loose_at:
		job.loosed = true
		_loose(job)
	if not job.landed:
		if job.clock < job.land_at:
			return
		job.landed = true
		if _apply(job.outcome):
			job.back_at += FELL_TIME
			job.wind += FELL_TIME
		if _stack.back() != job:
			return
	if not job.returned and job.clock >= job.back_at:
		job.returned = true
		_withdraw(job)
	if job.clock >= job.wind:
		_seat(job)
		job.halt()
	pass

# Sets a job's marks by how its deed is delivered, and starts a melee actor running. Acting
# nothing out (`instant`), every mark stays at nothing and the outcome lands at once.
func _stage(job: ActionJob) -> void:
	var order: Order = job.outcome.order
	var actor: Entity = order.actor if order != null else null
	if instant:
		job.swung = true
		return
	if actor == null:
		_stage_reaction(job)
		return
	var swing: float = actor.view.action_time(order.action, order)
	match order.action.delivered(order):
		Action.Delivery.MELEE:
			_stage_melee(job, actor, swing)
		Action.Delivery.RANGED:
			_stage_ranged(job, actor, swing)
		_:
			job.land_at = swing * STRIKE_SHARE
			job.wind = maxf(swing, TELL_TIME)
	pass

# A reaction's marks: a short beat, and when it is someone's blow from afar (a quarry's hunter
# answering), a bolt loosed at once that lands with it.
func _stage_reaction(job: ActionJob) -> void:
	job.swung = true
	job.land_at = BLOW_TIME
	job.wind = BLOW_TIME
	var blow: Hit = job.outcome.blows.front() if not job.outcome.blows.is_empty() else null
	if blow != null and blow.deed != null and blow.source != null and blow.source != blow.target:
		job.loose_at = 0.0
		job.flight = BLOW_TIME
	pass

# A melee deed's marks: the run up to within a stride of whoever it lands on, the swing, the
# blow landing part of the way through it, and the run home a moment after it lands, without
# waiting the swing out. Neither run is ever faster than `RUN_LIMIT` of what the body takes for a
# teleport (Avatar.LEAP), or it would glide. With less than `RUN_SHORT` left to run, the target
# is struck from where the actor stands.
func _stage_melee(job: ActionJob, actor: Entity, swing: float) -> void:
	var marks: Array[Entity] = _marks(job.outcome, actor)
	var at: Vector3 = Battle.middle_of(marks)
	var widest: float = 1.0
	for one: Entity in marks:
		widest = maxf(widest, one.stature())
	var gap: Vector3 = Walker.flat(at - actor.global_position) if at.is_finite() else Vector3.ZERO
	var reach: float = gap.length() - STRIKE_GAP * widest
	if reach < RUN_SHORT:
		job.land_at = swing * STRIKE_SHARE
		job.wind = maxf(swing, TELL_TIME)
		return
	var least: float = reach / (Avatar.LEAP * RUN_LIMIT)
	var out: float = maxf(clampf(reach / RUN_SPEED, RUN_LEAST, RUN_MOST), least)
	job.home = actor.global_position
	job.away = maxf(out * BACK_SHARE, least)
	job.strike_at = out
	job.land_at = out + swing * STRIKE_SHARE
	job.back_at = minf(out + swing, job.land_at + RECOVER_TIME)
	job.wind = job.back_at + job.away
	actor.view.run_to(actor.global_position + gap.normalized() * reach, out)
	AudioManager.play_sound(&"dash")
	charged.emit(actor, at)
	pass

# A ranged deed's marks: the cast where the actor stands, what it throws loosed part of the way
# through it, and the outcome landing as that arrives at the farthest target.
func _stage_ranged(job: ActionJob, actor: Entity, swing: float) -> void:
	var far: float = 0.0
	for one: Entity in _marks(job.outcome, actor):
		far = maxf(far, one.global_position.distance_to(actor.global_position))
	job.flight = clampf(far / SHOT_SPEED, FLIGHT_LEAST, FLIGHT_MOST)
	job.loose_at = swing * RELEASE_SHARE
	job.land_at = job.loose_at + job.flight
	job.wind = maxf(swing, job.land_at) + SETTLE_TIME
	pass

# Everyone a deed is acted out toward: whoever the order names, or everyone but the actor its
# outcome touches on the side it is aimed at; a deed turned back on its user still flies at
# whoever it was aimed at.
func _marks(outcome: Outcome, actor: Entity) -> Array[Entity]:
	var found: Array[Entity] = []
	var order: Order = outcome.order
	if order != null and order.target != null and order.target != actor:
		found.append(order.target)
		return found
	var harmful: bool = order != null and order.action.hostile()
	var touched: Array[Entity] = []
	for blow: Hit in outcome.blows:
		touched.append(blow.target)
	for flow: PoolChange in outcome.flows:
		touched.append(flow.unit)
	for dose: ElementChange in outcome.doses:
		touched.append(dose.unit)
	for charm: ConditionChange in outcome.effects:
		touched.append(charm.unit)
	for one: Entity in touched:
		if one != actor and not found.has(one) and one.alive() and actor.hostile(one) == harmful:
			found.append(one)
	if found.is_empty() and harmful:
		for one: Entity in _battle.units():
			if one.alive() and actor.hostile(one):
				found.append(one)
	return found

# Looses what a ranged deed throws, one bolt at every target, all arriving together: in the
# colour of the first element the deed lays, or the actor's own.
func _loose(job: ActionJob) -> void:
	if instant:
		return
	var order: Order = job.outcome.order
	var blow: Hit = job.outcome.blows.front() if not job.outcome.blows.is_empty() else null
	var actor: Entity = order.actor if order != null else (blow.source if blow != null else null)
	if actor == null or not is_instance_valid(actor):
		return
	var marks: Array[Entity] = _marks(job.outcome, actor)
	if order == null and blow != null:
		marks.assign([blow.target])
	var tint: Color = actor.tint()
	for dose: ElementChange in job.outcome.doses:
		var kind: Element = Element.of(dose.key)
		if dose.amount > 0 and kind != null:
			tint = kind.tint
			break
	for one: Entity in marks:
		loosed.emit(Projectile.loosed(actor.view.chest(), one.view.chest(), job.flight, tint),
				actor, marks.size() == 1 and order != null)
	pass

# Turns a melee actor for home once the swing is out, if they still stand.
func _withdraw(job: ActionJob) -> void:
	var actor: Entity = job.outcome.order.actor if job.outcome.order != null else null
	if not job.ran() or actor == null or not actor.alive():
		return
	actor.view.run_to(job.home, job.away)
	withdrew.emit(actor)
	pass

# Puts a melee actor exactly where they stood, facing their enemies again, as the job ends.
func _seat(job: ActionJob) -> void:
	var actor: Entity = job.outcome.order.actor if job.outcome.order != null else null
	if not job.ran() or actor == null or not actor.alive():
		return
	actor.view.stand_at(job.home, 0.0)
	_battle.face_foes(actor)
	pass

# Plays the actor's animation for the deed.
func _enact(outcome: Outcome) -> void:
	var order: Order = outcome.order
	if instant or order == null or order.actor == null:
		return
	order.actor.view.play_action(order.action, order)
	pass

# Queues the reaction every one of a unit's live rules gives back from a hook.
func _each(unit: Entity, hook: Callable) -> void:
	for one: Rule in unit.rules():
		react(hook.call(one) as Outcome)
	pass

# The one place the world actually changes: blows, pools, stacks, conditions and items. A stack
# of an element a Nightmare is weak to wears a point of its poise, and a burst of one as many
# points as the stacks it burst (GAME.md, Break).
func _apply(outcome: Outcome) -> bool:
	var touched: Array[Entity] = []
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
			dose.unit.add_stacks(dose.key, dose.amount)
			if dose.amount > 0 or dose.burst > 0:
				last_laid = dose.key
			dosed.emit(dose)
			if dose.unit.weak_to(dose.key):
				_wear_poise(dose.unit, dose.burst if dose.burst > 0 else maxi(dose.amount, 0))
	for charm: ConditionChange in outcome.effects:
		if not charm.unit.alive():
			continue
		if charm.lifted:
			charm.unit.lift(charm.condition)
			continue
		charm.unit.adorn(charm.condition, charm.turns, charm.level)
		if charm.source != null and charm.unit.wears(charm.condition):
			charm.unit.notes[charm.condition.layer_note()] = charm.source
		if charm.condition.draws:
			_battle.draw_intents(charm.unit)
	for gain: Reward in outcome.gains:
		_take(gain)
	var mourned: bool = false
	for unit: Entity in touched:
		if unit.alive() or unit.down:
			continue
		_fell(unit)
		mourned = true
	return mourned

# What a landed blow sets off: the target's rules, then the striker's, then criticals.
func _answer(blow: Hit) -> void:
	if blow.missed:
		blow.target.view.show_popup(tr("MISS"), EntityView.POP_TINT)
		return
	elif blow.amount <= 0:
		return
	blow.target.clear_unhurt_states()
	_each(blow.target, func(one: Rule) -> Outcome: return one.on_struck(blow.target, blow, _battle))
	if blow.source == null or blow.reflex:
		return
	if not blow.target.alive():
		blow.source.notes[&"downed"] = true
		if blow.deed != null:
			react(blow.deed.on_felled(blow.source, blow, _battle))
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

# Wears a Nightmare's poise (GAME.md, Break). With none left it is Broken: it loses its next turn
# and takes half again the damage until then, and the cycle makes its poise whole after.
func _wear_poise(mark: Entity, wear: int) -> void:
	var broken: Condition = Entity.broken_mark()
	if wear <= 0 or mark.poise <= 0 or not mark.alive() or mark.wears(broken):
		return
	mark.poise = maxi(mark.poise - wear, 0)
	if mark.poise > 0:
		mark.view.show_popup(tr("POISE -%d") % wear, BREAK_TINT)
		return
	mark.adorn(broken, broken.turns)
	mark.view.show_popup(tr("BROKEN"), BREAK_TINT)
	broke.emit(mark)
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
