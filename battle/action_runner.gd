class_name ActionRunner
extends Node

# The one place a fight changes. It holds a stack of jobs, one outcome each: an action
# pushed by the player or the AI, or a reaction a rule or a turn's upkeep queues on top.
# Each job acts its action out, then applies it — blows, pools, stacks, Conditions, spent
# items — and gives any fall its own beat.
#
# How an action is acted out follows how it is delivered (Action.delivered()). In melee the actor
# runs up to the target (`charged`), strikes, the outcome landing part of the way through the
# swing, and jumps back home, still facing whom they struck (`withdrew`). At range the cast plays
# where they stand and, part of the way through it, a Projectile flies to every target (`loosed`),
# the outcome landing as it arrives. In place the action plays where they stand. Every mark is
# worked out when the job first moves and counted on the job's clock, so nothing shown ever decides
# what happens or when: `instant` skips all of it, which resolve_all() and a rushed fight use.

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
signal pounced(hunter: Entity, target: Entity, time: float)

# -------------------------------------------------------------------------------------------------

const BLOW_TIME: float = 0.25
const TELL_TIME: float = 0.9
const FELL_TIME: float = 0.5
const TICK_TIME: float = 0.25
const SETTLE_LIMIT: int = 4096
const BREAK_TINT: Color = Color(1.0, 0.55, 0.3)
const RUN_SPEED: float = 24.0
const RUN_LEAST: float = 0.3
const RUN_MOST: float = 0.6
const RUN_SHORT: float = 1.0
const RUN_LIMIT: float = 0.75
const HOP_SPEED: float = 28.0
const HOP_LEAST: float = 0.3
const HOP_MOST: float = 0.45
const STRIKE_GAP: float = 1.5
const STRIKE_SHARE: float = 0.5
const RECOVER_TIME: float = 0.5
const RELEASE_SHARE: float = 0.5
const SHOT_SPEED: float = 24.0
const FLIGHT_LEAST: float = 0.25
const FLIGHT_MOST: float = 0.75
const SETTLE_TIME: float = 0.25
const POUNCE_TIME: float = 0.3
const DECOY_STACKS: int = 2

# -------------------------------------------------------------------------------------------------

var instant: bool = false
var last_laid: StringName = &""

var _battle: Battle = null
var _rolls: RandomNumberGenerator = null
var _stack: Array[ActionJob] = []
var _round_orders: Array[Order] = []
var _last_of: Dictionary[Entity, Action] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the runner to a battle and its seeded RNG, and forgets with every round which element was
# laid last and what was done in it.
func setup(battle: Battle) -> void:
	_battle = battle
	_rolls = battle.rolls
	battle.cycle.round_opened.connect(func(_number: int) -> void:
			last_laid = &""
			_round_orders.clear())
	pass

# -------------------------------------------------------------------------------------------------

# Queues a chosen action, charging its Power and any Essence to the actor before anything plays,
# and counting it against the acting unit's turn.
func push(outcome: Outcome) -> void:
	if outcome == null or not outcome.valid:
		return
	var order: Order = outcome.order
	if order != null and order.actor != null:
		order.actor.spend(outcome.cost, outcome.essence)
		order.actor.acted(order)
		_round_orders.append(order)
		if ActionRunner._repeatable(order.listed()):
			_last_of[order.actor] = order.listed()
		if order.actor == _battle.cycle.current:
			_battle.cycle.note_taken()
	var job: ActionJob = ActionJob.of(outcome)
	job.given = true
	_stack.push_back(job)
	began.emit(outcome)
	pass

# The last Action anyone on a unit's side but the unit itself took this round, as it was listed
# (an empowered one as the Action it came from), leaving out items, Defend and anything that
# itself repeats another; null when nobody has acted.
func last_action_beside(unit: Entity) -> Action:
	for index: int in range(_round_orders.size() - 1, -1, -1):
		var order: Order = _round_orders[index]
		var action: Action = order.listed()
		if order.actor != unit and is_instance_valid(order.actor) \
				and not order.actor.hostile(unit) and ActionRunner._repeatable(action):
			return action
	return null

# The last Action a unit itself took this fight, as listed, leaving out what last_action_beside()
# leaves out; null when it has taken none.
func last_action_of(unit: Entity) -> Action:
	return _last_of.get(unit, null)

# Whether an Action may be repeated: not an item, not Defend, not a repeat itself.
static func _repeatable(action: Action) -> bool:
	return action != null and not action is Use and not action is Defend and not action is Echo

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
# the animation starts, a ranged action looses, the outcome lands (holding a beat over anyone it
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
		if _apply(job):
			job.back_at += FELL_TIME
			job.wind += FELL_TIME
		_follow(job.outcome)
		if _stack.back() != job:
			return
	if not job.returned and job.clock >= job.back_at:
		job.returned = true
		_withdraw(job)
	if job.clock >= job.wind:
		_seat(job)
		job.halt()
	pass

# Sets a job's marks by how its action is delivered, and starts a melee actor running. Acting
# nothing out (`instant`), every mark stays at nothing and the outcome lands at once.
func _stage(job: ActionJob) -> void:
	var order: Order = job.outcome.order
	var actor: Entity = job.actor()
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

# A reaction's marks: a short beat; when it is a companion's bite, the pounce that carries it to
# the target, the bite landing as it arrives; when it is someone's blow and they already stand
# at the target (a quarry's hunter answering her own strike), a second swing where they stand,
# the blow landing part of the way through it; and when it is someone's blow from afar, a bolt
# loosed at once that lands with it.
func _stage_reaction(job: ActionJob) -> void:
	job.swung = true
	job.land_at = BLOW_TIME
	job.wind = BLOW_TIME
	var blow: Hit = job.outcome.blows.front() if not job.outcome.blows.is_empty() else null
	if blow != null and blow.fanged and blow.source != null:
		job.land_at = POUNCE_TIME
		job.wind = POUNCE_TIME * 2.0
		pounced.emit(blow.source, blow.target, POUNCE_TIME)
	elif blow != null and blow.action != null and blow.source != null \
			and blow.source != blow.target and _within_reach(blow.source, blow.target):
		var swing: float = blow.source.view.strike()
		job.land_at = swing * STRIKE_SHARE
		job.wind = maxf(swing, BLOW_TIME)
	elif blow != null and blow.action != null and blow.source != null \
			and blow.source != blow.target:
		job.loose_at = 0.0
		job.flight = BLOW_TIME
	pass

# Whether one unit stands close enough to another to strike it where it stands: within a stride
# of it, as a melee actor stands once it has run up.
func _within_reach(striker: Entity, mark: Entity) -> bool:
	if not is_instance_valid(striker) or not is_instance_valid(mark):
		return false
	var gap: float = Walker.flat(striker.global_position - mark.global_position).length()
	return gap <= STRIKE_GAP * maxf(mark.stature(), 1.0) + RUN_SHORT

# A melee action's marks: the run up to within a stride of whoever it lands on, the swing, the
# blow landing part of the way through it, and the jump back home a moment after it lands,
# without waiting the swing out. The run is never faster than `RUN_LIMIT` of what the body takes
# for a teleport (Avatar.LEAP), or it would glide. With less than `RUN_SHORT` left to run, the
# target is struck from where the actor stands.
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
	job.away = clampf(reach / HOP_SPEED, HOP_LEAST, HOP_MOST)
	job.strike_at = out
	job.land_at = out + swing * STRIKE_SHARE
	job.back_at = minf(out + swing, job.land_at + RECOVER_TIME)
	job.wind = job.back_at + job.away
	actor.view.run_to(actor.global_position + gap.normalized() * reach, out)
	AudioManager.play_sound(&"dash")
	charged.emit(actor, at)
	pass

# A ranged action's marks: the cast where the actor stands, what it throws loosed part of the way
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

# Everyone an action is acted out toward: whoever the order names, or everyone but the actor its
# outcome touches on the side it is aimed at; an action turned back on its user still flies at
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

# Looses what a ranged action throws, one bolt at every target, all arriving together: in the
# colour of the first element the action lays, or the actor's own.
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

# Jumps a melee actor back home once the swing is out, if they still stand.
func _withdraw(job: ActionJob) -> void:
	var actor: Entity = job.actor()
	if not job.ran() or actor == null or not actor.alive():
		return
	actor.view.hop_to(job.home, job.away)
	AudioManager.play_sound(&"jump")
	withdrew.emit(actor)
	pass

# Puts a melee actor exactly where they stood, facing their enemies again, as the job ends.
func _seat(job: ActionJob) -> void:
	var actor: Entity = job.actor()
	if not job.ran() or actor == null or not actor.alive():
		return
	actor.view.stand_at(job.home, 0.0)
	_battle.face_foes(actor)
	pass

# Plays the actor's animation for the action.
func _enact(outcome: Outcome) -> void:
	var order: Order = outcome.order
	if instant or order == null or order.actor == null:
		return
	order.actor.view.play_action(order.action, order)
	pass

# After an Action has landed, the creature folded round its actor acts as part of them
# (Exoskeleton), and, after one landed on one enemy, the actor's beast bites that enemy, if they
# keep one: reactions on top of the stack, so they land before anything else goes on. An Item
# sets neither off, and a beast bites nothing aimed at a whole side or at a friend.
func _follow(outcome: Outcome) -> void:
	var order: Order = outcome.order
	if order == null or order.actor == null or not is_instance_valid(order.actor) \
			or order.listed() is Use or order.struck_out:
		return
	react(order.actor.shell_follow(order.target))
	if order.target == null or order.target == order.actor:
		return
	react(order.actor.bite(order.target))
	pass

# Applies a job's outcome (OutcomeApplier, the one place the field changes, shared with the
# planner), then shows and answers what it did: the poise worn and who was Broken, each blow
# struck, the pools moved and the stacks laid, the intents a
# Condition draws; it spends an item from the bag, cuts a hastened unit into the turn order, gives
# the acting character their follow-up when the Action they gave burst an element or Broke a
# Nightmare, and puts down whoever fell. Says whether anyone fell.
func _apply(job: ActionJob) -> bool:
	var outcome: Outcome = job.outcome
	var applied: AppliedOutcome = OutcomeApplier.apply(outcome, _rolls)
	if job.given and _earns(outcome, applied):
		_battle.cycle.earn_follow_up()
	for index: int in range(applied.worn.size()):
		applied.worn[index].view.show_popup(tr("POISE -%d") % applied.wear[index], BREAK_TINT)
	for mark: Entity in applied.broken:
		mark.view.show_popup(tr("BROKEN"), BREAK_TINT)
		broke.emit(mark)
	for blow: Hit in applied.blows:
		struck.emit(blow)
		_answer(blow)
	for flow: PoolChange in applied.flows:
		flowed.emit(flow)
	for dose: ElementChange in applied.doses:
		if dose.amount > 0 or dose.burst > 0:
			last_laid = dose.key
		dosed.emit(dose)
		if dose.amount > 0 and dose.unit.alive():
			for one: Rule in dose.unit.rules():
				react(one.on_dosed(dose.unit, dose, _battle))
	for charm: ConditionChange in applied.charms:
		if not charm.lifted and charm.condition.draws:
			_battle.draw_intents(charm.unit)
		_share_fortune(charm)
	for gain: Reward in outcome.gains:
		_take(gain)
	var moved: bool = false
	for change: StateChange in applied.changes:
		match change.kind:
			StateChange.Kind.HASTEN:
				_battle.cycle.cut_in(change.target, change.amount)
			StateChange.Kind.DECOY:
				_battle.set_decoy(change.unit)
			StateChange.Kind.CALL:
				moved = true
			StateChange.Kind.SHIFT:
				if change.unit.shifted and change.unit.gift().shapeless:
					_battle.set_decoy(change.unit)
	if moved:
		_battle.reseat()
	_strike_decoys(outcome, applied)
	var mourned: bool = false
	for unit: Entity in applied.touched:
		if unit.alive() or unit.down:
			continue
		_fell(unit)
		mourned = true
		for bearer: Entity in _battle.units():
			for one: Rule in bearer.rules():
				react(one.on_felled(bearer, unit, _battle))
	var actor: Entity = outcome.order.actor if outcome.order != null else null
	if job.given and actor != null and is_instance_valid(actor) and actor.alive():
		for one: Rule in actor.rules():
			react(one.on_acted(actor, outcome, _battle))
	return mourned

# A boon landing on one who shares their fortune lands on the ally with the least Life too, a
# level lower, as a reaction; a boon shared so never shares itself again (Shared Fortune).
func _share_fortune(charm: ConditionChange) -> void:
	var bearer: Entity = charm.unit
	if charm.lifted or charm.shared or charm.condition.bane or not bearer.alive() \
			or not bearer.gift().shared_fortune:
		return
	var weakest: Entity = null
	for one: Entity in _battle.side(bearer.team):
		if one != bearer and (weakest == null or one.life < weakest.life):
			weakest = one
	var height: int = maxi(bearer.level_of(charm.condition), 1) - 1
	if weakest == null or (charm.condition.levelled() and height <= 0):
		return
	var made: Outcome = Outcome.natural()
	var copy: ConditionChange = ConditionChange.at_level(weakest, charm.condition, height) \
			if charm.condition.levelled() else ConditionChange.upon(weakest, charm.condition)
	copy.shared = true
	made.effects.append(copy.by(bearer))
	react(made)
	pass

# Counts an enemy's Action landing on a decoy, and bursts one that has taken all it can (Image):
# it lays 2 stacks of one of its owner's affinities on whoever struck it, and leaves the line.
func _strike_decoys(outcome: Outcome, applied: AppliedOutcome) -> void:
	var striker: Entity = outcome.order.actor if outcome.order != null else null
	if striker == null or not is_instance_valid(striker):
		return
	for unit: Entity in applied.touched:
		if not unit.is_decoy() or unit.gone or not striker.hostile(unit):
			continue
		unit.decoy_hits -= 1
		if unit.decoy_hits > 0:
			continue
		var setter: Entity = unit.master
		var kind: Element = Element.of(_battle.affinity_for(setter)) \
				if setter != null and is_instance_valid(setter) else null
		if kind != null and striker.alive():
			var burst: Outcome = Outcome.natural()
			var laid: Array[ElementDose] = [ElementDose.of(kind, DECOY_STACKS)]
			ElementBrew.of(striker, striker.stacks, laid, setter).record(burst)
			react(burst)
		_battle.vanish(unit)
	pass

# Whether an Action given earns its user the turn's follow-up (SOURCE.md, The turn): a character's,
# acting on their own turn, that burst an element or Broke a Nightmare, or landed a critical hit
# for one who branches (Branching).
func _earns(outcome: Outcome, applied: AppliedOutcome) -> bool:
	var actor: Entity = outcome.order.actor if outcome.order != null else null
	if actor == null or actor != _battle.cycle.current or actor.character == null:
		return false
	if not applied.broken.is_empty():
		return true
	for dose: ElementChange in applied.doses:
		if dose.burst > 0:
			return true
	if actor.gift().branching:
		for blow: Hit in applied.blows:
			if blow.critical and blow.source == actor:
				return true
	return false

# What a landed blow sets off: what the target's rules answer it with (an answer in kind, thorns,
# a parry's riposte), what the striker's rules make of a critical hit, and, when it put an enemy
# down, what the striker's rules and its action make of that.
func _answer(blow: Hit) -> void:
	var source: Entity = blow.source if blow.source != null and is_instance_valid(blow.source) \
			else null
	if blow.amount > 0:
		for one: Rule in blow.target.rules():
			react(one.on_struck(blow.target, blow, _battle))
	if source == null:
		return
	if blow.parried and blow.riposte != null and source.alive() and blow.target.alive():
		var back: Outcome = Outcome.natural()
		var riposte: Hit = blow.riposte.damage_on(blow.target, source)
		riposte.reflex = true
		riposte.remarks.append(tr("Riposte"))
		back.strike(riposte)
		react(back)
	if blow.critical:
		for one: Rule in source.rules():
			react(one.on_critical(source, blow, _battle))
	if blow.target.alive() or blow.target.down or not source.hostile(blow.target):
		return
	for one: Rule in source.rules():
		react(one.on_vanquish(source, blow, _battle))
	if not blow.reflex and blow.action != null:
		react(blow.action.on_felled(source, blow, _battle))
	pass

# Takes a spent item out of the party's bag.
func _take(gain: Reward) -> void:
	if gain.lost and gain.item != null:
		_battle.inventory.remove(gain.item)
	pass

# Puts a unit down, once.
func _fell(unit: Entity) -> void:
	if unit.down:
		return
	unit.down = true
	felled.emit(unit)
	pass
