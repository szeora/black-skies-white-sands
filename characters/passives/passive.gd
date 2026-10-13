class_name Passive
extends Rule

# What a Character carries into every fight: two from their race, one from each archetype, their
# traits' and one from every ring worn. Each is plain numbers, off unless set, so a Passive is
# authored in the inspector: what it adds to the bearer's blows, criticals, stacks, healing, Life
# and kept Power, and the races' own — Power for every empty place in the party, a fall survived,
# harmful Conditions landing lighter, Items costing less, Essence for every burst set off, barriers
# that take more of a sweep's blow, empowered forms paid in Life, more damage against the
# afflicted, Life regrown every turn, an element laid on whoever strikes them in melee, bursts
# that count a stack more or hurt them less, Guard that nothing worn lowers, and shelter for the
# allies standing beside them.
# An Entity reads them all summed into one (`merged()`), worked out once when it is built.
#
# An archetype's Passive may also be a way of playing (GAME.md, Archetypes), which is a creature
# or a shape and the numbers that go with it: a mount ridden into the fight, with Life of its own
# and a charge; a companion that bites whoever its Hunter strikes; a creature summoned as a fifth
# in the line; a beast's shape to change into. Each is a placeholder every Character may replace
# with their own (`Character.mount` and the like).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var per_tier: bool = false

# -------------------------------------------------------------------------------------------------

@export var bonus: int = 0
@export var keen: float = 0.0
@export var potency: int = 0
@export var mending: int = 0
@export var vigor: int = 0
@export var life_share: float = 0.0
@export var guard_bonus: int = 0
@export var power_bonus: int = 0
@export var essence_bonus: int = 0
@export var foresight: bool = false

# -------------------------------------------------------------------------------------------------

@export var endures: int = 0
@export var harm_ease: int = 0
@export var burst_essence: int = 0
@export var sweep_guard: float = 1.0
@export var life_price: float = 0.0
@export var prey_scale: float = 1.0
@export var regrowth: float = 0.0
@export var thorn: Element = null
@export var thorn_stacks: int = 1
@export var thorn_any_blow: bool = false
@export var thorn_needs_guard: bool = false
@export var strike_leaves: Condition = null
@export var strike_leaves_level: int = 1
@export var night_tide: int = 0
@export var defend_essence: int = 0
@export var burst_extra: int = 0
@export var burst_taken: float = 1.0
@export var steadfast: bool = false
@export var shelter: float = 0.0
@export var glamour: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Ways of playing")
@export var mount: Beast = null
@export var mount_share: float = 0.5
@export var charge_scale: float = 1.0
@export var charge_wear: int = 0
@export var companion: Beast = null
@export var bite: Ability = null
@export var sic_ease: float = 0.0
@export var summon: Summon = null
@export var shape: Shape = null

# =================================================================================================
# METHODS
# =================================================================================================

# This passive as a ring of that tier carries it: every number it grants multiplied by the tier
# when it grows with one, as a copy so the authored file is never written to.
func at_tier(tier: int) -> Passive:
	if not per_tier or tier <= 1:
		return self
	var made: Passive = duplicate() as Passive
	made.bonus = bonus * tier
	made.keen = keen * float(tier)
	made.potency = potency * tier
	made.mending = mending * tier
	made.vigor = vigor * tier
	made.life_share = life_share * float(tier)
	made.guard_bonus = guard_bonus * tier
	made.power_bonus = power_bonus * tier
	made.essence_bonus = essence_bonus * tier
	return made

# Every number of a roll of passives as one: sums added, shares multiplied, the most Power kept,
# the cheapest Life an Essence, whatever any one of them switches on, and the first mount,
# companion, summon and shape among them.
static func merged(roll: Array[Passive]) -> Passive:
	var made: Passive = Passive.new()
	for one: Passive in roll:
		made.hurt_scale *= one.hurt_scale
		if one.boost != null:
			made.boost = one.boost.plus(made.boost)
		made.bonus += one.bonus
		made.keen += one.keen
		made.potency += one.potency
		made.mending += one.mending
		made.vigor += one.vigor
		made.life_share += one.life_share
		made.guard_bonus += one.guard_bonus
		made.power_bonus += one.power_bonus
		made.essence_bonus += one.essence_bonus
		made.foresight = made.foresight or one.foresight
		made.endures += one.endures
		made.harm_ease += one.harm_ease
		made.burst_essence += one.burst_essence
		made.sweep_guard *= one.sweep_guard
		if one.life_price > 0.0:
			made.life_price = one.life_price if made.life_price <= 0.0 \
					else minf(made.life_price, one.life_price)
		made.prey_scale *= one.prey_scale
		made.regrowth += one.regrowth
		made.burst_extra += one.burst_extra
		made.burst_taken *= one.burst_taken
		made.steadfast = made.steadfast or one.steadfast
		made.shelter = maxf(made.shelter, one.shelter)
		made.glamour = made.glamour or one.glamour
		made.night_tide += one.night_tide
		made.defend_essence += one.defend_essence
		if one.mount != null and made.mount == null:
			made.mount = one.mount
			made.mount_share = one.mount_share
		made.charge_scale *= one.charge_scale
		made.charge_wear += one.charge_wear
		if one.companion != null and made.companion == null:
			made.companion = one.companion
			made.bite = one.bite
		made.sic_ease = maxf(made.sic_ease, one.sic_ease)
		if one.summon != null and made.summon == null:
			made.summon = one.summon
		if one.shape != null and made.shape == null:
			made.shape = one.shape
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# An enemy that strikes the bearer takes the bearer's thorn: its stacks of that element, which may
# burst like any other; only for a blow struck in melee, unless any blow will do, and only while
# the bearer holds a barrier, when it says so.
func on_struck(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	if thorn == null or thorn_stacks <= 0 or blow.reflex or blow.source == null \
			or blow.action == null or not blow.source.alive() or not blow.source.hostile(bearer):
		return null
	if not thorn_any_blow and blow.action.delivered() != Action.Delivery.MELEE:
		return null
	if thorn_needs_guard and bearer.guard <= 0:
		return null
	var made: Outcome = Outcome.natural()
	var laid: Array[ElementDose] = [ElementDose.of(thorn, thorn_stacks)]
	ElementBrew.of(blow.source, blow.source.stacks, laid, bearer).record(made)
	return made

# The bearer's Strikes leave a Condition on every enemy they land on (Ringing Blows), when it says
# so.
func shape_outcome(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	if strike_leaves == null or made.order == null \
			or made.order.listed().form_of(bearer) != Action.Form.STRIKE:
		return
	var marked: Array[Entity] = []
	for blow: Hit in made.blows:
		if blow.target != null and blow.target.hostile(bearer) and blow.amount > 0 \
				and not marked.has(blow.target):
			marked.append(blow.target)
			made.effects.append(ConditionChange.at_level(blow.target, strike_leaves,
					strike_leaves_level).by(bearer))
	pass
