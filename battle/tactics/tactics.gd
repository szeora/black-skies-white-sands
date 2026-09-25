class_name Tactics
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SAP_WORTH: int = 8
const MARK_WORTH: float = 32.0
const TAUNT_WORTH: float = 8.0
const VULNERABLE_WORTH: float = 4.0
const SKIP_WORTH: float = 24.0
const HIDE_WORTH: float = 8.0
const ESSENCE_WORTH: float = 2.0
const GAIN_WORTH: float = 0.25
const HAZARD_HORIZON: int = 2
const FRIENDLY_SCALE: float = 2.0
const STEP_TOLL: float = 2.0
const DECLARE_EDGE: float = 0.0

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""

# -------------------------------------------------------------------------------------------------

@export var harm_weight: float = 1.0
@export var kill_weight: float = 24.0
@export var cost_weight: float = 0.25
@export var power_weight: float = 2.0
@export var threat_weight: float = 1.0
@export var exposed_weight: float = 1.0
@export var hazard_weight: float = 1.0
@export var status_weight: float = 1.0
@export var mend_weight: float = 1.0
@export var caution_weight: float = 1.0
@export var spill_weight: float = 0.25
@export var stir_edge: float = 4.0
@export var answer_edge: float = 2.0

# =================================================================================================
# METHODS
# =================================================================================================

# The best action this unit can take, scored across every deed, option and target it has, after
# holding to what it declared it would do (hold_to()).
func plan(actor: Entity, battle: Battle) -> Outcome:
	var held: Outcome = hold_to(actor, battle)
	if held != null:
		return held
	var best: Outcome = null
	var top: float = stir_edge
	var here: float = standing(actor, actor.area, battle)
	for deed: Action in actor.deeds():
		var picks: Array[StringName] = [&""]
		picks.append_array(actor.options(deed))
		for order: Order in deed.targets(actor, battle):
			for pick: StringName in picks:
				var made: Outcome = deed.outcome(order.with_option(pick), battle)
				if not made.valid or made.cost <= 0:
					continue
				var mark: float = score(made, battle, here)
				if mark > top:
					best = made
					top = mark
	return best

# What this unit means to do on its next turn, said now: the best deed it could do with its
# Energy whole, from where it stands or from one step away (worth a little less, for the step).
# Anything worth doing at all is declared, even under the stir edge, since a foe that says what
# it will do and then idles tells the party nothing.
func declare(actor: Entity, battle: Battle) -> Intent:
	if actor.area == null or not actor.alive():
		return null
	var stood: BattleArea = actor.area
	var had: int = actor.energy
	var whole: int = actor.vitals().energy + actor.carry()
	var walk: Move = _walk(actor)
	var spots: Array[BattleArea] = [stood]
	if walk != null and not actor.rooted():
		for there: BattleArea in stood.near():
			if battle.formation.has_room(there, actor):
				spots.append(there)
	var best: Outcome = null
	var top: float = DECLARE_EDGE
	for spot: BattleArea in spots:
		actor.area = spot
		actor.energy = whole if spot == stood else whole - walk.price(actor)
		var here: float = standing(actor, spot, battle)
		for deed: Action in actor.deeds():
			if deed is Move:
				continue
			for order: Order in deed.targets(actor, battle):
				var made: Outcome = deed.outcome(order, battle)
				if not made.valid or made.cost <= 0:
					continue
				var mark: float = score(made, battle, here) - (STEP_TOLL if spot != stood else 0.0)
				if mark > top:
					best = made
					top = mark
	actor.area = stood
	actor.energy = had
	return Intent.of(best) if best != null else null

# The deed this unit declared, or the step that brings it within reach, while that still means
# anything, and null when neither can be done. An area strike whose area has emptied still
# lands, on nobody, which is the point of seeing it coming. The enemy phase spends the
# declaration once a deed other than a step is taken (PhaseEnemy.process()).
func hold_to(actor: Entity, battle: Battle) -> Outcome:
	var aim: Intent = actor.declared
	if aim == null or not aim.standing() or not aim.deed.affordable(actor):
		return null
	var made: Outcome = aim.deed.outcome(aim.order(), battle)
	if made.valid:
		return made
	var sweep: OffensiveAction = aim.deed as OffensiveAction
	if aim.area != null and sweep != null and sweep.can_sweep(actor, aim.area, battle):
		return Outcome.granted(aim.order(), aim.deed.price(actor))
	var walk: Move = _walk(actor)
	if walk == null:
		return null
	var stood: BattleArea = actor.area
	var had: int = actor.energy
	for order: Order in walk.targets(actor, battle):
		actor.area = order.area
		actor.energy = had - walk.price(actor)
		var then: bool = aim.deed.affordable(actor) and aim.deed.outcome(aim.order(), battle).valid
		actor.area = stood
		actor.energy = had
		if then:
			return walk.outcome(order, battle)
	return null

# One outcome's total worth: what it does, the kills, its cost, and where it leaves the actor.
func score(outcome: Outcome, battle: Battle, here: float) -> float:
	var actor: Entity = outcome.order.actor
	var mark: float = worth(actor, outcome, battle)
	var owed: Dictionary[Entity, float] = _claimed_harm(actor, battle)
	for doomed: Entity in outcome.kills():
		if owed.get(doomed, 0.0) >= float(doomed.life + doomed.shell):
			continue
		mark += kill_weight if actor.hostile(doomed) else -kill_weight * FRIENDLY_SCALE
	var spell: bool = outcome.order.action.spell
	mark -= float(outcome.cost) * (power_weight if spell else cost_weight)
	var landing: BattleArea = outcome.landing()
	if landing != actor.area:
		mark += standing(actor, landing, battle) - here
	return mark

# -------------------------------------------------------------------------------------------------

# What an outcome is worth in itself, walking blows, pools, hazards, conditions, steps and gates.
# What the actor's allies have already declared counts as done (_claims()): harm owed to a
# target leaves less of it to take, a hazard promised to an area is what a new one replaces, and
# a Condition promised to a unit is worth nothing twice.
func worth(actor: Entity, outcome: Outcome, battle: Battle) -> float:
	var mark: float = 0.0
	var claims: Array[Outcome] = _claims(actor, battle)
	var tally: Dictionary[Entity, float] = _claimed_harm(actor, battle)
	for blow: Hit in outcome.blows:
		mark += _blow_worth(actor, blow, tally)
	for flow: PoolChange in outcome.flows:
		mark += _flow_worth(actor, flow)
	for sky: HazardChange in outcome.weathers:
		var crowd: Array[Entity] = battle.formation.within(sky.area)
		var before: HazardChange = HazardChange.over(sky.area, sky.area.hazard,
				sky.area.hazard_left)
		for one: Outcome in claims:
			for promised: HazardChange in one.weathers:
				if promised.area == sky.area:
					before = promised
		mark += _sky_worth(actor, sky.hazard, sky.rounds, crowd)
		mark -= _sky_worth(actor, before.hazard, before.rounds, crowd)
	for charm: ConditionChange in outcome.effects:
		if not charm.lifted and _promised(claims, charm):
			continue
		mark += _charm_worth(actor, charm, battle)
	for step: Step in outcome.steps:
		if step.forced and step.unit != actor and actor.hostile(step.unit):
			mark += float(reach_power(step.unit, step.from, battle)
					- reach_power(step.unit, step.to, battle)) * threat_weight
	for gate: CheckGate in outcome.gates:
		var odds: float = gate.chance()
		mark += odds * worth(actor, gate.then, battle)
		mark += (1.0 - odds) * worth(actor, gate.otherwise, battle)
	for gain: Reward in outcome.gains:
		mark += float(gain.currency) * GAIN_WORTH
		if gain.item != null:
			mark += float(gain.item.article.value) * GAIN_WORTH
	for echo: DelayedAction in outcome.echoes:
		mark += float(echo.action.power()) * harm_weight
	return mark

# What a spot is worth to stand in: what it reaches, what reaches it, and what burns there.
func standing(actor: Entity, area: BattleArea, battle: Battle) -> float:
	var peril: float = _peril(actor)
	var mark: float = float(reach_power(actor, area, battle)) * threat_weight
	mark -= float(exposure(actor, area, battle)) * exposed_weight * peril
	if area.hazard != null:
		mark -= float(_bite(area.hazard)) * hazard_weight * peril
	return mark

# Whether taking an offered reaction gains more than it costs.
func answer(reactor: Entity, offer: ReactionOffer, pending: Outcome, battle: Battle) -> bool:
	if reactor == null or offer == null or pending == null:
		return false
	var before: float = worth(reactor, pending, battle)
	var after: float = worth(reactor, offer.deed.respond(reactor, pending, battle), battle)
	var gain: float = after - before
	gain -= float(offer.deed.price(reactor)) * (power_weight if offer.deed.spell else cost_weight)
	return gain > answer_edge

# The hardest-hitting deed this unit could land on a foe from that spot.
func reach_power(actor: Entity, area: BattleArea, battle: Battle) -> int:
	var best: int = 0
	for deed: Action in actor.deeds():
		if deed.power() <= best:
			continue
		for there: BattleArea in battle.formation.reachable(actor, deed.reach, area):
			if _holds_rival(actor, there, battle):
				best = deed.power()
				break
	return best

# How many foes could reach that spot with something that hurts.
func exposure(actor: Entity, area: BattleArea, battle: Battle) -> int:
	var tally: int = 0
	if actor.hidden():
		return tally
	for other: Entity in battle.units():
		if not actor.hostile(other):
			continue
		for deed: Action in other.deeds():
			if deed.power() > 0 and battle.formation.reachable(other, deed.reach).has(area):
				tally += 1
				break
	return tally

# =================================================================================================
# OPERATIONS
# =================================================================================================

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

# The actor's Move, if it has one.
func _walk(actor: Entity) -> Move:
	for deed: Action in actor.deeds():
		if deed is Move:
			return deed as Move
	return null

# Whether any foe of the actor stands in that area.
func _holds_rival(actor: Entity, area: BattleArea, battle: Battle) -> bool:
	for other: Entity in battle.formation.within(area):
		if actor.hostile(other):
			return true
	return false

# How much a hazard hurts to stand in, netting its ward and its mending against its condition.
func _bite(hazard: Hazard) -> int:
	var sting: int = 0
	if hazard.condition != null:
		var cure: Condition = hazard.condition
		sting = (cure.burn + cure.strain * 2 + cure.sap * SAP_WORTH) * maxi(cure.turns, 1)
	return sting - hazard.ward - hazard.mend

# A multiplier that grows as the actor gets hurt, so a wounded unit weighs danger heavier.
func _peril(actor: Entity) -> float:
	var whole: int = actor.vitals().life
	if whole <= 0:
		return 1.0
	return 1.0 + caution_weight * (1.0 - clampf(float(actor.life) / float(whole), 0.0, 1.0))

# A blow's worth, discounting the damage past what the target can take, and negative on allies.
func _blow_worth(actor: Entity, blow: Hit, tally: Dictionary[Entity, float]) -> float:
	if blow.target == null:
		return 0.0
	var much: float = blow.expected()
	if much <= 0.0:
		return 0.0
	var spent: float = tally.get(blow.target, 0.0)
	var room: float = maxf(float(blow.target.life + blow.target.shell) - spent, 0.0)
	tally[blow.target] = spent + much
	var told: float = minf(much, room) + maxf(much - room, 0.0) * spill_weight
	told *= harm_weight
	return told if actor.hostile(blow.target) else -told * FRIENDLY_SCALE

# A pool change's worth, capping healing at what is missing and negating it on a foe.
func _flow_worth(actor: Entity, flow: PoolChange) -> float:
	var gain: float = ESSENCE_WORTH if flow.pool == Vitals.Pool.ESSENCE else 1.0
	var whole: Vitals = flow.unit.vitals()
	var much: float = float(flow.amount)
	if flow.amount > 0 and flow.pool == Vitals.Pool.LIFE:
		much = float(mini(flow.amount, whole.life - flow.unit.life))
	var mark: float = much * gain * (mend_weight if flow.amount > 0 else harm_weight)
	return -mark if actor.hostile(flow.unit) else mark

# A hazard's worth over an area, by how many foes minus friends would stand in it.
func _sky_worth(actor: Entity, hazard: Hazard, rounds: int, crowd: Array[Entity]) -> float:
	if hazard == null or rounds <= 0:
		return 0.0
	var rivals: int = 0
	var friends: int = 0
	for unit: Entity in crowd:
		if actor.hostile(unit):
			rivals += 1
		else:
			friends += 1
	var span: float = float(mini(rounds, HAZARD_HORIZON))
	return float(_bite(hazard) * (rivals - friends)) * span * hazard_weight

# A condition landing or lifting, and nothing at all when it would change nothing.
func _charm_worth(actor: Entity, charm: ConditionChange, battle: Battle) -> float:
	if charm.lifted:
		return -_condition_worth(actor, charm.unit, charm.condition, battle) \
				if charm.unit.wears(charm.condition) else 0.0
	elif charm.unit.wears(charm.condition):
		return 0.0
	return _condition_worth(actor, charm.unit, charm.condition, battle)

# What one condition is worth: its damage, its openings, and the turn it may cost.
func _condition_worth(actor: Entity, unit: Entity, cure: Condition, battle: Battle) -> float:
	var span: float = float(clampi(cure.turns, 1, HAZARD_HORIZON))
	var harm: float = float(cure.burn + cure.strain * 2 + cure.sap * SAP_WORTH) * span
	harm += cure.exposed * MARK_WORTH + float(cure.vulnerable) * VULNERABLE_WORTH
	if cure.skips:
		harm += SKIP_WORTH
	var seen: float = float(exposure(unit, unit.area, battle))
	var help: float = float(cure.guard) * seen
	if cure.hidden:
		help += seen * HIDE_WORTH
	if cure.taunt:
		help += seen * TAUNT_WORTH
	var mark: float = harm - help if actor.hostile(unit) else help - harm
	return mark * status_weight
