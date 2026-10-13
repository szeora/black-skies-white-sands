class_name Ability
extends Action

# The one authored kind of Action: every Action in the game is one of these, told apart by its
# data (SOURCE.md, Actions). It may strike (damage driven by an attribute, met by the target's
# Guard), lay stacks of one or more elements on an enemy (which may burst, SOURCE.md, Elements),
# mend a pool, cleanse a friend and put Conditions on. Nothing it does is rolled but its critical
# hits. Its rules text is whole sentences with the action's own numbers filled in (`summary()`):
# its own `rules` when one is written, a standard sentence for each thing it does otherwise.
#
# Beyond that it has the verbs the kits are written in, each plain data, each off unless set:
#
# - whom it suits: only an enemy wearing a Condition (`hunts`; for a `unique` one, laid by the
#   user), carrying an element (`carries`), or under a share of its Life (`under_share`); and,
#   to help, a fallen ally raised at a share of their Life (`raises`);
# - how many blows: a fixed number (`strikes`), one for every stack the target carries (`flurry`,
#   twice as many on a target wearing `flurry_doubled_by`), or one for every enemy standing
#   (`per_enemy`); a share of the blow for the enemies standing beside the target (`splash`, laying
#   its stacks there too with `splash_lays`);
# - how hard: more against a target under a share of its Life (`cull_scale` under `cull_share`),
#   for every enemy intent naming the user (`intent_bonus`), against a target whose intent names
#   the user (`named_scale`), while the user is under half their Life (`wounded_scale`), for every
#   blow the user took since their last turn (`taken_step`), against a target that struck the
#   user this round (`vengeance_scale`), once the user has parried since their last turn
#   (`parried_scale`), against one wearing a Condition the user laid (`marked`, `marked_scale`),
#   and with the level of a Condition the user wears, spent or kept (`scales_with`);
# - a blow that ignores Guard (`pierces`), wears poise outright (`poise_wear`), or is a critical
#   hit on a target none of whose intents names the user (`ambush`);
# - stacks: its own (`doses`), a stack more of every element the target carries (`swells`), one
#   of whichever element was laid last this round (`echoes`), the harmful stacks blown off the
#   user's side onto the target (`gathers`), every stack the target carries moved onto another
#   enemy (`moves_stacks`) or copied onto every other (`copies_stacks`, and its harms with
#   `copies_harms`), every ally's stacks drawn onto the user, whose bursts land on the enemies
#   instead and whose own doses go on every enemy (`draws_harms`), stacks spent for damage (`spends`, `spends_all`), and elements burst
#   on the spot whatever their count (`detonates`, or one element with `bursts_element`, its
#   Condition the higher by `burst_levels`);
# - help: barriers gained, even above the whole (`shields`), a pool mended (`mend`, `restores`),
#   stacks and harms taken off (`purge`, `cleanse`), an ally acting at once (`hastens`);
# - Conditions: put on at a level (`grants`), a target's harms deepened (`deepens`), a target's
#   boons taken (`steals_boons`), its barriers broken (`breaks_guard`), and a target sent to the
#   end of the next round (`delays`);
# - what an enemy it puts down pays its user's passives (`vanquish_times`);
# - the web's gifts: an enemy's declared Action struck out or halved (`averts`, at `avert_share`;
#   with Watch, the first one naming an ally), an ally given back what the last blow on them took
#   (`undoes`), a share of the user's own Life paid (`self_toll`, Pact), and every stack the other
#   enemies carry drawn onto the target (`draws_foes`, Gather);
# - and what a feature asks of a Call or a Shift (SOURCE.md, Bodies and Stances): the user
#   changing shape (`shifts`), their beast set on the target (`sics`), their creature called back
#   or hurried on (`calls`), a decoy of them set beside them (`decoys`).
#
# An enemy Action aimed at a side where someone wears a mirror (Condition.reflect) lands on its own
# user instead, once; one its user is misdirected into (Condition.misdirects), or aimed first at
# one whose glamour stands (Entity.glamour_ready()), lands on the user's own neighbour. Whatever
# either bursts is the mirror's or the misdirector's.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RULE_VALUES: Array[String] = ["damage", "driver", "mend", "pool", "attribute", "stacks",
		"element", "laid", "spent", "bonus", "purge", "cost", "essence", "raise"]
const EVERY: int = 9
const MYRIAD_SHARE: float = 0.5
const VERDICT_WEAR: int = 2
const SPLIT_SHARE: float = 0.5

# -------------------------------------------------------------------------------------------------

@export_multiline var rules: String = ""
@export var harm: int = 0
@export var might: float = 1.0
@export var crit: float = 0.05

# -------------------------------------------------------------------------------------------------

@export_group("Whom it suits")
@export var hunts: Condition = null
@export var carries: Element = null
@export var under_share: float = 0.0
@export var raises: float = 0.0

# -------------------------------------------------------------------------------------------------

@export_group("Blows")
@export var strikes: int = 1
@export var flurry: bool = false
@export var flurry_doubled_by: Condition = null
@export var per_enemy: bool = false
@export var splash: float = 0.0
@export var splash_lays: bool = false
@export var pierces: bool = false
@export var poise_wear: int = 0
@export var ambush: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("How hard")
@export var cull_scale: float = 1.0
@export var cull_share: float = 0.5
@export var intent_bonus: float = 0.0
@export var named_scale: float = 1.0
@export var wounded_scale: float = 1.0
@export var taken_step: float = 0.0
@export var vengeance_scale: float = 1.0
@export var parried_scale: float = 1.0
@export var marked: Condition = null
@export var marked_scale: float = 1.0
@export var scales_with: Condition = null
@export var scale_step: float = 0.25
@export var scale_spent: bool = true

# -------------------------------------------------------------------------------------------------

@export_group("Elements")
@export var doses: Array[ElementDose] = []
@export var swells: int = 0
@export var echoes: int = 0
@export var gathers: int = 0
@export var moves_stacks: bool = false
@export var copies_stacks: bool = false
@export var copies_harms: bool = false
@export var draws_harms: bool = false
@export var spends: Element = null
@export var spends_all: bool = false
@export var spend_bonus: float = 0.5
@export var detonates: int = 0
@export var bursts_element: Element = null
@export var burst_levels: int = 0

# -------------------------------------------------------------------------------------------------

@export_group("Help")
@export var shields: int = 0
@export var mend: int = 0
@export var restores: Vitals.Pool = Vitals.Pool.LIFE
@export var cleanse: bool = false
@export var purge: int = 0
@export var hastens: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Gifts")
@export var averts: bool = false
@export var avert_share: float = 0.5
@export var undoes: bool = false
@export var self_toll: float = 0.0
@export var draws_foes: bool = false

# -------------------------------------------------------------------------------------------------

@export_group("Conditions")
@export var grants: Array[ConditionDose] = []
@export var deepens: int = 0
@export var steals_boons: int = 0
@export var breaks_guard: int = 0
@export var delays: bool = false
@export var vanquish_times: int = 1

# -------------------------------------------------------------------------------------------------

@export_group("Features")
@export var shifts: bool = false
@export var sics: bool = false
@export var sic_bleeds: bool = false
@export var calls: bool = false
@export var call_share: float = 0.5
@export var call_turns: int = 1
@export var decoys: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# The blow this would land on one target: the base harm and the driving attribute and what the
# actor's passives add, then everything that makes it land harder or lighter (the class header
# lists them, and Entity.outgoing_scale() adds what the actor carries and wears), at a share of
# itself (an empowered form's, an echo's, a splash's). It has not met the target's Guard yet: it
# does when it is written into an outcome (Outcome.strike()), unless it pierces.
func damage_on(actor: Entity, mark: Entity, share: float = 1.0) -> Hit:
	var sum: float = float(harm) + float(actor.score(actor.driver_of(self))) * might \
			+ float(actor.bonus())
	var spent: int = _spendable(mark)
	if spent > 0:
		sum *= 1.0 + spend_bonus * float(spent)
	if intent_bonus > 0.0:
		sum *= 1.0 + intent_bonus * float(actor.named_by())
	if cull_scale != 1.0 and float(mark.life) < float(mark.vitals().life) * cull_share:
		sum *= cull_scale
	if named_scale != 1.0 and _named_by(mark, actor):
		sum *= named_scale
	if wounded_scale != 1.0 and actor.life * 2 < actor.vitals().life:
		sum *= wounded_scale
	if taken_step > 0.0:
		sum *= 1.0 + taken_step * float(actor.blows_taken)
	if vengeance_scale != 1.0 and actor.struck_by.has(mark):
		sum *= vengeance_scale
	if parried_scale != 1.0 and actor.parried > 0:
		sum *= parried_scale
	if marked != null and marked.laid_by(mark) == actor:
		sum *= marked_scale
	var raw: float = maxf(sum, 0.0) * _scaling(actor) * actor.outgoing_scale(self, mark) \
			* actor.harm_factor() * actor.hounded(mark) * mark.allied_hurt(actor) * share
	var made: Hit = Hit.upon(mark, actor, mark.weathered(raw, sweeping()), actor.driver_of(self))
	made.action = self
	made.pierces = pierces or _shattered(actor, mark)
	made.sweep = sweeping()
	made.wear = poise_wear + _strike_wear(actor)
	made.crit_scale = actor.crit_scale()
	made.chance = 1.0 if ambush and not _named_by(mark, actor) \
			else clampf((crit + actor.keenness()) * actor.crit_factor(), 0.0, 1.0)
	return made

# How much a mend restores to one friend: its base and the driving attribute, what the actor's
# passives add to healing, and more for a friend under a share of their Life when it says so, at
# a share of itself; a mend of a pool with no scaling reads as its base alone.
func mend_on(actor: Entity, mark: Entity = null, share: float = 1.0) -> int:
	var sum: float = float(_mended(actor, mend, restores)) * share \
			* actor.mend_scale(self, restores)
	if mark != null and cull_scale != 1.0 \
			and float(mark.life) < float(mark.vitals().life) * cull_share:
		sum *= cull_scale
	return roundi(sum)

# How many times this strikes one target: its own count, once for every stack the target carries
# (a flurry, twice that on a target wearing what doubles it), or once for every unit standing on
# the target's side; never less than once.
func strikes_on(mark: Entity, battle: Battle = null, actor: Entity = null) -> int:
	var count: int = maxi(strikes, 1)
	if per_enemy and battle != null:
		count = maxi(battle.side(mark.team).size(), 1)
	elif flurry:
		var stacked: int = mark.stacked()
		if flurry_doubled_by != null and mark.wears(flurry_doubled_by):
			stacked *= 2
		count = maxi(stacked, 1)
	if count > 1 and actor != null:
		count += actor.gift().extra_strikes
	return count

# Everyone an order lands on: the unit it names, or a whole side for a sweeping action.
func struck(order: Order, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	var actor: Entity = order.actor
	match target:
		Target.FOES, Target.ALLIES:
			for one: Entity in battle.units():
				if _suits(actor, one):
					found.append(one)
		Target.SELF:
			found.append(actor)
		_:
			if order.target != null and _suits(actor, order.target):
				found.append(order.target)
			if target == Target.FOE and (actor.gift().myriad or actor.titanic()) \
					and not found.is_empty():
				for one: Entity in battle.units():
					if not found.has(one) and _suits(actor, one):
						found.append(one)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# The Power this costs the actor: its own cost, less what the actor's Confluence and their Traits
# take off (Overflow), and more what a Condition taxing them adds (Coiled).
func price(actor: Entity) -> int:
	return maxi(cost - actor.discount() - actor.cost_cut() + actor.tax(), 0)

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
		"raise": roundi(raises * 100.0),
	}

# Whom this is aimed at, in a few words for its card: for one that hunts, an enemy wearing that.
func aim_text() -> String:
	if hunts != null and target == Target.FOE:
		return tr("One enemy wearing %s") % tr(hunts.display_name)
	if carries != null and target == Target.FOE:
		return tr("One enemy carrying %s") % tr(carries.display_name)
	if raises > 0.0:
		return tr("One fallen ally")
	return super.aim_text()

# Every order this could be given, by what it aims at, when the actor has the Power for it.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	if not affordable(actor):
		return []
	return aims(actor, battle)

# Every order this could be aimed as, whatever it costs: one at a whole side, one at the user, or
# one at every unit it suits (the fallen too, for one that raises them); none at all for a user
# without what it asks of their features (a shape, a beast, a creature).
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
			for one: Entity in battle.everyone() if raises > 0.0 else battle.units():
				if _suits(actor, one):
					found.append(Order.on(actor, self, one))
			if averts and actor.gift().watch:
				for one: Entity in battle.units():
					if not actor.hostile(one) and Ability.first_naming(one, battle) != null:
						found.append(Order.on(actor, self, one))
	return found

# The first standing intent of an enemy's that names a unit, not already struck out; null with
# none (Watch).
static func first_naming(unit: Entity, battle: Battle) -> Intent:
	for one: Entity in battle.units():
		if not one.hostile(unit):
			continue
		for aim: Intent in one.declared:
			if aim.standing() and aim.target == unit and not aim.struck_out():
				return aim
	return null

# What the order does to everyone it lands on: every blow, mend, cleansing, spent stack, burst
# and Condition; or, aimed at a side that wears a mirror, what it does to its own user instead;
# or, led astray, what it does to the user's own neighbour.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor, order.essence):
		return Outcome.refused(order)
	var landed: Array[Entity] = struck(order, battle)
	if landed.is_empty() or not _able(actor, battle):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var mirror: Entity = _mirror_before(actor, battle) if hostile() else null
	var astray: Entity = _astray(actor, order, battle)
	if astray != null:
		_turn_on(actor, astray, _misdirector(actor, order), order.strength(), battle, made)
	elif mirror != null:
		_turn_on(actor, actor, mirror, mirror.mirror() * order.strength(), battle, made)
	else:
		_land(actor, landed, battle, made)
		if actor.charging(self) and not made.blows.is_empty():
			_charge(actor, made.blows[0])
	_play(actor, landed, battle, made)
	_grant(actor, actor, made, true)
	if scales_with != null and scale_spent and actor.level_of(scales_with) > 0:
		made.effects.append(ConditionChange.off(actor, scales_with))
	if made.barren():
		return Outcome.refused(order)
	return made

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Everything this does to those it lands on: an enemy struck (and the enemies beside it, for one
# that splashes), laid with its stacks, its stacks moved or copied, its harms deepened and its
# boons taken; a friend mended, cleansed, raised or hurried on; and its Conditions put on either.
func _land(actor: Entity, landed: Array[Entity], battle: Battle, made: Outcome) -> void:
	var extra: Array[ElementDose] = _gather(actor, battle, made)
	var strong: float = made.order.strength()
	if target == Target.FOE and actor.gift().myriad and landed.size() > 1:
		strong *= MYRIAD_SHARE
	if made.order.boosted:
		var kind: Element = Element.of(battle.affinity_for(actor))
		if kind != null:
			extra.append(ElementDose.of(kind, 1))
	if draws_harms:
		_draw_harms(actor, battle, made)
	if self_toll > 0.0:
		made.flows.append(PoolChange.drain(actor, Vitals.Pool.LIFE, maxi(roundi(float(
				actor.vitals().life) * self_toll), 1), tr(display_name)))
	for one: Entity in landed:
		if actor.hostile(one):
			_harm(actor, one, battle, made, strong, extra)
		else:
			_help(actor, one, made, strong)
		_grant(actor, one, made, false)
	pass

# Everything this does to one enemy: its blows, the splash beside it, its stacks laid (moved,
# copied or burst outright), its harms deepened, its boons taken, and its place in the next round.
func _harm(actor: Entity, one: Entity, battle: Battle, made: Outcome, strong: float,
		extra: Array[ElementDose]) -> void:
	var count: int = strikes_on(one, battle, actor)
	if harm > 0:
		for index: int in range(count):
			made.strike(damage_on(actor, one, strong))
		_splash(actor, one, battle, made, strong)
	if averts:
		_avert(actor, Ability.first_declared(one), made)
	if draws_foes:
		_draw_foes(actor, one, battle, made)
	if moves_stacks:
		_move_stacks(actor, one, battle, made)
	else:
		_lay(actor, one, made, _laid_on(actor, one, count, extra, battle))
	if copies_stacks:
		_copy_stacks(actor, one, battle, made)
	if deepens > 0:
		for worn: Condition in one.worn():
			if worn.bane and worn.levelled():
				made.effects.append(ConditionChange.at_level(one, worn,
						one.level_of(worn) + deepens).by(actor))
	if steals_boons > 0:
		_steal(actor, one, made)
	if breaks_guard > 0 and one.guard > 0:
		made.flows.append(PoolChange.drain(one, Vitals.Pool.GUARD, breaks_guard))
	if delays:
		made.changes.append(StateChange.delay(actor, one))
	pass

# Everything this does to one friend: a fallen ally raised, a pool mended, stacks taken off, and
# a turn taken at once.
func _help(actor: Entity, one: Entity, made: Outcome, strong: float) -> void:
	if raises > 0.0 and not one.alive():
		made.changes.append(StateChange.call_back(actor, one,
				maxi(roundi(float(one.vitals().life) * raises * strong), 1)))
		return
	if averts:
		_avert(actor, Ability.first_naming(one, actor.battle), made)
	if undoes and one.last_taken > 0:
		made.flows.append(PoolChange.restore(one, Vitals.Pool.LIFE,
				roundi(float(one.last_taken) * strong), tr(display_name)))
		if not one.stacks.is_empty():
			made.doses.append(ElementChange.of(one, one.last_stacked(), -1, tr("cleansed")))
	if shields > 0:
		made.flows.append(PoolChange.shield(one, roundi(float(shields) * strong)))
	if mend > 0:
		made.flows.append(PoolChange.restore(one, restores, mend_on(actor, one, strong)))
	_cleanse(one, made)
	if hastens and one != actor:
		made.changes.append(StateChange.hasten(actor, one, 1))
	pass

# Whether the user has what this asks of their features: a shape to change into, a beast to set
# on someone, a creature to call (or to fold round them), room for another decoy.
func _able(actor: Entity, battle: Battle) -> bool:
	if shifts and actor.shape() == null:
		return false
	if sics and actor.companion() == null:
		return false
	if decoys and (actor.gift().decoy == null
			or battle.decoys_of(actor).size() >= Battle.DECOYS_MOST):
		return false
	return not calls or battle.servant_of(actor) != null \
			or (actor.summon_kit() != null and actor.gift().exoskeleton)

# What this does to what the user's features keep: their shape changed, their beast set on
# whoever it landed on, their creature called back if it is gone or hurried on if it stands.
func _play(actor: Entity, landed: Array[Entity], battle: Battle, made: Outcome) -> void:
	if shifts:
		made.changes.append(StateChange.shift(actor))
	if sics and not landed.is_empty() and actor.hostile(landed[0]):
		made.changes.append(StateChange.sic(actor, landed[0], sic_bleeds))
	if calls:
		_call(actor, battle, made)
	if decoys:
		made.changes.append(StateChange.decoy(actor))
	pass

# Calls the user's creature (SOURCE.md, Creation's Summon): folded round them at its share of
# their Life (Exoskeleton); or every one of it that is not standing called back at its share of
# its whole Life (a brood's fallen too); or, when all stand, hurried on to act at once.
func _call(actor: Entity, battle: Battle, made: Outcome) -> void:
	var kit: Summon = actor.summon_kit()
	if actor.gift().exoskeleton and kit != null and actor.character != null:
		var whole: int = roundi(float(actor.vitals().life) * kit.share_for(actor.character))
		made.changes.append(StateChange.shell(actor, maxi(roundi(float(whole) * call_share), 1)))
		return
	var creatures: Array[Entity] = battle.servants_of(actor)
	var fallen: bool = false
	for creature: Entity in creatures:
		if not creature.alive():
			fallen = true
			made.changes.append(StateChange.call_back(actor, creature,
					maxi(roundi(float(creature.vitals().life) * call_share), 1)))
	if fallen:
		return
	for creature: Entity in creatures:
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

# A share of the blow for the enemies standing beside the one it landed on, and its stacks laid
# there too when it says so.
func _splash(actor: Entity, one: Entity, battle: Battle, made: Outcome, strong: float) -> void:
	var share: float = splash
	if share <= 0.0 and actor.gift().splits and target == Target.FOE \
			and form_of(actor) == Form.STRIKE:
		share = SPLIT_SHARE
	if share <= 0.0:
		return
	var none: Array[ElementDose] = []
	for other: Entity in battle.formation.beside(one):
		if other.alive() and actor.hostile(other):
			made.strike(damage_on(actor, other, share * strong))
			if splash_lays:
				_lay(actor, other, made, _laid_on(actor, other, 1, none, battle))
	pass

# The attribute driving a blow or a mend, as the words after "plus": "half Intellect".
func _driver_text() -> String:
	var named: String = tr(Attributes.NAMES[attribute])
	var shares: Dictionary[float, String] = {0.25: tr("a quarter of {attribute}"),
			0.5: tr("half {attribute}"), 1.0: tr("{attribute}"),
			1.5: tr("half again {attribute}"), 2.0: tr("twice {attribute}")}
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

# Whether one unit may be aimed at by this: a living enemy for a harm (one wearing what this
# hunts, carrying what it asks, under the share of Life it asks), a living friend for help, a
# fallen ally of the user's for one that raises.
func _suits(actor: Entity, one: Entity) -> bool:
	if one == null:
		return false
	if raises > 0.0:
		return not one.alive() and one.down and one.character != null \
				and not actor.hostile(one) and one != actor
	if not one.alive():
		return false
	match target:
		Target.FOE, Target.FOES:
			return actor.hostile(one) and _hunted(actor, one) and not one.spurns(actor) \
					and (carries == null or one.stack(carries.key) > 0) \
					and (under_share <= 0.0
							or float(one.life) < float(one.vitals().life) * under_share) \
					and (not averts or Ability.first_declared(one) != null)
		Target.SELF:
			return one == actor
	return not actor.hostile(one) and _helps(actor, one)

# Whether an enemy wears what this hunts: for a Condition that stands on one bearer for each layer,
# the one the user laid.
func _hunted(actor: Entity, one: Entity) -> bool:
	if hunts == null:
		return true
	if not one.wears(hunts):
		return false
	return not hunts.unique or hunts.laid_by(one) == actor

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
		return mark.stacked()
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

# Where a single-target harm of the actor's goes astray: onto the unit standing beside the actor
# on its own side, when the actor is misdirected or its target's glamour stands; null when it
# goes where it was aimed, or nobody stands beside the actor.
func _astray(actor: Entity, order: Order, battle: Battle) -> Entity:
	if target != Target.FOE or order.target == null:
		return null
	if not actor.misdirected() and not order.target.glamour_ready():
		return null
	for one: Entity in battle.formation.beside(actor):
		if one.alive() and not one.hostile(actor):
			return one
	return null

# Who sent an Action astray: whoever misdirected its user, or the target whose glamour turned it.
func _misdirector(actor: Entity, order: Order) -> Entity:
	var layer: Entity = actor.misdirector()
	return layer if layer != null else order.target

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
			keys.clear()
			keys.append(one.last_stacked())
		for key: StringName in keys:
			var lifted: int = one.stacks[key] if gathers >= EVERY \
					else mini(gathers, one.stacks[key])
			made.doses.append(ElementChange.of(one, key, -lifted, tr("blown away")))
			taken[key] = taken.get(key, 0) + lifted
	for key: StringName in taken:
		found.append(ElementDose.of(Element.of(key), taken[key]))
	return found

# Every dose this lays on one target: a stack more of every element it already carries for one
# that swells them, or else its own doses (once for every strike of a flurry); the extra ones
# (stacks gathered off the actor's side, the default empowered form's affinity); and its echo of
# whichever element was laid last this round; and, for a Strike, what the user's rules have their
# Strikes lay.
func _laid_on(actor: Entity, one: Entity, count: int, extra: Array[ElementDose],
		battle: Battle) -> Array[ElementDose]:
	var found: Array[ElementDose] = []
	if swells > 0 and not one.stacks.is_empty():
		for key: StringName in one.stacks:
			found.append(ElementDose.of(Element.of(key), swells))
	else:
		for dose: ElementDose in doses:
			found.append(ElementDose.of(dose.element, dose.stacks * count) if count > 1 else dose)
	found.append_array(extra)
	if form == Form.STRIKE:
		found.append_array(actor.strike_doses())
	if actor.gift().maelstrom:
		found.clear()
		for key: StringName in one.stacks:
			found.append(ElementDose.of(Element.of(key), 1))
	if actor.gift().mutable:
		found = Ability.chosen_affinities(actor, one, found)
	if echoes > 0 and not battle.runner.last_laid.is_empty():
		found.append(ElementDose.of(Element.of(battle.runner.last_laid), echoes))
	return found

# Puts this action's Conditions on a unit, as laid by someone: those meant for whoever it lands on,
# or, asked for the user's, those meant for its user. A Condition that stands on one bearer per
# layer comes off whoever the user had laid it on before.
func _grant(layer: Entity, one: Entity, made: Outcome, own: bool) -> void:
	for dose: ConditionDose in grants:
		if dose.condition == null or dose.to_actor != own:
			continue
		if dose.condition.unique:
			var before: Entity = layer.marked_with(dose.condition)
			if before != null and before != one:
				made.effects.append(ConditionChange.off(before, dose.condition))
		made.effects.append(dose.change_on(one, layer))
	pass

# Lands this action on someone other than whoever it was aimed at, at a share of its strength,
# as a harm whatever side they stand on: the blow, as one nothing answers, and every stack and
# Condition it lays — laid by whoever turned it (a mirror's bearer, a misdirector), so whatever
# that bursts is theirs. Being led astray spends what led it.
func _turn_on(actor: Entity, onto: Entity, layer: Entity, share: float, battle: Battle,
		made: Outcome) -> void:
	if harm > 0:
		var blow: Hit = damage_on(actor, onto, share)
		blow.reflex = true
		blow.remarks.append(tr("turned back") if onto == actor else tr("led astray"))
		made.strike(blow)
	var none: Array[ElementDose] = []
	var laying: Array[ElementDose] = _laid_on(actor, onto, 1, none, battle)
	if not laying.is_empty():
		ElementBrew.of(onto, onto.stacks, laying, layer, attribute).record(made)
	_grant(layer, onto, made, false)
	if onto == actor:
		return
	if actor.misdirected():
		made.effects.append(ConditionChange.off(actor, actor.misdirection()))
	else:
		made.changes.append(StateChange.spend_glamour(made.order.target))
	pass

# Spends, lays and bursts elements on one enemy: the stacks spent come off first, then every dose
# lands and every burst it sets off is written down (ElementBrew), and then whatever this bursts
# outright.
func _lay(actor: Entity, one: Entity, made: Outcome, laying: Array[ElementDose]) -> void:
	var standing: Dictionary[StringName, int] = one.stacks
	if spends != null or spends_all:
		standing = one.stacks.duplicate()
		for key: StringName in one.stacks:
			if (spends_all or key == spends.key) and not one.stack_fixed(key, actor):
				made.doses.append(ElementChange.of(one, key, -one.stacks[key], tr("spent")))
				standing.erase(key)
	if not laying.is_empty():
		var laid: ElementBrew = ElementBrew.of(one, standing, laying, actor, attribute)
		laid.record(made)
		standing = laid.after(standing)
	if detonates > 0 or bursts_element != null:
		var brew: ElementBrew = ElementBrew.bursting_on(one, standing,
				_detonated(standing), actor, attribute, _scaling(actor))
		brew.extra_levels = burst_levels
		brew.record(made)
	pass

# The elements of a target this bursts outright, as it stands by then: the one it names, every one
# it carries, in order, or the one it carries most of (the first of them, when several tie).
func _detonated(standing: Dictionary[StringName, int]) -> Array[StringName]:
	var keys: Array[StringName] = []
	if bursts_element != null:
		keys.append(bursts_element.key)
		return keys
	keys.assign(standing.keys())
	if detonates >= EVERY or keys.size() <= 1:
		return keys
	var most: StringName = keys[0]
	for key: StringName in keys:
		if standing[key] > standing[most]:
			most = key
	keys.clear()
	keys.append(most)
	return keys

# Takes every stack one enemy carries and lays them on another: the other enemy carrying the most
# stacks, the one with the least Life among those that tie.
func _move_stacks(actor: Entity, one: Entity, battle: Battle, made: Outcome) -> void:
	if one.stacks.is_empty():
		return
	var onto: Entity = null
	for other: Entity in battle.units():
		if other == one or not actor.hostile(other):
			continue
		if onto == null or other.stacked() > onto.stacked() \
				or (other.stacked() == onto.stacked() and other.life < onto.life):
			onto = other
	if onto == null:
		return
	var laying: Array[ElementDose] = []
	for key: StringName in one.stacks:
		if one.stack_fixed(key, actor):
			continue
		made.doses.append(ElementChange.of(one, key, -one.stacks[key], tr("taken")))
		laying.append(ElementDose.of(Element.of(key), one.stacks[key]))
	if not laying.is_empty():
		ElementBrew.of(onto, onto.stacks, laying, actor, attribute).record(made)
	pass

# Lays a copy of every stack one enemy carries on every other enemy, and, when it says so, a copy
# of every harmful Condition it wears, at its level.
func _copy_stacks(actor: Entity, one: Entity, battle: Battle, made: Outcome) -> void:
	var laying: Array[ElementDose] = []
	for key: StringName in one.stacks:
		laying.append(ElementDose.of(Element.of(key), one.stacks[key]))
	for other: Entity in battle.units():
		if other == one or not actor.hostile(other):
			continue
		if not laying.is_empty():
			ElementBrew.of(other, other.stacks, laying, actor, attribute).record(made)
		if copies_harms:
			for worn: Condition in one.worn():
				if worn.bane and Element.is_harm(worn):
					made.effects.append(ConditionChange.at_level(other, worn,
							maxi(one.level_of(worn), 1)).by(actor))
	pass

# Draws every stack every ally carries onto the user, whose bursts then land on the enemies,
# split evenly among them (Corwynt): each burst's harm on every enemy, its boon on the user; and
# lays this Action's own doses on every enemy.
func _draw_harms(actor: Entity, battle: Battle, made: Outcome) -> void:
	var laying: Array[ElementDose] = []
	var taken: Dictionary[StringName, int] = {}
	for one: Entity in battle.units():
		if one == actor or actor.hostile(one):
			continue
		for key: StringName in one.stacks:
			made.doses.append(ElementChange.of(one, key, -one.stacks[key], tr("drawn away")))
			taken[key] = taken.get(key, 0) + one.stacks[key]
	for key: StringName in taken:
		laying.append(ElementDose.of(Element.of(key), taken[key]))
	if laying.is_empty():
		return
	var brew: ElementBrew = ElementBrew.of(actor, actor.stacks, laying, actor, attribute)
	brew.redirect_to = battle.side(Entity.Team.FOE if actor.team == Entity.Team.ALLY
			else Entity.Team.ALLY)
	brew.record(made)
	for foe: Entity in brew.redirect_to:
		if not doses.is_empty():
			ElementBrew.of(foe, foe.stacks, doses, actor, attribute).record(made)
	pass

# Takes boons a target wears onto the user: so many of them, at their levels.
func _steal(actor: Entity, one: Entity, made: Outcome) -> void:
	var taken: int = 0
	for worn: Condition in one.worn():
		if worn.bane or taken >= steals_boons:
			continue
		made.effects.append(ConditionChange.off(one, worn))
		made.effects.append(ConditionChange.at_level(actor, worn,
				maxi(one.level_of(worn), 1)).by(actor) if worn.levelled()
				else ConditionChange.upon(actor, worn).by(actor))
		taken += 1
	pass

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
		var last: StringName = one.last_stacked()
		taken = mini(purge, one.stacks[last])
		made.doses.append(ElementChange.of(one, last, -taken, tr("cleansed")))
	return taken

# Whether a blow of the actor's goes past a target's barriers for an Action of its they struck
# out or halved this round (Shatter Guard).
func _shattered(actor: Entity, mark: Entity) -> bool:
	return actor.gift().shatter_guard and mark.averted_by == actor and actor.battle != null \
			and mark.counter(&"averted_round") == actor.battle.cycle.round_number \
			and form_of(actor) == Form.STRIKE

# The poise the actor's Strikes wear outright for what they carry: Sunder's, and Feral's while
# shifted.
func _strike_wear(actor: Entity) -> int:
	if form_of(actor) != Form.STRIKE:
		return 0
	return actor.gift().strike_wear + (actor.gift().feral_wear if actor.shifted else 0)

# A unit's first standing intent that is not already struck out; null with none.
static func first_declared(unit: Entity) -> Intent:
	for aim: Intent in unit.declared:
		if aim.standing() and not aim.struck_out():
			return aim
	return null

# Strikes out or halves an enemy's declared Action (Avert), and what the actor's Traits add to it:
# the Power it would have cost taken and given to the actor (Forfeit), a Power less on its next
# turn (Deny), its stacks laid on its own user when it is struck out (Recant), and poise worn
# from its user (Verdict).
func _avert(actor: Entity, aim: Intent, made: Outcome) -> void:
	if aim == null:
		return
	var owner: Entity = aim.actor
	var gift: Passive = actor.gift()
	made.changes.append(StateChange.avert(actor, owner, aim, avert_share,
			Ability.VERDICT_WEAR if gift.verdict else 0))
	if gift.deny:
		made.effects.append(ConditionChange.at_level(owner, Element.of(&"earth").condition,
				1).by(actor))
	if gift.forfeit:
		var lost: int = aim.action.price(owner)
		if lost > 0:
			made.flows.append(PoolChange.drain(owner, Vitals.Pool.POWER, lost, tr("Forfeit")))
			made.flows.append(PoolChange.restore(actor, Vitals.Pool.POWER, lost, tr("Forfeit")))
	if gift.recant and avert_share <= 0.0 and aim.outcome != null:
		var laying: Array[ElementDose] = []
		for dose: ElementChange in aim.outcome.doses:
			if dose.amount > 0 and dose.unit != owner:
				laying.append(ElementDose.of(Element.of(dose.key), dose.amount))
		if not laying.is_empty():
			ElementBrew.of(owner, owner.stacks, laying, actor, attribute).record(made)
	pass

# Draws every stack every other enemy carries onto one, bursting whatever reaches four (Gather).
func _draw_foes(actor: Entity, one: Entity, battle: Battle, made: Outcome) -> void:
	var taken: Dictionary[StringName, int] = {}
	for other: Entity in battle.units():
		if other == one or not actor.hostile(other):
			continue
		for key: StringName in other.stacks:
			if other.stack_fixed(key, actor):
				continue
			made.doses.append(ElementChange.of(other, key, -other.stacks[key], tr("drawn away")))
			taken[key] = taken.get(key, 0) + other.stacks[key]
	var laying: Array[ElementDose] = []
	for key: StringName in taken:
		laying.append(ElementDose.of(Element.of(key), taken[key]))
	if not laying.is_empty():
		ElementBrew.of(one, one.stacks, laying, actor, attribute).record(made)
	pass

# The doses an actor who chooses their affinities lays on a target (Mutable): every dose of one
# of their affinities becomes whichever of the two serves best there — one the target is weak
# to, else one that would burst, else the one it was.
static func chosen_affinities(actor: Entity, one: Entity,
		laying: Array[ElementDose]) -> Array[ElementDose]:
	var kinds: Array[StringName] = actor.affinities()
	var found: Array[ElementDose] = []
	for dose: ElementDose in laying:
		if dose.element == null or not kinds.has(dose.element.key):
			found.append(dose)
			continue
		var best: StringName = dose.element.key
		for key: StringName in kinds:
			if one.weak_to(key) and not one.weak_to(best):
				best = key
			elif one.weak_to(key) == one.weak_to(best) \
					and one.stack(key) + dose.stacks > Element.STACK_CAP \
					and one.stack(best) + dose.stacks <= Element.STACK_CAP:
				best = key
		found.append(ElementDose.of(Element.of(best), dose.stacks))
	return found

