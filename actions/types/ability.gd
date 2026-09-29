class_name Ability
extends Action

# The one authored kind of deed: every Action, Spell and Defiance in the game is one of these,
# told apart by its data. It may strike (damage driven by an attribute), mend a pool, lay stacks
# of an element, put on a Condition, and gate those secondary effects behind a Test or a Contest
# (GAME.md, Skills). A Defiance is held on its bearer's turn and enacted against an enemy's move
# (GAME.md, Defiances): its `answer` says what it does to that move besides its own effect.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Check { NONE, TEST, CONTEST }
enum Answer { STRIKE, CANCEL, INTERCEPT }

const DEFIED_PATH: String = "res://characters/conditions/defied.tres"
const INTERCEPTING_PATH: String = "res://characters/conditions/intercepting.tres"

# -------------------------------------------------------------------------------------------------

@export var basic: bool = false
@export var harm: int = 0
@export var might: float = 1.0
@export var crit: float = 0.05

# -------------------------------------------------------------------------------------------------

@export var element: Element = null
@export var stacks: int = 0
@export var mend: int = 0
@export var restores: Vitals.Pool = Vitals.Pool.LIFE
@export var condition: Condition = null
@export var cleanse: bool = false

# -------------------------------------------------------------------------------------------------

@export var check: Check = Check.NONE
@export var skill: Skills.Kind = Skills.Kind.FEROCITY
@export var resist: Skills.Kind = Skills.Kind.REFLEX
@export var answer: Answer = Answer.STRIKE
@export var personal: bool = false
@export var against_spells: bool = false

# -------------------------------------------------------------------------------------------------

static var _marks: Dictionary[String, Condition] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The Condition a Defiance leaves to say what it did to the move it answered, loaded on first
# use: preloading one here would close a load cycle through Rule and Battle.
static func mark_of(path: String) -> Condition:
	if not _marks.has(path):
		_marks[path] = load(path) as Condition
	return _marks[path]

# The blow this would land on one target: the base harm and the driving attribute, what the
# actor's rules add, Bolt on the target and Poison on the actor, and how frail the target is.
func damage_on(actor: Entity, mark: Entity, share: float = 1.0) -> Hit:
	var sum: float = float(harm) + float(actor.score(attribute)) * might \
			+ float(actor.bonus(self, mark)) + float(mark.stack(&"bolt")) \
			- float(actor.stack(&"poison"))
	var remarks: PackedStringArray = []
	if mark.stack(&"bolt") > 0:
		remarks.append(Element.named(&"bolt"))
	if actor.stack(&"poison") > 0:
		remarks.append(Element.named(&"poison"))
	if mark.frailty() != 1.0:
		remarks.append(tr("Fractured") if mark.frailty() > 1.0 else tr("Warded"))
	var amount: int = roundi(maxf(sum, 0.0) * actor.damage_scale(self) * mark.frailty() * share)
	var made: Hit = Hit.upon(mark, actor, amount, attribute)
	made.deed = self
	made.remarks = remarks
	made.chance = clampf(crit + actor.keenness(), 0.0, 1.0)
	return made

# How much a mend restores: its base and the driving attribute, and what the actor's rules add to
# healing; a mend of Energy or another pool with no scaling reads as its base alone.
func mend_on(actor: Entity) -> int:
	var sum: int = mend + roundi(float(actor.score(attribute)) * might)
	if restores == Vitals.Pool.LIFE:
		sum += actor.mending()
	return maxi(sum, 0)

# The odds this Defiance's answer lands against one mover: certain without a check, otherwise
# the check it makes, as the preview would print it.
func answer_odds(reactor: Entity, mover: Entity) -> float:
	if check == Check.NONE or answer == Answer.STRIKE:
		return 1.0
	return _gate(reactor, mover).chance()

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

# How much harm this threatens, for the AI to weigh.
func power() -> int:
	return harm

# What this does, in plain words for its card, read off its data the way KITS.md writes it: its
# blow or its mend with the attribute driving it, what it cleanses, the stacks and the Condition
# it lays (behind its check when it has one), and for a Defiance what it does to the move it is
# held for. Elements, Conditions and pools go by the names the glossary explains.
func summary() -> String:
	var parts: PackedStringArray = []
	var driven: String = _driven_text()
	if harm > 0:
		parts.append(tr("%d%s damage") % [harm, driven])
	if mend > 0:
		parts.append(tr("restores %d%s %s") % [mend, driven, Vitals.POOLS[restores]])
	if cleanse:
		parts.append(tr("ends every harmful element and Condition"))
	var laid: PackedStringArray = []
	if element != null and stacks > 0:
		laid.append("%d %s" % [stacks, element.display_name])
	if condition != null:
		laid.append(condition.display_name)
	if not laid.is_empty():
		var rider: String = tr(" and ").join(laid)
		if kind != Kind.DEFIANCE or answer == Answer.STRIKE:
			rider += _check_text()
		parts.append(rider)
	var text: String = "; ".join(parts)
	if kind == Kind.DEFIANCE:
		return tr("Held against %s. %s%s.") % [_answered_text(), _answer_text(),
				": " + text if not text.is_empty() else ""]
	return text.left(1).to_upper() + text.substr(1) + "." if not text.is_empty() else blurb

# Every order this could be given: a Defiance is held, with no aim yet, one at a time and at any
# point of its holder's turn; anything else by what it aims at.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	if kind == Kind.DEFIANCE:
		if actor.held == null:
			found.append(Order.hold(actor, self))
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

# What the order does: every blow, mend, stack and Condition on everyone it lands on, the
# secondary effects behind a check when there is one; or, held, the Defiance readied. A Defiance
# may do nothing of its own, since what it does to the move it answers is added by respond().
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	if order.readying:
		if kind != Kind.DEFIANCE or actor.held != null:
			return Outcome.refused(order)
		var held: Outcome = Outcome.granted(order, 0)
		held.holds = self
		return held
	var landed: Array[Entity] = struck(order, battle)
	if landed.is_empty():
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var gated: bool = check != Check.NONE and (kind != Kind.DEFIANCE or answer == Answer.STRIKE)
	for one: Entity in landed:
		if harm > 0 and actor.hostile(one):
			made.blows.append(damage_on(actor, one))
		if mend > 0 and not actor.hostile(one):
			made.flows.append(PoolChange.restore(one, restores, mend_on(actor)))
		if cleanse and not actor.hostile(one):
			_cleanse(one, made)
		var extra: Outcome = _secondary(actor, one, battle)
		if extra.barren():
			continue
		elif gated and actor.hostile(one):
			var gate: CheckGate = _gate(actor, one)
			gate.then = extra
			made.gates.append(gate)
		else:
			_merge(made, extra)
	if made.barren() and kind != Kind.DEFIANCE:
		return Outcome.refused(order)
	return made

# Whether this, held, may answer a pending move: an enemy's move that is not itself a Defiance;
# only a Spell when it answers spells, only a move that lands on its holder when it is personal,
# and, to take a blow in an ally's place, a blow aimed at an ally.
func answers(reactor: Entity, pending: Outcome, _battle: Battle) -> bool:
	if kind != Kind.DEFIANCE or reactor.held != self or not affordable(reactor):
		return false
	elif pending == null or pending.order == null or pending.order.actor == null:
		return false
	var mover: Order = pending.order
	if mover.readying or mover.action.kind == Kind.DEFIANCE or not reactor.hostile(mover.actor):
		return false
	elif against_spells and mover.action.kind != Kind.SPELL:
		return false
	elif personal and not _lands_on(reactor, pending):
		return false
	return answer != Answer.INTERCEPT or _shielded(reactor, pending) != null

# The Defiance enacted against a pending move: its own effect, aimed at the mover, the ally the
# move is aimed at, or itself; and what it does to the move, behind its check when it has one.
func respond(reactor: Entity, pending: Outcome, battle: Battle) -> Outcome:
	var mover: Entity = pending.order.actor
	var aim: Entity = reactor
	match target:
		Target.FOE:
			aim = mover
		Target.ALLY:
			var ward: Entity = pending.order.target
			aim = ward if ward != null and not reactor.hostile(ward) else reactor
	var order: Order = Order.everyone(reactor, self) if sweeping() \
			else Order.on(reactor, self, aim)
	var made: Outcome = outcome(order, battle)
	if not made.valid or made.entangled or answer == Answer.STRIKE:
		return made
	var bent: Outcome = Outcome.natural()
	if answer == Answer.CANCEL:
		bent.effects.append(ConditionChange.upon(mover, Ability.mark_of(DEFIED_PATH)))
	else:
		bent.effects.append(ConditionChange.upon(reactor, Ability.mark_of(INTERCEPTING_PATH)))
	if check == Check.NONE:
		_merge(made, bent)
		return made
	var gate: CheckGate = _gate(reactor, mover)
	gate.then = bent
	made.gates.append(gate)
	return made

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The attribute driving a blow or a mend, as the words added to its base: "+ half Intellect".
func _driven_text() -> String:
	if might <= 0.0:
		return ""
	var named: String = Attributes.NAMES[attribute]
	var shares: Dictionary[float, String] = {0.25: tr("a quarter of "), 0.5: tr("half "), 1.0: "",
			2.0: tr("twice ")}
	for share: float in shares:
		if absf(might - share) < 0.01:
			return " + %s%s" % [shares[share], named]
	return " + %s × %s" % [str(snappedf(might, 0.01)), named]

# The check a secondary effect rides on, as the words after it.
func _check_text() -> String:
	match check:
		Check.TEST:
			return tr(", unless the target passes a %s Test") % Skills.NAMES[resist]
		Check.CONTEST:
			return tr(", if your %s beats their %s") % [Skills.NAMES[skill], Skills.NAMES[resist]]
	return ""

# What a Defiance does to the move it is held for.
func _answer_text() -> String:
	match answer:
		Answer.CANCEL:
			return tr("Cancels the move") + _check_text()
		Answer.INTERCEPT:
			return tr("Takes the blow in the ally's place") + _check_text()
	return tr("Strikes first")

# Which moves a Defiance answers.
func _answered_text() -> String:
	var answers_to: String = tr("an enemy's Spell") if against_spells else tr("an enemy's move")
	return answers_to + (tr(" aimed at you") if personal else "")

# Whether one unit may be aimed at by this: a living enemy for a strike, a living friend for help.
func _suits(actor: Entity, one: Entity) -> bool:
	if one == null or not one.alive():
		return false
	match target:
		Target.FOE, Target.FOES:
			return actor.hostile(one)
		Target.SELF:
			return one == actor
	return not actor.hostile(one)

# The effects that ride on a hit and may be resisted: the element's stacks, as the reaction
# table brews them against what the unit already carries, and the Condition.
func _secondary(actor: Entity, one: Entity, battle: Battle) -> Outcome:
	var extra: Outcome = Outcome.natural()
	if element != null and stacks > 0:
		var amount: int = stacks + actor.potency()
		if one.resists(element.key):
			amount = floori(float(amount) / 2.0)
		if amount > 0:
			var brewed: ElementBrew = battle.reactions.brew(one.stacks, element.key, amount)
			var note: String = ", ".join(brewed.notes)
			for key: StringName in brewed.changes:
				extra.doses.append(ElementChange.of(one, key, brewed.changes[key], actor, note))
			if brewed.burst > 0:
				var burst: Hit = Hit.upon(one, actor, roundi(float(brewed.burst)
						* one.frailty()), attribute)
				burst.reflex = true
				burst.remarks.append(note)
				extra.blows.append(burst)
	if condition != null:
		extra.effects.append(ConditionChange.upon(one, condition))
	return extra

# The check a target makes against this: a Test against ten and the actor's driving attribute,
# or a Contest of the actor's skill against the target's.
func _gate(actor: Entity, one: Entity) -> CheckGate:
	if check == Check.CONTEST:
		var pair: Array[SkillCheck] = [SkillCheck.contest(actor, skill, one, resist)]
		return CheckGate.winning(pair)
	return CheckGate.unless(SkillCheck.test(one, resist,
			SkillCheck.difficulty_of(actor, attribute)))

# Takes every harmful element and Condition off a friend.
func _cleanse(one: Entity, made: Outcome) -> void:
	for key: StringName in one.stacks:
		var carried: Element = Element.of(key)
		if carried != null and carried.bane:
			made.doses.append(ElementChange.of(one, key, -one.stacks[key], null, "cleansed"))
	for worn: Condition in one.worn():
		if worn.bane:
			made.effects.append(ConditionChange.off(one, worn))
	pass

# Whether a pending move lands on one unit: aimed at it, or sweeping over its whole side.
func _lands_on(unit: Entity, pending: Outcome) -> bool:
	var mover: Order = pending.order
	if mover.target == unit:
		return true
	return mover.target == null and mover.action.sweeping() and mover.action.hostile() \
			and mover.actor.hostile(unit)

# Folds one outcome's records into another's.
func _merge(into: Outcome, extra: Outcome) -> void:
	into.blows.append_array(extra.blows)
	into.flows.append_array(extra.flows)
	into.doses.append_array(extra.doses)
	into.effects.append_array(extra.effects)
	into.gates.append_array(extra.gates)
	pass

# The ally a pending blow is aimed at, whom intercepting would shield, or null when it is aimed
# at no single ally but the reactor.
func _shielded(reactor: Entity, pending: Outcome) -> Entity:
	var aim: Entity = pending.order.target
	if aim == null or aim == reactor or reactor.hostile(aim) or not pending.order.action.hostile():
		return null
	return aim
