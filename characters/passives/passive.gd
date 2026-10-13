class_name Passive
extends Rule

# What a Character carries into every fight (SOURCE.md): their Identity Passive, their Traits'
# and one from every ring worn. Each is plain numbers and switches, off unless set, so a Passive
# is authored in the inspector, and an Entity reads them all summed into one (`merged()`), worked
# out once when it is built: what it adds to the bearer's pools and blows, how its Strikes, its
# Aid and its bursts land, what it forbids (a keystone's price), and what answers what (thorns,
# a retort, a barrier for a barrier). Where a number answers a moment of the fight, the passive
# answers it itself, in the hooks below, each passive for its own numbers: a fall, a kill, a
# blow struck, a turn or a round opening or closing, stacks laid, and the shaping of the
# bearer's own Actions before anyone reads them. A Passive with a rule of its own beyond these
# (an Identity's) is a script that extends this one (characters/passives/kinds).
#
# A feature's Passive (SOURCE.md, Bodies and Stances) also carries the creature or the shape and
# the numbers that go with it: the beast as a mount, with Life of its own and a charge, or at the
# bearer's side biting whoever they strike; the creature called as one more in the line; the
# beast's shape to change into; the decoy set beside them. Each is a placeholder every Character
# may replace with their own (`Character.mount` and the like).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MAX_FIELDS: Array[StringName] = [&"barrier_floor", &"brood", &"shelter", &"sic_ease",
		&"creature_share", &"executes", &"chain_factor", &"decoy_hits", &"skin_share",
		&"regrows", &"nirs_scales", &"returns_blows"]
const KEPT_APART: Array[StringName] = [&"per_tier", &"thorn_stacks", &"strike_leaves_level",
		&"display_name", &"blurb", &"hurt_scale", &"boost", &"mount_share", &"bite",
		&"life_price", &"script"]
const RECOILED: StringName = &"recoiled_round"
const REWOUND: StringName = &"rewound"

# -------------------------------------------------------------------------------------------------

@export var per_tier: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Numbers")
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
@export var endures: int = 0
@export var harm_ease: int = 0
@export var life_price: float = 0.0
@export var prey_scale: float = 1.0
@export var regrowth: float = 0.0
@export var sweep_guard: float = 1.0
@export var steadfast: bool = false
@export var shelter: float = 0.0
@export var glamour: bool = false
@export var night_tide: int = 0
@export var defend_essence: int = 0
@export var barrier_floor: int = 0

# -------------------------------------------------------------------------------------------------

@export_group("Strikes")
@export var strike_scale: float = 1.0
@export var bloodied_scale: float = 1.0
@export var reckless: bool = false
@export var overwhelm_scale: float = 1.0
@export var strike_wear: int = 0
@export var feral_wear: int = 0
@export var crit_factor: float = 1.0
@export var extra_strikes: int = 0
@export var splits: bool = false
@export var myriad: bool = false
@export var dice: bool = false
@export var one_point: bool = false
@export var executes: float = 0.0
@export var strike_strips: int = 0
@export var hex_strips: int = 0
@export var hex_unmakes_guard: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Aid and scales")
@export var aid_life_scale: float = 1.0
@export var aid_power: int = 0
@export var aid_life_extra: int = 0
@export var aid_cleanses: bool = false
@export var return_to_sender: bool = false
@export var all_scale: float = 1.0
@export var patience_scale: float = 1.0
@export var versatile_scale: float = 1.0
@export var focus_scale: float = 1.0
@export var converge_scale: float = 1.0
@export var scales: bool = false
@export var cowing: bool = false
@export var tyrant: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Guard")
@export var heavy_hand: bool = false
@export var fortress: bool = false
@export var counterweight: bool = false
@export var juggernaut: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Elements")
@export var burst_essence: int = 0
@export var burst_power: int = 0
@export var burst_extra: int = 0
@export var burst_taken: float = 1.0
@export var chain_factor: float = 0.0
@export var burst_cap_cut: int = 0
@export var arc: bool = false
@export var wash: bool = false
@export var shared_boon: bool = false
@export var maelstrom: bool = false
@export var mutable: bool = false
@export var persistence: bool = false
@export var unending: bool = false
@export var recoil: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Economy and limits")
@export var cost_cut: int = 0
@export var no_empower: bool = false
@export var null_ward: bool = false
@export var blood_magic: bool = false
@export var transmute: bool = false
@export var exchange: bool = false
@export var acts_last: bool = false
@export var echoes_all: bool = false
@export var echoes_empowered: bool = false
@export var no_strikes: bool = false
@export var no_aid: bool = false
@export var no_ward: bool = false
@export var no_defend: bool = false
@export var no_shift: bool = false
@export var no_sweeps: bool = false
@export var no_repeat: bool = false
@export var no_healing: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Falls and kills")
@export var carrion_power: int = 0
@export var despoil: bool = false
@export var grave_return: bool = false
@export var shrapnel: bool = false
@export var lingering_death: bool = false
@export var long_break: bool = false
@export var revenant: bool = false
@export var returns_blows: float = 0.0
@export var rewinds: bool = false
@export var shared_fortune: bool = false
@export var nirs_scales: float = 0.0
@export var branching: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Revocation")
@export var watch: bool = false
@export var deny: bool = false
@export var shatter_guard: bool = false
@export var verdict: bool = false
@export var recant: bool = false
@export var forfeit: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Answers")
@export var thorn: Element = null
@export var thorn_stacks: int = 1
@export var thorn_any_blow: bool = false
@export var thorn_needs_guard: bool = false
@export var retort: Ability = null
@export var strike_leaves: Condition = null
@export var strike_leaves_level: int = 1

# -------------------------------------------------------------------------------------------------

@export_group("Features")
@export var mount: Beast = null
@export var mount_share: float = 0.5
@export var charge_scale: float = 1.0
@export var charge_wear: int = 0
@export var companion: Beast = null
@export var bite: Ability = null
@export var sic_ease: float = 0.0
@export var bite_scale: float = 1.0
@export var summon: Summon = null
@export var creature_share: float = 0.0
@export var brood: int = 0
@export var titan: bool = false
@export var exoskeleton: bool = false
@export var soul_bound: bool = false
@export var regrows: float = 0.0
@export var shape: Shape = null
@export var skin_share: float = 0.0
@export var molt: bool = false
@export var beast_within: bool = false
@export var shapeless: bool = false
@export var decoy: Summon = null
@export var decoy_hits: int = 0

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

# Every number of a roll of passives as one, read field by field off the script: a switch on when
# any turns it on, a count or a share summed, a scale (a number that is 1 when it does nothing)
# multiplied, a few kept at their highest (MAX_FIELDS), the cheapest Life an Essence, the
# attributes summed, and the first mount (with its share), beast (with its bite), creature, shape
# and decoy among them.
static func merged(roll: Array[Passive]) -> Passive:
	var made: Passive = Passive.new()
	var plain: Passive = Passive.new()
	var fields: Array[Dictionary] = made.get_script().get_script_property_list()
	for one: Passive in roll:
		made.hurt_scale *= one.hurt_scale
		if one.boost != null:
			made.boost = one.boost.plus(made.boost)
		if one.life_price > 0.0:
			made.life_price = one.life_price if made.life_price <= 0.0 \
					else minf(made.life_price, one.life_price)
		if one.mount != null and made.mount == null:
			made.mount_share = one.mount_share
		if one.companion != null and made.companion == null:
			made.bite = one.bite
		for field: Dictionary in fields:
			var name: StringName = field["name"]
			if int(field["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0 \
					or KEPT_APART.has(name):
				continue
			made.set(name, Passive._merge(name, made.get(name), one.get(name), plain.get(name)))
	return made

# Two values of one field merged, by what the field holds and what it is when it does nothing.
static func _merge(name: StringName, held: Variant, more: Variant, idle: Variant) -> Variant:
	match typeof(more):
		TYPE_BOOL:
			return bool(held) or bool(more)
		TYPE_INT:
			return maxi(int(held), int(more)) if MAX_FIELDS.has(name) else int(held) + int(more)
		TYPE_FLOAT:
			if MAX_FIELDS.has(name):
				return maxf(float(held), float(more))
			return float(held) * float(more) if is_equal_approx(float(idle), 1.0) \
					else float(held) + float(more)
		TYPE_OBJECT:
			return held if held != null else more
	return held

# =================================================================================================
# HOOKS
# =================================================================================================

# A blow on the bearer: an enemy that struck it takes the bearer's thorn (its stacks of that
# element; only for a blow in melee unless any blow will do, and only while the bearer holds a
# barrier when it says so) and its retort (a light hit, in melee), and a barrier the blow spent
# costs the striker one of its own (Counterweight).
func on_struck(bearer: Entity, blow: Hit, _battle: Battle) -> Outcome:
	var striker: Entity = blow.source
	if blow.reflex or striker == null or blow.action == null or not striker.alive() \
			or not striker.hostile(bearer):
		return null
	var made: Outcome = Outcome.natural()
	var melee: bool = blow.action.delivered() == Action.Delivery.MELEE
	if thorn != null and thorn_stacks > 0 and (thorn_any_blow or melee) \
			and (not thorn_needs_guard or bearer.guard > 0):
		var laid: Array[ElementDose] = [ElementDose.of(thorn, thorn_stacks)]
		ElementBrew.of(striker, striker.stacks, laid, bearer).record(made)
	if retort != null and melee and bearer.alive():
		var back: Hit = retort.damage_on(bearer, striker)
		back.reflex = true
		back.remarks.append(tr(display_name))
		made.strike(back)
	if counterweight and blow.barred and striker.guard > 0:
		made.flows.append(PoolChange.drain(striker, Vitals.Pool.GUARD, 1, tr(display_name)))
	return made if not made.barren() else null

# An enemy the bearer put down: the boon it wore taken by a Strike (Despoil), the ally it last
# struck given back the Life of that blow (Grave Return), and what the blow dealt past its Life
# split among the others (Shrapnel).
func on_vanquish(bearer: Entity, blow: Hit, battle: Battle) -> Outcome:
	var fallen: Entity = blow.target
	var made: Outcome = Outcome.natural()
	if despoil and blow.action != null and blow.action.form_of(bearer) == Action.Form.STRIKE:
		for worn: Condition in fallen.worn():
			if not worn.bane:
				made.effects.append(ConditionChange.at_level(bearer, worn,
						maxi(fallen.level_of(worn), 1)).by(bearer) if worn.levelled()
						else ConditionChange.upon(bearer, worn).by(bearer))
				break
	if grave_return and fallen.last_struck != null and is_instance_valid(fallen.last_struck) \
			and fallen.last_struck.alive() and not fallen.last_struck.hostile(bearer):
		made.flows.append(PoolChange.restore(fallen.last_struck, Vitals.Pool.LIFE,
				fallen.last_dealt, tr(display_name)))
	if shrapnel and blow.overkill > 0:
		var others: Array[Entity] = []
		for one: Entity in battle.units():
			if one.hostile(bearer) and one != fallen:
				others.append(one)
		for one: Entity in others:
			var shard: Hit = Hit.upon(one, bearer, maxi(roundi(float(blow.overkill)
					/ float(others.size())), 1), blow.attribute)
			shard.reflex = true
			shard.remarks.append(tr(display_name))
			made.strike(shard)
	return made if not made.barren() else null

# Anyone falling: an enemy's fall gives the bearer Power (Carrion), and passes the harms it wore
# to the enemy with the least Life, at their levels (Lingering Death).
func on_felled(bearer: Entity, fallen: Entity, battle: Battle) -> Outcome:
	if not fallen.hostile(bearer):
		return null
	var made: Outcome = Outcome.natural()
	if carrion_power > 0:
		made.flows.append(PoolChange.restore(bearer, Vitals.Pool.POWER, carrion_power,
				tr(display_name)))
	if lingering_death:
		var next: Entity = MarkPassive.pick(bearer, battle, fallen, false)
		if next != null:
			for worn: Condition in fallen.worn():
				if worn.bane and worn.levelled():
					made.effects.append(ConditionChange.at_level(next, worn,
							maxi(fallen.level_of(worn), 1)).by(bearer))
	return made if not made.barren() else null

# An Action the bearer gave: it is set to sound again at the start of their next turn, at half,
# for nothing, when every Action does (Echoing Soul) or it was empowered (Refrain).
func on_acted(bearer: Entity, done: Outcome, _battle: Battle) -> Outcome:
	var order: Order = done.order
	if order == null or order.free or order.listed() is Defend or order.listed() is Use:
		return null
	if echoes_all or (echoes_empowered and order.empowered()):
		bearer.echo_orders.append(order)
	return null

# The first harmful stack laid on the bearer each round goes back onto whoever laid it (Recoil).
func on_dosed(bearer: Entity, dose: ElementChange, battle: Battle) -> Outcome:
	if not recoil or dose.layer == null or not is_instance_valid(dose.layer) \
			or not dose.layer.alive() or not dose.layer.hostile(bearer) \
			or bearer.counter(RECOILED) == battle.cycle.round_number:
		return null
	bearer.set_counter(RECOILED, battle.cycle.round_number)
	var made: Outcome = Outcome.natural()
	made.doses.append(ElementChange.of(bearer, dose.key, -1, tr(display_name)))
	var laid: Array[ElementDose] = [ElementDose.of(Element.of(dose.key), 1)]
	ElementBrew.of(dose.layer, dose.layer.stacks, laid, bearer).record(made)
	return made

# As the bearer's turn opens: a barrier at least (Steadfast), and the Life their blows took coming
# back (Return).
func on_turn_opened(bearer: Entity, _battle: Battle) -> Outcome:
	var made: Outcome = Outcome.natural()
	if barrier_floor > 0 and bearer.guard < barrier_floor:
		made.flows.append(PoolChange.shield(bearer, barrier_floor - bearer.guard,
				tr(display_name)))
	if returns_blows > 0.0 and bearer.returning > 0:
		var back: PoolChange = PoolChange.restore(bearer, Vitals.Pool.LIFE, bearer.returning,
				tr(display_name))
		back.forced = true
		made.flows.append(back)
		bearer.returning = 0
	return made if not made.barren() else null

# As the bearer's turn closes: one fighting on past their fall falls now, scarred twice
# (Revenant).
func on_turn_closed(bearer: Entity, _battle: Battle) -> Outcome:
	if not revenant or bearer.counter(&"undying") != 1:
		return null
	bearer.set_counter(&"undying", 2)
	var made: Outcome = Outcome.natural()
	var end: PoolChange = PoolChange.drain(bearer, Vitals.Pool.LIFE, bearer.life,
			tr(display_name))
	made.flows.append(end)
	return made

# As the fight opens: the bearer in the shape they cannot leave (Beast Within).
func on_fight_opened(bearer: Entity, _battle: Battle) -> Outcome:
	if not beast_within or bearer.shape() == null or bearer.shifted:
		return null
	var made: Outcome = Outcome.natural()
	made.changes.append(StateChange.shift(bearer))
	return made

# As a round closes: the bearer's share of Life and that of the enemy with the most move a tenth
# toward each other (Nír's Scales); and, once a fight, the ally worst off, under a quarter of
# their Life, goes back to how they stood when the round opened (Rewind).
func on_round_closed(bearer: Entity, battle: Battle) -> Outcome:
	var made: Outcome = Outcome.natural()
	if nirs_scales > 0.0:
		_even_scales(bearer, battle, made)
	if rewinds and bearer.counter(REWOUND) == 0:
		var worst: Entity = null
		for one: Entity in battle.side(bearer.team):
			if one.share_of_life() < 0.25 and (worst == null
					or one.share_of_life() < worst.share_of_life()):
				worst = one
		if worst != null:
			bearer.set_counter(REWOUND, 1)
			made.changes.append(StateChange.rewind(bearer, worst))
	return made if not made.barren() else null

# Bends what one of the bearer's own Actions does before anyone reads it: what their Strikes and
# Hexes strip, what their Strikes leave, cost or give (a Fracture, a barrier spent or gained, an
# enemy put down under a share of its Life), and what their Aid adds (Power, Life, a stack taken
# off and sent back to whoever laid it); and a change of shape throwing harmful stacks off.
func shape_outcome(bearer: Entity, made: Outcome, _battle: Battle) -> void:
	if made.order == null:
		return
	var form: Action.Form = made.order.listed().form_of(bearer)
	var harmed: Array[Entity] = _harmed(bearer, made)
	if form == Action.Form.STRIKE:
		_shape_strike(bearer, made, harmed)
	if (form == Action.Form.STRIKE and strike_strips > 0) or (form == Action.Form.HEX
			and (strike_strips > 0 or hex_strips > 0)):
		var count: int = maxi(strike_strips, hex_strips) if form == Action.Form.HEX \
				else strike_strips
		for one: Entity in harmed:
			_strip(one, count, made)
	if form == Action.Form.AID:
		_shape_aid(bearer, made)
	if molt and made.order.listed() is Ability and (made.order.listed() as Ability).shifts:
		for key: StringName in bearer.stacks:
			made.doses.append(ElementChange.of(bearer, key, -bearer.stacks[key],
					tr(display_name)))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Every enemy an outcome lands a blow on or puts something on, each once.
func _harmed(bearer: Entity, made: Outcome) -> Array[Entity]:
	var found: Array[Entity] = []
	for one: Entity in made.touched():
		if one.hostile(bearer) and one.alive():
			found.append(one)
	return found

# What the bearer's Strike also does: the Condition it leaves (Ringing Blows), a barrier it costs
# them (Reckless) or gives them (Juggernaut), and an enemy left under a share of its Life put down
# (Executioner).
func _shape_strike(bearer: Entity, made: Outcome, harmed: Array[Entity]) -> void:
	if strike_leaves != null:
		for one: Entity in harmed:
			made.effects.append(ConditionChange.at_level(one, strike_leaves,
					strike_leaves_level).by(bearer))
	if reckless and bearer.guard > 0:
		made.flows.append(PoolChange.drain(bearer, Vitals.Pool.GUARD, 1, tr(display_name)))
	if juggernaut:
		made.flows.append(PoolChange.shield(bearer, 1, tr(display_name)))
	if executes <= 0.0:
		return
	var left: Dictionary[Entity, int] = {}
	for blow: Hit in made.blows:
		var mark: Entity = blow.target
		if mark == null or not mark.hostile(bearer):
			continue
		left[mark] = left.get(mark, mark.life) - blow.amount
		var floor_left: float = float(mark.vitals().life) * executes
		if left[mark] > 0 and float(left[mark]) < floor_left:
			blow.raw += left[mark]
			blow.amount += left[mark]
			blow.remarks.append(tr(display_name))
			left[mark] = 0
	pass

# What the bearer's Aid also gives every ally it lands on: Power (Nurture), a little Life
# (Restore), the last harmful stack taken off (Cleansing) and sent back onto whoever laid it
# (Return to Sender).
func _shape_aid(bearer: Entity, made: Outcome) -> void:
	for one: Entity in made.touched():
		if one.hostile(bearer) or not one.alive():
			continue
		if aid_power > 0:
			made.flows.append(PoolChange.restore(one, Vitals.Pool.POWER, aid_power,
					tr(display_name)))
		if aid_life_extra > 0:
			made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE, aid_life_extra
					+ roundi(float(bearer.score(Attributes.Kind.PSYCHE)) * 0.5),
					tr(display_name)))
		if aid_cleanses and not one.stacks.is_empty() \
				and not MendCleansePassive._taken(made, one):
			var key: StringName = one.last_stacked()
			made.doses.append(ElementChange.of(one, key, -1, tr(display_name)))
	if not return_to_sender:
		return
	var sent: Array[ElementChange] = []
	for dose: ElementChange in made.doses:
		if dose.amount < 0 and not dose.unit.hostile(bearer) and dose.burst <= 0:
			sent.append(dose)
	for dose: ElementChange in sent:
		var layer: Entity = dose.unit.stack_layers.get(dose.key, null)
		if layer != null and is_instance_valid(layer) and layer.alive() \
				and layer.hostile(bearer):
			var laid: Array[ElementDose] = [ElementDose.of(Element.of(dose.key), -dose.amount)]
			ElementBrew.of(layer, layer.stacks, laid, bearer).record(made)
	pass

# Takes boons off an enemy: so many of them, the last it gained first, and with Unmaking every
# barrier above its whole as well.
func _strip(one: Entity, count: int, made: Outcome) -> void:
	var boons: Array[Condition] = []
	for worn: Condition in one.worn():
		if not worn.bane:
			boons.append(worn)
	boons.reverse()
	for index: int in range(mini(count, boons.size())):
		made.effects.append(ConditionChange.off(one, boons[index]))
	if hex_unmakes_guard and one.guard > one.guard_whole():
		made.flows.append(PoolChange.drain(one, Vitals.Pool.GUARD, one.guard - one.guard_whole(),
				tr(display_name)))
	pass

# Moves the bearer's share of Life and that of the enemy with the most a tenth of each one's
# whole toward each other.
func _even_scales(bearer: Entity, battle: Battle, made: Outcome) -> void:
	var richest: Entity = null
	for one: Entity in battle.units():
		if one.hostile(bearer) and (richest == null
				or one.share_of_life() > richest.share_of_life()):
			richest = one
	if richest == null or is_equal_approx(richest.share_of_life(), bearer.share_of_life()):
		return
	var gainer: Entity = bearer if richest.share_of_life() > bearer.share_of_life() else richest
	var loser: Entity = richest if gainer == bearer else bearer
	made.flows.append(PoolChange.restore(gainer, Vitals.Pool.LIFE, maxi(roundi(float(
			gainer.vitals().life) * nirs_scales), 1), tr(display_name)))
	made.flows.append(PoolChange.drain(loser, Vitals.Pool.LIFE, maxi(roundi(float(
			loser.vitals().life) * nirs_scales), 1), tr(display_name)))
	pass
