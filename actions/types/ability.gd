class_name Ability
extends Action

# The one authored kind of Action: every deed in the game is one of these, told apart by its
# data. It may strike (damage driven by an attribute, bent by the target's Guard), spend the
# target's stacks of an element for more damage, mend a pool, lay stacks of one or more elements
# (which may burst, GAME.md, Elements), put on a Condition, and cleanse. Nothing it does is
# rolled but its critical hits. Its rules text is whole sentences with the deed's own numbers
# filled in (`summary()`): its own `rules` when one is written, a standard sentence for each thing
# it does otherwise.
#
# Beyond that it has the verbs a Character's own Actions are written in, each plain data, each
# off unless set: Conditions put on at a level, on the target or on the user (`grants`); a strike
# for every stack the target carries (`flurry`); more against a target under half its Life
# (`cull_scale`) and for every enemy intent naming the user (`intent_bonus`); harmful stacks blown
# off the user's side onto the target (`gathers`); a stack of whichever element was laid last
# this turn (`echoes`); a mend for the user's whole side beside the blow (`tends`); damage and
# mending that grow with the level of a Condition the user wears, spent or kept (`scales_with`);
# what follows when the blow puts its target down (`kill_grants`, `kill_moves`); and a deed that
# may only be aimed at whoever wears a Condition (`hunts`). A deed aimed at a side where someone
# wears a mirror (Condition.reflect) lands on its own user instead.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RULE_VALUES: Array[String] = ["damage", "driver", "mend", "pool", "attribute", "stacks",
		"element", "laid", "spent", "bonus", "purge", "condition", "cost", "essence"]
const BROKEN_PATH: String = "res://characters/conditions/broken.tres"
const GATHER_ALL: int = 9

# -------------------------------------------------------------------------------------------------

@export var basic: bool = false
@export_multiline var rules: String = ""
@export var harm: int = 0
@export var might: float = 1.0
@export var crit: float = 0.05

# -------------------------------------------------------------------------------------------------

@export var doses: Array[ElementDose] = []
@export var spends: Element = null
@export var spend_bonus: float = 0.5
@export var mend: int = 0
@export var restores: Vitals.Pool = Vitals.Pool.LIFE
@export var condition: Condition = null
@export var cleanse: bool = false
@export var purge: int = 0

# -------------------------------------------------------------------------------------------------

@export var grants: Array[ConditionDose] = []
@export var flurry: bool = false
@export var cull_scale: float = 1.0
@export var intent_bonus: float = 0.0
@export var gathers: int = 0
@export var echoes: int = 0
@export var tends: int = 0
@export var scales_with: Condition = null
@export var scale_step: float = 0.25
@export var scale_spent: bool = true
@export var kill_grants: Array[ConditionDose] = []
@export var kill_moves: Condition = null
@export var hunts: Condition = null

# =================================================================================================
# METHODS
# =================================================================================================

# The blow this would land on one target: the base harm and the driving attribute, what the
# actor's rules add, half again for every stack it spends, more for every enemy intent naming
# the actor, against a target under half its Life and for the level of what it scales with, less
# what the actor's Miasma takes, more on a Broken target, and the share of it the target's Guard
# ignores.
func damage_on(actor: Entity, mark: Entity, share: float = 1.0) -> Hit:
	var sum: float = float(harm) + float(actor.score(attribute)) * might \
			+ float(actor.bonus(self, mark))
	var remarks: PackedStringArray = []
	var spent: int = mark.stack(spends.key) if spends != null else 0
	if spent > 0:
		sum *= 1.0 + spend_bonus * float(spent)
		remarks.append(tr("%d %s spent") % [spent, Element.named(spends.key)])
	var named: int = actor.named_by() if intent_bonus > 0.0 else 0
	if named > 0:
		sum *= 1.0 + intent_bonus * float(named)
		remarks.append(tr("named %d times") % named)
	if cull_scale != 1.0 and mark.life * 2 < mark.vitals().life:
		sum *= cull_scale
		remarks.append(tr("under half Life"))
	sum *= _scaling(actor)
	if actor.harm_factor() < 1.0:
		remarks.append(tr("Miasma"))
	if mark.frailty() > 1.0:
		remarks.append(tr("Broken"))
	var guard: int = mark.guard()
	if guard > 0:
		remarks.append(tr("Guard %d%%") % guard)
	var raw: float = maxf(sum, 0.0) * actor.damage_scale(self) * actor.harm_factor() * share
	var made: Hit = Hit.upon(mark, actor, mark.guarded(raw), attribute)
	made.deed = self
	made.remarks = remarks
	made.chance = clampf(crit + actor.keenness(), 0.0, 1.0)
	return made

# How much a mend restores: its base and the driving attribute, and what the actor's rules add to
# healing; a mend of a pool with no scaling reads as its base alone.
func mend_on(actor: Entity) -> int:
	return _mended(actor, mend, restores)

# How many times this strikes one target: once, or for a flurry once for every stack it carries,
# of any element, and never less than once.
func strikes_on(mark: Entity) -> int:
	if not flurry:
		return 1
	var count: int = 0
	for key: StringName in mark.stacks:
		count += mark.stacks[key]
	return maxi(count, 1)

# The share of this that is turned back on its user when aimed at a unit: the strongest mirror
# anyone on that unit's side wears (Condition.reflect), nothing for a friend or with no mirror up.
func turned_back(actor: Entity, mark: Entity, battle: Battle) -> float:
	var share: float = 0.0
	if not actor.hostile(mark):
		return share
	for one: Entity in battle.units():
		if not one.alive() or one.hostile(mark):
			continue
		for worn: Condition in one.worn():
			share = maxf(share, worn.reflect)
	return share

# Everyone an order lands on: the unit it names, or a whole side for a sweeping deed.
func struck(order: Order, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	var actor: Entity = order.actor
	match target:
		Target.FOES:
			for one: Entity in battle.units():
				if actor.hostile(one):
					found.append(one)
		Target.ALLIES:
			for one: Entity in battle.units():
				if not actor.hostile(one):
					found.append(one)
		Target.SELF:
			found.append(actor)
		_:
			if order.target != null and order.target.alive() and _suits(actor, order.target):
				found.append(order.target)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# The Power this costs the actor: its own cost, less what the actor's Confluence takes off.
func price(actor: Entity) -> int:
	return maxi(cost - actor.discount(), 0)

# How much harm this threatens, for the AI to weigh.
func threat() -> int:
	return harm

# The rules as a card reads them, in whole sentences with this deed's numbers filled in: its own
# `rules` when one is written (any of RULE_VALUES in braces, `{damage}`), and otherwise one
# standard sentence for each thing it does — the blow or the mend with the attribute driving it,
# the stacks it spends, the cleansing, and the stacks and the Condition it lays. Every sentence is
# one entry in the string table.
func summary() -> String:
	var values: Dictionary = rule_values()
	if not rules.is_empty():
		return tr(rules).format(values)
	var sentences: PackedStringArray = []
	if harm > 0:
		sentences.append((tr("Deals {damage} damage plus {driver}.") if might > 0.0
				else tr("Deals {damage} damage.")).format(values))
	if spends != null:
		sentences.append(tr("Deals {bonus}% more for every {spent} stack on the target, "
				+ "spending them all.").format(values))
	if mend > 0:
		sentences.append((tr("Restores {mend} {pool} plus {driver}.") if might > 0.0
				else tr("Restores {mend} {pool}.")).format(values))
	if purge > 0:
		sentences.append(tr_n("Cleanses one stack of the last element on each ally.",
				"Cleanses {purge} stacks of the last element on each ally.", purge).format(values))
	if cleanse:
		sentences.append(tr("Ends every harmful element and Condition."))
	if not doses.is_empty() or condition != null:
		sentences.append(_laying_sentence().format(values))
	return " ".join(sentences) if not sentences.is_empty() else tr(blurb)

# The values a rules text is written round, each by its name in RULE_VALUES, in the player's
# language.
func rule_values() -> Dictionary:
	var first: ElementDose = doses.front() if not doses.is_empty() else null
	return {
		"damage": harm,
		"driver": _driver_text(),
		"mend": mend,
		"pool": tr(Vitals.POOLS[restores]),
		"attribute": tr(Attributes.NAMES[attribute]),
		"stacks": first.stacks if first != null else 0,
		"element": tr(first.element.display_name) if first != null and first.element != null
				else "",
		"laid": _doses_text(),
		"spent": tr(spends.display_name) if spends != null else "",
		"bonus": roundi(spend_bonus * 100.0),
		"purge": purge,
		"condition": tr(condition.display_name) if condition != null else "",
		"cost": cost,
		"essence": empower_cost,
	}

# What follows when one of this deed's blows puts its target down: the Conditions it grants its
# user for the kill, and the Condition it carries from the fallen to the enemy with the least
# Life left, at the level the fallen wore, still answering to whoever laid it.
func on_felled(actor: Entity, blow: Hit, battle: Battle) -> Outcome:
	if kill_grants.is_empty() and kill_moves == null:
		return null
	var made: Outcome = Outcome.natural()
	for dose: ConditionDose in kill_grants:
		made.effects.append(dose.change_on(actor, actor))
	var fallen: Entity = blow.target
	if kill_moves != null and fallen.wears(kill_moves):
		var next: Entity = null
		for one: Entity in battle.units():
			if one.alive() and one != fallen and actor.hostile(one) \
					and (next == null or one.life < next.life):
				next = one
		if next != null:
			var layer: Entity = kill_moves.laid_by(fallen)
			made.effects.append(ConditionChange.at_level(next, kill_moves, maxi(
					fallen.level_of(kill_moves), 1)).by(layer if layer != null else actor))
	return made

# Whom this is aimed at, in a few words for its card: for one that hunts, an enemy wearing that.
func aim_text() -> String:
	if hunts != null and target == Target.FOE:
		return tr("One enemy wearing %s") % tr(hunts.display_name)
	return super.aim_text()

# Every order this could be given, by what it aims at, when the actor has the Power for it.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	if not affordable(actor):
		return []
	return aims(actor, battle)

# Every order this could be aimed as, whatever it costs: one at a whole side, one at the user, or
# one at every unit it suits.
func aims(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	match target:
		Target.FOES, Target.ALLIES:
			var made: Order = Order.everyone(actor, self)
			if not struck(made, battle).is_empty():
				found.append(made)
		Target.SELF:
			found.append(Order.on(actor, self, actor))
		_:
			for one: Entity in battle.units():
				if _suits(actor, one):
					found.append(Order.on(actor, self, one))
	return found

# What the order does to everyone it lands on: every blow, mend, cleansing, spent stack, burst
# and Condition.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor, order.essence):
		return Outcome.refused(order)
	var landed: Array[Entity] = struck(order, battle)
	if landed.is_empty():
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var gathered: Array[ElementDose] = _gather(actor, battle, made)
	var turned: bool = false
	for one: Entity in landed:
		var share: float = turned_back(actor, one, battle)
		if share > 0.0:
			if not turned:
				_turn_back(actor, share, battle, made)
			turned = true
			continue
		var count: int = strikes_on(one)
		if harm > 0 and actor.hostile(one):
			for index: int in range(count):
				made.blows.append(damage_on(actor, one))
		if mend > 0 and not actor.hostile(one):
			made.flows.append(PoolChange.restore(one, restores, mend_on(actor)))
		if not actor.hostile(one):
			_cleanse(one, made)
		_lay(actor, one, made, _laid_on(count, gathered, battle))
		_grant(actor, one, made, false)
	_grant(actor, actor, made, true)
	_tend(actor, battle, made)
	if scales_with != null and scale_spent and actor.level_of(scales_with) > 0:
		made.effects.append(ConditionChange.off(actor, scales_with))
	if made.barren():
		return Outcome.refused(order)
	return made

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The attribute driving a blow or a mend, as the words after "plus": "half Intellect".
func _driver_text() -> String:
	var named: String = tr(Attributes.NAMES[attribute])
	var shares: Dictionary[float, String] = {0.25: tr("a quarter of {attribute}"),
			0.5: tr("half {attribute}"), 1.0: tr("{attribute}"), 2.0: tr("twice {attribute}")}
	for share: float in shares:
		if absf(might - share) < 0.01:
			return shares[share].format({"attribute": named})
	return tr("{factor} times {attribute}").format({"factor": str(snappedf(might, 0.01)),
			"attribute": named})

# The stacks this lays, as the words of its rules: "1 Air and 1 Bolt".
func _doses_text() -> String:
	var parts: PackedStringArray = []
	for dose: ElementDose in doses:
		if dose.element != null:
			parts.append("%d %s" % [dose.stacks, tr(dose.element.display_name)])
	if parts.size() <= 1:
		return "".join(parts)
	return tr("{most} and {last}").format({"most": ", ".join(parts.slice(0, -1)),
			"last": parts[-1]})

# The sentence for the stacks and the Condition this lays on a foe, or grants a friend.
func _laying_sentence() -> String:
	var laid: String = "{condition}"
	if not doses.is_empty():
		laid = tr("{laid} and {condition}") if condition != null else "{laid}"
	if not hostile():
		return tr("Grants {laid}.").replace("{laid}", laid)
	return tr("Lays {laid}.").replace("{laid}", laid)

# Whether one unit may be aimed at by this: a living enemy for a strike (one wearing what this
# hunts, when it hunts), a living friend for help.
func _suits(actor: Entity, one: Entity) -> bool:
	if one == null or not one.alive():
		return false
	match target:
		Target.FOE, Target.FOES:
			return actor.hostile(one) and (hunts == null or one.wears(hunts))
		Target.SELF:
			return one == actor
	return not actor.hostile(one)

# How much the level of what this scales with multiplies its damage and its mending by.
func _scaling(actor: Entity) -> float:
	if scales_with == null:
		return 1.0
	return 1.0 + scale_step * float(actor.level_of(scales_with))

# How much a mend of a base amount restores to a pool: the base and the driving attribute, grown
# by what this scales with, and what the actor's rules add to healing.
func _mended(actor: Entity, base: int, pool: Vitals.Pool) -> int:
	var sum: int = roundi(float(base + roundi(float(actor.score(attribute)) * might))
			* _scaling(actor))
	if pool == Vitals.Pool.LIFE:
		sum += actor.mending()
	return maxi(sum, 0)

# Blows harmful stacks off everyone on the actor's side, to be laid on the target: the last
# harmful element each carries, `gathers` of its stacks, or every harmful stack with GATHER_ALL.
# Returns what was taken, one dose an element.
func _gather(actor: Entity, battle: Battle, made: Outcome) -> Array[ElementDose]:
	var taken: Dictionary[StringName, int] = {}
	if gathers > 0:
		for one: Entity in battle.units():
			if not one.alive() or actor.hostile(one):
				continue
			var banes: Array[StringName] = []
			for key: StringName in one.stacks:
				var carried: Element = Element.of(key)
				if carried != null and carried.bane:
					banes.append(key)
			if gathers < GATHER_ALL and banes.size() > 1:
				var last: StringName = banes.back()
				banes.clear()
				banes.append(last)
			for key: StringName in banes:
				var lifted: int = one.stacks[key] if gathers >= GATHER_ALL \
						else mini(gathers, one.stacks[key])
				made.doses.append(ElementChange.of(one, key, -lifted, actor, tr("blown away")))
				taken[key] = taken.get(key, 0) + lifted
	var found: Array[ElementDose] = []
	for key: StringName in taken:
		found.append(_dose(Element.of(key), taken[key]))
	return found

# Every dose this lays on one target: its own, once for every strike of a flurry, what was
# gathered off the actor's side, and its echo of whichever element was laid last this turn.
func _laid_on(count: int, gathered: Array[ElementDose], battle: Battle) -> Array[ElementDose]:
	var found: Array[ElementDose] = []
	for dose: ElementDose in doses:
		found.append(_dose(dose.element, dose.stacks * count) if count > 1 else dose)
	found.append_array(gathered)
	var last: Element = Element.of(battle.runner.last_laid) if echoes > 0 \
			and not battle.runner.last_laid.is_empty() else null
	if last != null:
		found.append(_dose(last, echoes))
	return found

# One dose of an element, made on the spot.
func _dose(element: Element, stacks: int) -> ElementDose:
	var made: ElementDose = ElementDose.new()
	made.element = element
	made.stacks = stacks
	return made

# Puts this deed's Conditions on a unit: those meant for whoever it lands on, or, asked for the
# actor's, those meant for its user.
func _grant(actor: Entity, one: Entity, made: Outcome, own: bool) -> void:
	for dose: ConditionDose in grants:
		if dose.condition != null and dose.to_actor == own:
			made.effects.append(dose.change_on(one, actor))
	pass

# Mends the Life of everyone standing on the actor's side beside whatever else this does.
func _tend(actor: Entity, battle: Battle, made: Outcome) -> void:
	if tends <= 0:
		return
	for one: Entity in battle.units():
		if one.alive() and not actor.hostile(one):
			made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE,
					_mended(actor, tends, Vitals.Pool.LIFE)))
	pass

# Lands this deed on its own user in place of whoever it was aimed at, at a share of its
# strength: the blow, as one nothing answers, and every stack and Condition it lays.
func _turn_back(actor: Entity, share: float, battle: Battle, made: Outcome) -> void:
	if harm > 0:
		var blow: Hit = damage_on(actor, actor, share)
		blow.reflex = true
		blow.remarks.append(tr("turned back"))
		made.blows.append(blow)
	var none: Array[ElementDose] = []
	_lay(actor, actor, made, _laid_on(1, none, battle))
	_grant(actor, actor, made, false)
	pass

# Spends, lays and bursts elements on one unit and puts on the Condition: the stacks spent come
# off first, then every dose lands (stronger by what the actor's rules add), and every burst it
# sets off deals its blow (or, for Light, its mend) and leaves its Condition, on the unit or on
# the actor as the element says.
func _lay(actor: Entity, one: Entity, made: Outcome, laying: Array[ElementDose]) -> void:
	var standing: Dictionary[StringName, int] = one.stacks.duplicate()
	if spends != null and actor.hostile(one) and standing.get(spends.key, 0) > 0:
		made.doses.append(ElementChange.of(one, spends.key, -standing[spends.key], actor,
				tr("spent")))
		standing.erase(spends.key)
	if not laying.is_empty():
		var brewed: ElementBrew = ElementBrew.of(one, standing, laying, actor, actor.potency())
		var burst_at: Dictionary[StringName, ElementBurst] = {}
		for burst: ElementBurst in brewed.bursts:
			burst_at[burst.key] = burst
		for key: StringName in brewed.changes:
			var change: ElementChange = ElementChange.of(one, key, brewed.changes[key], actor)
			if burst_at.has(key):
				change.burst = burst_at[key].stacks
			made.doses.append(change)
		for burst: ElementBurst in brewed.bursts:
			_burst(actor, one, burst, made)
	if condition != null:
		made.effects.append(ConditionChange.upon(one, condition))
	pass

# One burst's blow or mend and its Condition.
func _burst(actor: Entity, one: Entity, burst: ElementBurst, made: Outcome) -> void:
	var kind: Element = Element.of(burst.key)
	if kind.heals:
		made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE, burst.amount,
				tr("%s burst") % tr(kind.display_name)))
	else:
		var blow: Hit = Hit.upon(one, actor, one.guarded(float(burst.amount)), kind.attribute)
		blow.reflex = true
		blow.remarks.append(tr("%s burst") % tr(kind.display_name))
		if burst.chained > 0:
			blow.remarks.append(tr("chain %d") % (burst.chained + 1))
		made.blows.append(blow)
	if kind.condition != null:
		var bearer: Entity = actor if kind.to_burster else one
		made.effects.append(ConditionChange.at_level(bearer, kind.condition, burst.stacks))
	pass

# Takes stacks off a friend: `purge` of the last harmful element they carry, and with `cleanse`
# every harmful element and Condition.
func _cleanse(one: Entity, made: Outcome) -> void:
	if cleanse:
		for key: StringName in one.stacks:
			var carried: Element = Element.of(key)
			if carried != null and carried.bane:
				made.doses.append(ElementChange.of(one, key, -one.stacks[key], null,
						tr("cleansed")))
		for worn: Condition in one.worn():
			if worn.bane:
				made.effects.append(ConditionChange.off(one, worn))
		return
	if purge <= 0:
		return
	var last: StringName = &""
	for key: StringName in one.stacks:
		var carried: Element = Element.of(key)
		if carried != null and carried.bane:
			last = key
	if not last.is_empty():
		made.doses.append(ElementChange.of(one, last, -mini(purge, one.stacks[last]), null,
				tr("cleansed")))
	pass
