class_name Tactics
extends Resource

# A brain for anything the AI plays: it enumerates every order of every deed, resolves each (the
# same outcome() the preview and the runner use, so they can never disagree), scores the valid
# ones and takes the best. It says what it will do a turn ahead (declare()), holds to that when
# the turn comes (hold_to()), weighs what its allies have already declared as done, and decides
# whether a Defiance it holds is worth enacting against the move in front of it (answer()).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SKIP_WORTH: float = 24.0
const ESSENCE_WORTH: float = 2.0
const GAIN_WORTH: float = 0.25
const FRIENDLY_SCALE: float = 2.0
const DECLARE_EDGE: float = 0.0
const STATUS_HORIZON: int = 2
const FRAIL_WORTH: float = 16.0
const BOOST_WORTH: float = 4.0

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""

# -------------------------------------------------------------------------------------------------

@export var harm_weight: float = 1.0
@export var kill_weight: float = 24.0
@export var cost_weight: float = 0.25
@export var power_weight: float = 2.0
@export var essence_weight: float = 2.0
@export var element_weight: float = 1.0
@export var status_weight: float = 1.0
@export var mend_weight: float = 1.0
@export var defy_weight: float = 1.0
@export var spill_weight: float = 0.25
@export var stir_edge: float = 4.0
@export var answer_edge: float = 2.0

# =================================================================================================
# METHODS
# =================================================================================================

# The best deed this unit can take now, after holding to what it declared (hold_to()), or null
# when nothing beats the stir edge. Holding a Defiance gives up the rest of the turn, so it is
# weighed against what the turn's Energy would otherwise buy, not against one deed.
func plan(actor: Entity, battle: Battle) -> Outcome:
	var held: Outcome = hold_to(actor, battle)
	if held != null:
		return held
	return _best(actor, battle, stir_edge)

# What this unit means to do on its next turn, said now: the best deed it could take with its
# pools as they will stand — Energy whole, Power and Essence as they are. Anything worth doing
# at all is declared, even under the stir edge, since a foe that says what it will do and then
# idles tells the party nothing.
func declare(actor: Entity, battle: Battle) -> Intent:
	if not actor.alive():
		return null
	var had: int = actor.energy
	var acted: bool = actor.notes.has(&"acted")
	actor.energy = actor.vitals().energy + actor.carry() + actor.stack(&"air") \
			- actor.stack(&"earth")
	actor.notes.erase(&"acted")
	var best: Outcome = _best(actor, battle, DECLARE_EDGE)
	actor.energy = had
	if acted:
		actor.notes[&"acted"] = true
	return Intent.of(best) if best != null else null

# The deed this unit declared, while it still means anything and can be paid for, or null. The
# enemy phase spends the declaration once anything is done (PhaseEnemy.process()).
func hold_to(actor: Entity, battle: Battle) -> Outcome:
	var aim: Intent = actor.declared
	if aim == null or not aim.standing() or not aim.deed.affordable(actor):
		return null
	var made: Outcome = aim.deed.outcome(aim.order(), battle)
	return made if made.valid else null

# One outcome's total worth: what it does, the kills, what it costs, and for a Defiance held,
# what enacting it later is likely to be worth, less the turn it gives up.
func score(outcome: Outcome, battle: Battle) -> float:
	var actor: Entity = outcome.order.actor
	var mark: float = worth(actor, outcome, battle)
	var owed: Dictionary[Entity, float] = _claimed_harm(actor, battle)
	for doomed: Entity in outcome.kills():
		if owed.get(doomed, 0.0) >= float(doomed.life):
			continue
		mark += kill_weight if actor.hostile(doomed) else -kill_weight * FRIENDLY_SCALE
	mark -= float(outcome.cost) * _price_weight(outcome.order.action)
	if outcome.holds != null:
		mark += hold_worth(actor, outcome.holds, battle) \
				- float(outcome.holds.price(actor)) * essence_weight
	return mark

# Whether enacting a held Defiance against a move gains more than it costs.
func answer(defier: Entity, offer: DefianceOffer, pending: Outcome, battle: Battle) -> bool:
	if defier == null or offer == null or pending == null:
		return false
	var reply: Outcome = offer.deed.respond(defier, pending, battle)
	if not reply.valid:
		return false
	var gain: float = worth(defier, reply, battle) - worth(defier, pending, battle) \
			* _undone(offer.deed, reply)
	gain -= float(offer.deed.price(defier)) * essence_weight
	return gain > answer_edge

# What holding a Defiance is worth now: the best its own effect could do to any enemy who might
# move, plus what it would take away from that move — the whole of the mover's strongest deed
# for a cancel, half for a blow taken in an ally's place — at the odds its check gives it.
func hold_worth(actor: Entity, deed: Action, battle: Battle) -> float:
	var ability: Ability = deed as Ability
	if ability == null:
		return 0.0
	var best: float = 0.0
	for other: Entity in battle.units():
		if not actor.hostile(other):
			continue
		var aim: Entity = other if ability.target == Action.Target.FOE else actor
		var order: Order = Order.everyone(actor, ability) if ability.sweeping() \
				else Order.on(actor, ability, aim)
		order.free = true
		var made: Outcome = ability.resolve(order, battle)
		var mark: float = worth(actor, made, battle) if made.valid else 0.0
		var stopped: float = float(_strongest(other)) * harm_weight
		match ability.answer:
			Ability.Answer.CANCEL:
				mark += stopped * ability.answer_odds(actor, other)
			Ability.Answer.INTERCEPT:
				mark += stopped * 0.5 * ability.answer_odds(actor, other)
		best = maxf(best, mark)
	return best * defy_weight

# -------------------------------------------------------------------------------------------------

# What an outcome is worth in itself, walking blows, pools, stacks, conditions and gates. What
# the actor's allies have already declared counts as done: harm owed to a target leaves less of
# it to take, and a Condition promised to a unit is worth nothing twice.
func worth(actor: Entity, outcome: Outcome, battle: Battle) -> float:
	var mark: float = 0.0
	var claims: Array[Outcome] = _claims(actor, battle)
	var tally: Dictionary[Entity, float] = _claimed_harm(actor, battle)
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
	for gate: CheckGate in outcome.gates:
		var odds: float = gate.chance()
		mark += odds * worth(actor, gate.then, battle)
		mark += (1.0 - odds) * worth(actor, gate.otherwise, battle)
	for gain: Reward in outcome.gains:
		if gain.lost and gain.item != null:
			mark -= float(gain.item.article.value) * GAIN_WORTH
	return mark

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The best outcome over the edge: every deed at every target, a Defiance held counted against
# what the rest of the turn would buy with the best deed found — so a unit that holds gives up
# as many of those as its Energy would have paid for.
func _best(actor: Entity, battle: Battle, edge: float) -> Outcome:
	var best: Outcome = null
	var top: float = edge
	var holding: Outcome = null
	var hold_mark: float = -INF
	for deed: Action in actor.deeds():
		for order: Order in deed.targets(actor, battle):
			var made: Outcome = deed.outcome(order, battle)
			if not made.valid:
				continue
			var mark: float = score(made, battle)
			if made.holds != null:
				if mark > hold_mark:
					holding = made
					hold_mark = mark
			elif mark > top:
				best = made
				top = mark
	if holding == null or hold_mark <= edge:
		return best
	var turns: float = 1.0
	if best != null and best.order.action.kind == Action.Kind.ACTION:
		turns = maxf(floorf(float(actor.energy) / float(maxi(best.cost, 1))), 1.0)
	return holding if best == null or hold_mark > top * turns else best

# How much one point of a deed's cost weighs, by the pool it comes out of.
func _price_weight(deed: Action) -> float:
	match deed.kind:
		Action.Kind.SPELL:
			return power_weight
		Action.Kind.DEFIANCE:
			return essence_weight
	return cost_weight

# How much of the move in front of it a Defiance's answer takes away: all of it when it cancels
# or takes the blow itself, none when it only strikes first.
func _undone(deed: Action, _reply: Outcome) -> float:
	var ability: Ability = deed as Ability
	if ability == null or ability.answer == Ability.Answer.STRIKE:
		return 0.0
	return 1.0

# The hardest-hitting deed a unit has, which is roughly what cancelling its move takes away.
func _strongest(unit: Entity) -> int:
	var best: int = 0
	for deed: Action in unit.deeds():
		best = maxi(best, deed.power())
	return best

# What the actor's allies have declared they will do, as outcomes: every standing intent but the
# actor's own.
func _claims(actor: Entity, battle: Battle) -> Array[Outcome]:
	var found: Array[Outcome] = []
	for other: Entity in battle.units():
		var aim: Intent = other.declared
		if other != actor and not actor.hostile(other) and aim != null and aim.standing() \
				and aim.outcome != null:
			found.append(aim.outcome)
	return found

# The harm the actor's allies have declared against each unit, on average.
func _claimed_harm(actor: Entity, battle: Battle) -> Dictionary[Entity, float]:
	var owed: Dictionary[Entity, float] = {}
	for one: Outcome in _claims(actor, battle):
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

# A blow's worth, discounting the damage past what the target can take, and negative on allies.
func _blow_worth(actor: Entity, blow: Hit, tally: Dictionary[Entity, float]) -> float:
	if blow.target == null:
		return 0.0
	var much: float = blow.expected()
	if much <= 0.0:
		return 0.0
	var spent: float = tally.get(blow.target, 0.0)
	var room: float = maxf(float(blow.target.life) - spent, 0.0)
	tally[blow.target] = spent + much
	var told: float = (minf(much, room) + maxf(much - room, 0.0) * spill_weight) * harm_weight
	return told if actor.hostile(blow.target) else -told * FRIENDLY_SCALE

# A pool change's worth, capping healing at what is missing and negating it on a foe.
func _flow_worth(actor: Entity, flow: PoolChange) -> float:
	var gain: float = ESSENCE_WORTH if flow.pool == Vitals.Pool.ESSENCE else 1.0
	var much: float = float(flow.amount)
	if flow.amount > 0 and flow.pool == Vitals.Pool.LIFE:
		much = float(mini(flow.amount, flow.unit.vitals().life - flow.unit.life))
	var mark: float = much * gain * (mend_weight if flow.amount > 0 else harm_weight)
	return -mark if actor.hostile(flow.unit) else mark

# Stacks of an element gained or lost: a bane is good on a foe and bad on a friend, a boon the
# other way round, each stack at the element's own worth.
func _dose_worth(actor: Entity, dose: ElementChange) -> float:
	var kind: Element = Element.of(dose.key)
	if kind == null or dose.unit == null:
		return 0.0
	var mark: float = float(dose.amount) * kind.worth * element_weight
	if not kind.bane:
		mark = -mark
	return mark if actor.hostile(dose.unit) else -mark

# A condition landing or lifting, and nothing at all when it would change nothing.
func _charm_worth(actor: Entity, charm: ConditionChange) -> float:
	if charm.lifted:
		return -_condition_worth(actor, charm.unit, charm.condition) \
				if charm.unit.wears(charm.condition) else 0.0
	elif charm.unit.wears(charm.condition):
		return 0.0
	return _condition_worth(actor, charm.unit, charm.condition)

# What one condition is worth: a lost turn, how much harder or softer blows land, and the
# attributes it raises or lowers, good on a friend and bad on a foe as it helps or hinders.
func _condition_worth(actor: Entity, unit: Entity, cure: Condition) -> float:
	var harm: float = 0.0
	if cure.skips:
		harm += SKIP_WORTH
	harm += (cure.hurt_scale - 1.0) * FRAIL_WORTH
	if cure.boost != null:
		var lift: int = cure.boost.strength + cure.boost.dexterity + cure.boost.intellect \
				+ cure.boost.psyche
		harm -= float(lift) * BOOST_WORTH
	harm -= float(cure.bonus + cure.potency + cure.mending) * BOOST_WORTH
	harm -= cure.keen * FRAIL_WORTH
	var mark: float = harm if actor.hostile(unit) else -harm
	return mark * status_weight
