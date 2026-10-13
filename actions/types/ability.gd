class_name Ability
extends Action

# The one authored kind of Action: every Action and Skill in the game is one of these, told apart
# by its data. It may strike (damage driven by an attribute, met by the target's Guard), spend
# the target's stacks for more damage, mend a pool, lay stacks of one or more elements on an
# enemy (which may burst, GAME.md, Elements), and cleanse a friend. Nothing it does is rolled
# but its critical hits. Its rules text is whole sentences with the action's own numbers filled in
# (`summary()`): its own `rules` when one is written, a standard sentence for each thing it does
# otherwise.
#
# Beyond that it has the verbs kits are written in, each plain data, each off unless set:
#
# - Conditions put on at a level, on the target or on the user (`grants`);
# - several blows: a fixed number (`strikes`), or one for every stack the target carries
#   (`flurry`); a share of the blow for the enemies standing beside the target (`splash`);
# - more damage against a target under half its Life, and more mending for a friend under half
#   theirs (`cull_scale`), and for every enemy intent naming the user (`intent_bonus`);
# - a blow that ignores Guard (`pierces`), wears poise outright (`poise_wear`), gives its Power
#   back when it Breaks its target (`break_refund`), or is a critical hit on a target none of
#   whose intents names the user (`ambush`);
# - stacks spent for damage: one element's (`spends`) or every element's (`spends_all`), taken
#   off or left standing (`spend_keeps`);
# - stacks added to every element the target already carries (`swells`), a stack of whichever
#   element was laid last this turn (`echoes`), harmful stacks blown off the user's side onto the
#   target (`gathers`), and elements burst on the spot whatever their count (`detonates`);
# - a mend for the user's whole side beside the blow (`tends`), and Life for every stack taken
#   off a friend (`absolves`);
# - damage and mending that grow with the level of a Condition the user wears, spent or kept
#   (`scales_with`);
# - what follows when the blow puts its target down (`kill_grants`, `kill_moves`);
# - an action that may only be aimed at whoever wears a Condition (`hunts`);
# - and what the archetypes' ways of playing ask of a Skill: a share of the target's whole Life
#   restored (`mend_share`), the user changing shape (`shifts`), their companion set on the
#   target (`sics`, laying Blood with every bite when `sic_bleeds`), and their summoned creature
#   called back at a share of its Life if it is gone or hurried on for so many turns if it
#   stands (`calls`, `call_share`, `call_turns`).
#
# A rider's first melee blow of a turn is a charge (Entity.charging()): half again the blow and a
# point of poise, on the first blow it lands only. An enemy a Hunter's companion is set on deals
# less to anyone but that Hunter (Entity.hounded()).
#
# An action aimed at a side where someone wears a mirror (Condition.reflect) lands on its own user
# instead, once, and whatever that bursts is the mirror's bearer's.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RULE_VALUES: Array[String] = ["damage", "driver", "mend", "pool", "attribute", "stacks",
		"element", "laid", "spent", "bonus", "purge", "cost", "essence"]
const EVERY: int = 9

# -------------------------------------------------------------------------------------------------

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

# -------------------------------------------------------------------------------------------------

@export var strikes: int = 1
@export var splash: float = 0.0
@export var pierces: bool = false
@export var poise_wear: int = 0
@export var break_refund: bool = false
@export var ambush: bool = false
@export var spends_all: bool = false
@export var spend_keeps: bool = false
@export var swells: int = 0
@export var detonates: int = 0
@export var absolves: int = 0

# -------------------------------------------------------------------------------------------------

@export_group("Ways of playing")
@export var mend_share: float = 0.0
@export var shifts: bool = false
@export var sics: bool = false
@export var sic_bleeds: bool = false
@export var calls: bool = false
@export var call_share: float = 0.5
@export var call_turns: int = 1

# =================================================================================================
# METHODS
# =================================================================================================

# The blow this would land on one target: the base harm and the driving attribute and what the
# actor's passives add, half again for every stack it spends, more for every enemy intent naming
# the actor, against a target under half its Life, for the level of what it scales with and
# against one who wears a harm when the actor preys on those, less what the actor's Miasma takes
# and what a companion set on the actor takes off blows at anyone but its Hunter,
# more on a Broken target. It has not met the target's Guard yet: it does when it is written into
# an outcome (Outcome.strike()), unless it pierces.
func damage_on(actor: Entity, mark: Entity, share: float = 1.0) -> Hit:
	var sum: float = float(harm) + float(actor.score(attribute)) * might + float(actor.bonus())
	var spent: int = _spendable(mark)
	if spent > 0:
		sum *= 1.0 + spend_bonus * float(spent)
	if intent_bonus > 0.0:
		sum *= 1.0 + intent_bonus * float(actor.named_by())
	if cull_scale != 1.0 and mark.life * 2 < mark.vitals().life:
		sum *= cull_scale
	var raw: float = maxf(sum, 0.0) * _scaling(actor) * actor.prey_scale(mark) \
			* actor.harm_factor() * actor.hounded(mark) * share
	var made: Hit = Hit.upon(mark, actor, mark.weathered(raw, sweeping()), attribute)
	made.action = self
	made.pierces = pierces
	made.sweep = sweeping()
	made.wear = poise_wear
	made.chance = 1.0 if ambush and not _named_by(mark, actor) \
			else clampf(crit + actor.keenness(), 0.0, 1.0)
	return made

# How much a mend restores to one friend: its base and the driving attribute, what the actor's
# passives add to healing, and more for a friend under half their Life when it says so; a mend
# of a pool with no scaling reads as its base alone.
func mend_on(actor: Entity, mark: Entity = null, share: float = 1.0) -> int:
	var sum: float = float(_mended(actor, mend, restores)) * share
	if mark != null and cull_scale != 1.0 and mark.life * 2 < mark.vitals().life:
		sum *= cull_scale
	return roundi(sum)

# How many times this strikes one target: its own count, or for a flurry once for every stack it
# carries, of any element, and never less than once.
func strikes_on(mark: Entity) -> int:
	if not flurry:
		return maxi(strikes, 1)
	var count: int = 0
	for key: StringName in mark.stacks:
		count += mark.stacks[key]
	return maxi(count, 1)

# Everyone an order lands on: the unit it names, or a whole side for a sweeping action.
func struck(order: Order, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	var actor: Entity = order.actor
	match target:
		Target.FOES:
			for one: Entity in battle.units():
				if actor.hostile(one) and (hunts == null or one.wears(hunts)):
					found.append(one)
		Target.ALLIES:
			for one: Entity in battle.units():
				if not actor.hostile(one) and _helps(actor, one):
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

# The rules as a card reads them, in whole sentences with this action's numbers filled in: its own
# `rules` when one is written (any of RULE_VALUES in braces, `{damage}`), and otherwise one
# standard sentence for each thing it does — the blow or the mend with the attribute driving it,
# the stacks it spends, the cleansing, and the stacks it lays. Every sentence is one entry in the
# string table.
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
		sentences.append(tr_n("Takes one stack of the last element off each ally.",
				"Takes {purge} stacks of the last element off each ally.", purge).format(values))
	if cleanse:
		sentences.append(tr("Takes every stack and every harmful Condition off."))
	if not doses.is_empty():
		sentences.append(tr("Lays {laid}.").format(values))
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
		"cost": cost,
		"essence": essence_cost(),
	}

# What follows when one of this action's blows puts its target down: the Conditions it grants its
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
			if one != fallen and actor.hostile(one) and (next == null or one.life < next.life):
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
# one at every unit it suits; none at all for a user without what it asks of their archetype (a
# shape, a companion, a creature), whoever's name it is done in.
func aims(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not _able(actor, battle):
		return found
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
# and Condition; or, aimed at a side that wears a mirror, what it does to its own user instead.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor, order.essence):
		return Outcome.refused(order)
	var landed: Array[Entity] = struck(order, battle)
	if landed.is_empty() or not _able(actor, battle):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var mirror: Entity = _mirror_before(actor, battle) if hostile() else null
	if mirror != null:
		_turn_back(actor, mirror, battle, made)
	else:
		_land(actor, landed, battle, made)
		if actor.charging(self) and not made.blows.is_empty():
			_charge(actor, made.blows[0])
	_play(actor, landed, battle, made)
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

# Everything this does to those it lands on: an enemy struck (and the enemies beside it, for a
# action that splashes) and laid with its stacks; a friend mended and cleansed; and its Conditions
# put on either.
func _land(actor: Entity, landed: Array[Entity], battle: Battle, made: Outcome) -> void:
	var gathered: Array[ElementDose] = _gather(actor, battle, made)
	var strong: float = made.order.strength()
	if made.order.boosted:
		var kind: Element = Element.of(battle.affinity_for(actor))
		if kind != null:
			gathered.append(ElementDose.of(kind, 1))
	var taken: int = 0
	for one: Entity in landed:
		var count: int = strikes_on(one)
		if actor.hostile(one):
			if harm > 0:
				for index: int in range(count):
					made.strike(damage_on(actor, one, strong))
				_splash(actor, one, battle, made, strong)
			_lay(actor, one, made, _laid_on(one, count, gathered, battle))
		else:
			if mend > 0:
				made.flows.append(PoolChange.restore(one, restores, mend_on(actor, one, strong)))
			if mend_share > 0.0:
				made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE,
						maxi(roundi(float(one.vitals().life) * mend_share * strong), 1)))
			taken += _cleanse(one, made)
		_grant(actor, one, made, false)
	if absolves > 0 and taken > 0:
		for one: Entity in landed:
			if not actor.hostile(one):
				made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE, absolves * taken))
	pass

# Whether the user has what this asks of their archetype's way of playing: a shape to change
# into, a companion to set on someone, a creature to call.
func _able(actor: Entity, battle: Battle) -> bool:
	if shifts and actor.shape() == null:
		return false
	if sics and actor.companion() == null:
		return false
	return not calls or battle.servant_of(actor) != null

# What this does to what the user's archetype keeps: their shape changed, their companion set on
# whoever it landed on, their creature called back if it is gone or hurried on if it stands.
func _play(actor: Entity, landed: Array[Entity], battle: Battle, made: Outcome) -> void:
	if shifts:
		made.changes.append(StateChange.shift(actor))
	if sics and not landed.is_empty() and actor.hostile(landed[0]):
		made.changes.append(StateChange.sic(actor, landed[0], sic_bleeds))
	if calls:
		var creature: Entity = battle.servant_of(actor)
		if not creature.alive():
			made.changes.append(StateChange.call_back(actor, creature,
					maxi(roundi(float(creature.vitals().life) * call_share), 1)))
		else:
			made.changes.append(StateChange.hasten(actor, creature, maxi(call_turns, 1)))
	pass

# Makes a blow the rider's charge: half again or so, and the poise it wears.
func _charge(actor: Entity, blow: Hit) -> void:
	blow.raw = roundi(float(blow.raw) * actor.charge_scale())
	blow.amount = roundi(float(blow.amount) * actor.charge_scale())
	blow.wear += actor.charge_wear()
	blow.remarks.append(tr("Charge"))
	pass

# Whether help may land on a friend: a summoned creature wears nothing the party gives it, only
# what it does for itself.
func _helps(actor: Entity, one: Entity) -> bool:
	return one.summon == null or one == actor

# A share of the blow for the enemies standing beside the one it landed on.
func _splash(actor: Entity, one: Entity, battle: Battle, made: Outcome, strong: float) -> void:
	if splash <= 0.0:
		return
	for other: Entity in battle.formation.beside(one):
		if other.alive() and actor.hostile(other):
			made.strike(damage_on(actor, other, splash * strong))
	pass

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
	return not actor.hostile(one) and _helps(actor, one)

# Whether any standing intent a unit has declared names another.
func _named_by(one: Entity, named: Entity) -> bool:
	for aim: Intent in one.declared:
		if aim.standing() and aim.target == named:
			return true
	return false

# How many stacks on a target this spends for damage: every one it carries, one element's, or
# none.
func _spendable(mark: Entity) -> int:
	if spends_all:
		var count: int = 0
		for key: StringName in mark.stacks:
			count += mark.stacks[key]
		return count
	return mark.stack(spends.key) if spends != null else 0

# How much the level of what this scales with multiplies its damage and its mending by.
func _scaling(actor: Entity) -> float:
	if scales_with == null:
		return 1.0
	return 1.0 + scale_step * float(actor.level_of(scales_with))

# How much a mend of a base amount restores to a pool: the base and the driving attribute, grown
# by what this scales with, and what the actor's passives add to healing.
func _mended(actor: Entity, base: int, pool: Vitals.Pool) -> int:
	var sum: int = roundi(float(base + roundi(float(actor.score(attribute)) * might))
			* _scaling(actor))
	if pool == Vitals.Pool.LIFE:
		sum += actor.mending()
	return maxi(sum, 0)

# The enemy of the actor whose mirror turns this back, the strongest one standing; null when
# nobody on that side wears one.
func _mirror_before(actor: Entity, battle: Battle) -> Entity:
	var found: Entity = null
	for one: Entity in battle.units():
		if actor.hostile(one) and one.mirror() > 0.0 \
				and (found == null or one.mirror() > found.mirror()):
			found = one
	return found

# Blows stacks off everyone on the actor's side, to be laid on the target: the last element each
# carries, `gathers` of its stacks, or every stack with EVERY. Returns what was taken, one dose
# an element.
func _gather(actor: Entity, battle: Battle, made: Outcome) -> Array[ElementDose]:
	var found: Array[ElementDose] = []
	if gathers <= 0:
		return found
	var taken: Dictionary[StringName, int] = {}
	for one: Entity in battle.units():
		if actor.hostile(one) or one.stacks.is_empty():
			continue
		var keys: Array[StringName] = []
		keys.assign(one.stacks.keys())
		if gathers < EVERY:
			var last: StringName = keys.back()
			keys.clear()
			keys.append(last)
		for key: StringName in keys:
			var lifted: int = one.stacks[key] if gathers >= EVERY \
					else mini(gathers, one.stacks[key])
			made.doses.append(ElementChange.of(one, key, -lifted, tr("blown away")))
			taken[key] = taken.get(key, 0) + lifted
	for key: StringName in taken:
		found.append(ElementDose.of(Element.of(key), taken[key]))
	return found

# Every dose this lays on one target: a stack more of every element it already carries for a
# action that swells them, or else its own doses (once for every strike of a flurry); what was
# gathered off the actor's side; and its echo of whichever element was laid last this turn.
func _laid_on(one: Entity, count: int, gathered: Array[ElementDose],
		battle: Battle) -> Array[ElementDose]:
	var found: Array[ElementDose] = []
	if swells > 0 and not one.stacks.is_empty():
		for key: StringName in one.stacks:
			found.append(ElementDose.of(Element.of(key), swells))
	else:
		for dose: ElementDose in doses:
			found.append(ElementDose.of(dose.element, dose.stacks * count) if count > 1 else dose)
	found.append_array(gathered)
	if echoes > 0 and not battle.runner.last_laid.is_empty():
		found.append(ElementDose.of(Element.of(battle.runner.last_laid), echoes))
	return found

# Puts this action's Conditions on a unit, as laid by someone: those meant for whoever it lands on,
# or, asked for the user's, those meant for its user.
func _grant(layer: Entity, one: Entity, made: Outcome, own: bool) -> void:
	for dose: ConditionDose in grants:
		if dose.condition != null and dose.to_actor == own:
			made.effects.append(dose.change_on(one, layer))
	pass

# Mends the Life of everyone standing on the actor's side beside whatever else this does.
func _tend(actor: Entity, battle: Battle, made: Outcome) -> void:
	if tends <= 0:
		return
	for one: Entity in battle.units():
		if not actor.hostile(one) and _helps(actor, one):
			made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE,
					_mended(actor, tends, Vitals.Pool.LIFE)))
	pass

# Lands this action on its own user in place of whoever it was aimed at, at the mirror's share of
# its strength: the blow, as one nothing answers, and every stack and Condition it lays — laid by
# the mirror's bearer, so whatever that bursts is theirs.
func _turn_back(actor: Entity, mirror: Entity, battle: Battle, made: Outcome) -> void:
	if harm > 0:
		var blow: Hit = damage_on(actor, actor, mirror.mirror())
		blow.reflex = true
		blow.remarks.append(tr("turned back"))
		made.strike(blow)
	var none: Array[ElementDose] = []
	var laying: Array[ElementDose] = _laid_on(actor, 1, none, battle)
	if not laying.is_empty():
		ElementBrew.of(actor, actor.stacks, laying, mirror, attribute).record(made)
	_grant(mirror, actor, made, false)
	pass

# Spends, lays and bursts elements on one enemy: the stacks spent come off first (unless they are
# kept), then every dose lands and every burst it sets off is written down (ElementBrew), and
# then whatever this bursts outright.
func _lay(actor: Entity, one: Entity, made: Outcome, laying: Array[ElementDose]) -> void:
	var standing: Dictionary[StringName, int] = one.stacks
	if (spends != null or spends_all) and not spend_keeps:
		standing = one.stacks.duplicate()
		for key: StringName in one.stacks:
			if spends_all or key == spends.key:
				made.doses.append(ElementChange.of(one, key, -one.stacks[key], tr("spent")))
				standing.erase(key)
	if not laying.is_empty():
		ElementBrew.of(one, standing, laying, actor, attribute).record(made)
	if detonates > 0:
		ElementBrew.bursting(one, _detonated(one), actor, attribute).record(made)
	pass

# The elements of a target this bursts outright: every one it carries, in order, or the one it
# carries most of (the first of them, when several tie).
func _detonated(one: Entity) -> Array[StringName]:
	var keys: Array[StringName] = []
	keys.assign(one.stacks.keys())
	if detonates >= EVERY or keys.size() <= 1:
		return keys
	var most: StringName = keys[0]
	for key: StringName in keys:
		if one.stacks[key] > one.stacks[most]:
			most = key
	keys.clear()
	keys.append(most)
	return keys

# Takes stacks off a friend, and says how many: `purge` of the last element they carry, and with
# `cleanse` every stack and every harmful Condition.
func _cleanse(one: Entity, made: Outcome) -> int:
	var taken: int = 0
	if cleanse:
		for key: StringName in one.stacks:
			made.doses.append(ElementChange.of(one, key, -one.stacks[key], tr("cleansed")))
			taken += one.stacks[key]
		for worn: Condition in one.worn():
			if worn.bane:
				made.effects.append(ConditionChange.off(one, worn))
	elif purge > 0 and not one.stacks.is_empty():
		var last: StringName = one.stacks.keys().back()
		taken = mini(purge, one.stacks[last])
		made.doses.append(ElementChange.of(one, last, -taken, tr("cleansed")))
	return taken
