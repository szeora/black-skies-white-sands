class_name Tactics
extends Resource

# A brain for anything the AI plays: it enumerates every order of every action, as itself and as
# its empowered form, resolves each (the same outcome() the preview and the runner use, so they can
# never disagree), scores the valid ones and takes the best. It says what its whole next turn will
# be (declare(): every action in order, played out on a quiet copy of the field so an action can
# build on the one before), holds to that step by step when the turn comes (hold_to()), and weighs
# what its allies have already declared as done.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ESSENCE_WORTH: float = 2.0
const GAIN_WORTH: float = 0.25
const FRIENDLY_SCALE: float = 2.0
const DECLARE_EDGE: float = 0.0
const FRAIL_WORTH: float = 16.0
const BOOST_WORTH: float = 4.0
const GUARD_WORTH: float = 2.0
const POWER_WORTH: float = 6.0
const HASTEN_WORTH: float = 8.0
const SIC_WORTH: float = 6.0
const SHIFT_WORTH: float = 4.0

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""

# -------------------------------------------------------------------------------------------------

@export var harm_weight: float = 1.0
@export var kill_weight: float = 24.0
@export var cost_weight: float = 0.25
@export var essence_weight: float = 2.0
@export var element_weight: float = 1.0
@export var status_weight: float = 1.0
@export var mend_weight: float = 1.0
@export var spill_weight: float = 0.25
@export var stir_edge: float = 4.0

static var last_plan_ms: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# The next action this unit takes: the next step of what it declared, held to (hold_to()); or, a
# unit that declared nothing (a character's follow-up), the best action over the stir edge, or
# null. The phase plans again after each action until the turn allows no more.
func plan(actor: Entity, battle: Battle) -> Outcome:
	return hold_to(actor, battle) if not actor.declared.is_empty() \
			else _best(actor, battle, stir_edge)

# What this unit means to do on its next turn, said now (SOURCE.md, Intents): its one Action (a
# boss's two), each the best it could take with the Power and Essence the ones before leave it, each
# worked out on the field as the ones before would leave it — played out quietly on every unit
# (the fallen too: a play-out may call one back) and put back after, so nothing is ever shown
# changing. Anything worth doing at all is
# declared, even under the stir edge, since a foe that says what it will do and then idles tells
# the party nothing. This is the planner's heavy path, so it is the one timed for the monitor
# (`last_plan_ms`).
func declare(actor: Entity, battle: Battle) -> Array[Intent]:
	var steps: Array[Intent] = []
	if not actor.alive():
		return steps
	var started: int = Time.get_ticks_usec()
	var saved: Dictionary[Entity, EntityState] = {}
	var hushed: Dictionary[Entity, bool] = {}
	for unit: Entity in battle.everyone():
		saved[unit] = unit.state()
		hushed[unit] = unit.quiet
		unit.quiet = true
	actor.begin_turn()
	while steps.size() < actor.actions_per_turn():
		var best: Outcome = _best(actor, battle, DECLARE_EDGE)
		if best == null:
			break
		steps.append(Intent.of(best))
		Tactics.suppose(best)
	for unit: Entity in saved:
		unit.restore(saved[unit])
		unit.quiet = hushed[unit]
	Tactics.last_plan_ms = float(Time.get_ticks_usec() - started) / 1000.0
	return steps

# The next step of what this unit declared, as it now stands: the step itself while it still
# means anything and can be paid for, or else the best action that takes its place (GAME.md: an
# enemy whose mark is gone chooses something else for that Action), or null once nothing is left
# to do. The enemy phase takes the step off once the action is done (PhaseEnemy.process()).
func hold_to(actor: Entity, battle: Battle) -> Outcome:
	while not actor.declared.is_empty():
		var aim: Intent = actor.declared.front()
		if aim.struck_out():
			var lost: Outcome = Outcome.granted(aim.order(), 0)
			lost.order.struck_out = true
			return lost
		if aim.standing() and aim.action.affordable(actor, aim.essence):
			var made: Outcome = aim.action.outcome(aim.order(), battle)
			if made.valid:
				return made
		var instead: Outcome = _best(actor, battle, DECLARE_EDGE)
		if instead != null:
			return instead
		actor.declared.pop_front()
	return null

# Plays an outcome out on the field without anyone seeing (the units it touches must be quiet)
# through the same applier the runner lands it with (OutcomeApplier), its blows at their plain
# amount, Breaks and all; the actor pays for it as the runner has it pay.
static func suppose(made: Outcome) -> void:
	var actor: Entity = made.order.actor if made.order != null else null
	if actor != null:
		actor.spend(made.cost, made.essence)
		actor.acted(made.order)
	OutcomeApplier.apply(made, null)
	pass

# One outcome's total worth: what it does, the kills, and the Power and Essence it costs. What
# the actor's allies have declared (`claims`, and the harm of it owed to each unit, `owed`) is
# the same for every outcome weighed in one sitting, so whoever weighs many works it out once
# and hands it in; left out, it is worked out here.
func score(outcome: Outcome, battle: Battle, claims: Array[Outcome] = [],
		owed: Dictionary[Entity, float] = {}, claimed: bool = false) -> float:
	var actor: Entity = outcome.order.actor
	if not claimed:
		claims = _claims(actor, battle)
		owed = _claimed_harm(claims)
	var mark: float = worth(actor, outcome, claims, owed.duplicate())
	for doomed: Entity in outcome.kills():
		if owed.get(doomed, 0.0) >= float(doomed.life):
			continue
		mark += kill_weight if actor.hostile(doomed) else -kill_weight * FRIENDLY_SCALE
	mark -= float(outcome.cost) * cost_weight + float(outcome.essence) * essence_weight
	return mark

# -------------------------------------------------------------------------------------------------

# What an outcome is worth in itself, walking blows, pools, stacks and conditions. What
# the actor's allies have already declared counts as done: harm owed to a target leaves less of
# it to take, and a Condition promised to a unit is worth nothing twice.
func worth(actor: Entity, outcome: Outcome, claims: Array[Outcome],
		tally: Dictionary[Entity, float]) -> float:
	var mark: float = 0.0
	for blow: Hit in outcome.blows:
		mark += _blow_worth(actor, blow, tally)
	for flow: PoolChange in outcome.flows:
		mark += _flow_worth(actor, flow)
	for dose: ElementChange in outcome.doses:
		mark += _dose_worth(actor, dose)
	for charm: ConditionChange in outcome.effects:
		if not charm.lifted and _promised(claims, charm):
			continue
		mark += _charm_worth(actor, charm)
	for gain: Reward in outcome.gains:
		if gain.lost and gain.item != null:
			mark -= float(gain.item.article.value) * GAIN_WORTH
	for change: StateChange in outcome.changes:
		mark += _change_worth(actor, change)
	return mark

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The best outcome over the edge: every action at every target, plain and empowered, each weighed
# against what the actor's allies have already declared, which is worked out once for them all.
func _best(actor: Entity, battle: Battle, edge: float) -> Outcome:
	var best: Outcome = null
	var top: float = edge
	var claims: Array[Outcome] = _claims(actor, battle)
	var owed: Dictionary[Entity, float] = _claimed_harm(claims)
	for action: Action in actor.all_actions():
		for empower: bool in [false, true]:
			for order: Order in action.orders(actor, battle, empower):
				var made: Outcome = order.action.outcome(order, battle)
				if not made.valid:
					continue
				var mark: float = score(made, battle, claims, owed, true)
				if mark > top:
					best = made
					top = mark
	return best

# What the actor's allies have declared they will do, as outcomes: every standing step of every
# intent but the actor's own.
func _claims(actor: Entity, battle: Battle) -> Array[Outcome]:
	var found: Array[Outcome] = []
	for other: Entity in battle.units():
		if other == actor or actor.hostile(other):
			continue
		for aim: Intent in other.declared:
			if aim.standing() and aim.outcome != null:
				found.append(aim.outcome)
	return found

# The harm some declared outcomes come to against each unit, on average.
func _claimed_harm(claims: Array[Outcome]) -> Dictionary[Entity, float]:
	var owed: Dictionary[Entity, float] = {}
	for one: Outcome in claims:
		for blow: Hit in one.blows:
			owed[blow.target] = owed.get(blow.target, 0.0) + blow.expected()
	return owed

# Whether an ally has already declared putting that same Condition on that same unit.
func _promised(claims: Array[Outcome], charm: ConditionChange) -> bool:
	for one: Outcome in claims:
		for effect: ConditionChange in one.effects:
			if not effect.lifted and effect.unit == charm.unit \
					and effect.condition == charm.condition:
				return true
	return false

# What a change to an archetype's state is worth: a creature called back, its Life as healing; a
# creature hurried on, a turn's worth for each turn; a companion set on someone new, a few bites;
# a shape taken, a little, and one given up, nothing.
func _change_worth(actor: Entity, change: StateChange) -> float:
	match change.kind:
		StateChange.Kind.CALL:
			return float(change.amount) * mend_weight
		StateChange.Kind.HASTEN:
			return HASTEN_WORTH * float(change.amount)
		StateChange.Kind.SIC:
			return SIC_WORTH if actor.prey != change.target else 0.0
	return 0.0 if actor.shifted else SHIFT_WORTH

# A blow's worth, discounting the damage past what the target can take, and negative on allies;
# one that spends a barrier of its target's Guard is worth that barrier too, so a blow a barrier
# takes most of is never wasted.
func _blow_worth(actor: Entity, blow: Hit, tally: Dictionary[Entity, float]) -> float:
	if blow.target == null:
		return 0.0
	var much: float = blow.expected()
	var told: float = GUARD_WORTH if blow.barred else 0.0
	if much > 0.0:
		var spent: float = tally.get(blow.target, 0.0)
		var room: float = maxf(float(blow.target.life + blow.target.buffer()) - spent, 0.0)
		tally[blow.target] = spent + much
		told += (minf(much, room) + maxf(much - room, 0.0) * spill_weight) * harm_weight
	return told if actor.hostile(blow.target) else -told * FRIENDLY_SCALE

# A pool change's worth, capping healing and barriers given back at what is missing and
# negating it on a foe.
func _flow_worth(actor: Entity, flow: PoolChange) -> float:
	var gain: float = 1.0
	var much: float = float(flow.amount)
	match flow.pool:
		Vitals.Pool.ESSENCE:
			gain = ESSENCE_WORTH
		Vitals.Pool.GUARD:
			gain = GUARD_WORTH
			much = float(clampi(flow.amount, -flow.unit.guard,
					flow.unit.guard_whole() - flow.unit.guard))
	if flow.amount > 0 and flow.pool == Vitals.Pool.LIFE:
		much = float(mini(flow.amount, flow.unit.vitals().life - flow.unit.life))
	var mark: float = much * gain * (mend_weight if flow.amount > 0 else harm_weight)
	return -mark if actor.hostile(flow.unit) else mark

# Stacks of an element gained or lost: good on a foe and bad on a friend, each stack at the
# element's own worth. The stacks a burst takes count for nothing here, since its blow and its
# Condition carry what it is worth.
func _dose_worth(actor: Entity, dose: ElementChange) -> float:
	var kind: Element = Element.of(dose.key)
	if kind == null or dose.unit == null or dose.burst > 0:
		return 0.0
	var mark: float = float(dose.amount) * kind.worth * element_weight
	return mark if actor.hostile(dose.unit) else -mark

# A condition landing or lifting, and nothing at all when it would change nothing: one worn at a
# level is worth only the levels it adds.
func _charm_worth(actor: Entity, charm: ConditionChange) -> float:
	if charm.lifted:
		return -_condition_worth(actor, charm.unit, charm.condition,
				charm.unit.level_of(charm.condition)) if charm.unit.wears(charm.condition) else 0.0
	elif charm.condition.levelled():
		var gained: int = charm.level - charm.unit.level_of(charm.condition)
		return _condition_worth(actor, charm.unit, charm.condition, gained) if gained > 0 else 0.0
	elif charm.unit.wears(charm.condition):
		return 0.0
	return _condition_worth(actor, charm.unit, charm.condition, 0)

# What one condition is worth: the attributes it raises or lowers, and for one worn at a level
# what each level does to Guard, damage, Power, Essence and Life, good on a friend and bad on a
# foe as it helps or hinders.
func _condition_worth(actor: Entity, unit: Entity, cure: Condition, level: int) -> float:
	var harm: float = 0.0
	if cure.boost != null:
		var lift: int = cure.boost.strength + cure.boost.dexterity + cure.boost.intellect \
				+ cure.boost.psyche
		harm -= float(lift) * BOOST_WORTH
	var whole: float = float(unit.vitals().life)
	var height: float = float(level)
	harm -= float(cure.guard_step) * GUARD_WORTH * height
	harm -= cure.harm_step * FRAIL_WORTH * 4.0 * height
	harm += float(cure.power_drain) * POWER_WORTH * height
	harm -= float(cure.cost_cut) * POWER_WORTH * height
	harm += (cure.burn_share - cure.glow_share) * whole * height * (height + 1.0) * 0.5
	harm += float(cure.spark + cure.sap) * height * (height + 1.0) * 0.5
	harm -= cure.leech_share * FRAIL_WORTH * 4.0 * height
	var mark: float = harm if actor.hostile(unit) else -harm
	return mark * status_weight
