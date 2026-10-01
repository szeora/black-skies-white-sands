extends Node

# The rules under every fight: the sheets and Guard, the element engine (stacks capped at three,
# the burst on a fourth with its triangular blow and its Condition at a level, the left-to-right
# order, chains, resistances, spending and cleansing, Light's healing burst), what every burst
# Condition does at its level and how it wears off, the older Conditions, and every outcome
# staying a prediction until the runner applies it.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const STUNNED: Condition = preload("res://characters/conditions/stunned.tres")
const DREAD: Condition = preload("res://characters/conditions/dread.tres")
const FRACTURE: Condition = preload("res://characters/conditions/fracture.tres")
const CONFLUENCE: Condition = preload("res://characters/conditions/confluence.tres")
const BLAZE: Condition = preload("res://characters/conditions/blaze.tres")
const ETHER: Condition = preload("res://characters/conditions/ether.tres")
const SPARK: Condition = preload("res://characters/conditions/spark.tres")
const MIASMA: Condition = preload("res://characters/conditions/miasma.tres")
const VAMPIRISM: Condition = preload("res://characters/conditions/vampirism.tres")
const NIGHT: Condition = preload("res://characters/conditions/night.tres")
const DAWN: Condition = preload("res://characters/conditions/dawn.tres")
const DRAWN: Condition = preload("res://characters/conditions/drawn.tres")
const QUARRY: Condition = preload("res://characters/conditions/quarry.tres")
const MOMENTUM: Condition = preload("res://characters/conditions/momentum.tres")
const MIRRORED: Condition = preload("res://characters/conditions/mirrored.tres")
const STANZA: Condition = preload("res://characters/conditions/stanza.tres")
const BURDENED: Condition = preload("res://characters/conditions/burdened.tres")
const INSPIRED: Condition = preload("res://characters/conditions/inspired.tres")
const ENTANGLEMENT: Condition = preload("res://characters/conditions/entanglement.tres")
const SPENDER: Ability = preload("res://actions/library/stand_ins/rogue_2.tres")

var _fails: int = 0
var _battle: Battle = null

# Stages a standalone battle, holds its turns still, and runs every rules check.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(_battle)
	await _frames(2)
	_battle.set_process(false)
	_battle.cycle.rush()
	_check_sheets()
	_check_guard()
	_check_stacks()
	_check_bursts()
	_check_chains()
	_check_friendly_burst()
	_check_spend_and_cleanse()
	_check_levels()
	_check_conditions()
	_check_pure()
	_check_aeron()
	_check_elinor()
	_check_gwendolyn()
	_check_idris()
	print("RULES done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That the standalone party derives by GAME.md's formulas and turns come in Dexterity order.
func _check_sheets() -> void:
	var aeron: Entity = _find(&"aeron")
	var whole: Vitals = aeron.vitals()
	_expect(aeron.character.attributes().line() == "STR 6  DEX 3  INT 2  PSY 1",
			"Aeron the Human Warrior Knight: %s" % aeron.character.attributes().line())
	_expect(whole.life == 36 and whole.power == 5 and whole.essence == 4 and whole.guard == 3,
			"Life 20 + (10 + Str) x level, Power and Essence 4 + half Intellect and Psyche, "
			+ "Guard Dex x level: %d %d %d %d" % [whole.life, whole.power, whole.essence,
			whole.guard])
	var order: Array[Entity] = TurnCycle.ordered(_battle.units())
	var names: PackedStringArray = []
	for one: Entity in order:
		names.append(one.title())
	_expect(order[0].title() == "Elinor" and order.back().title() == "Wanderer",
			"initiative by Dexterity: %s" % ", ".join(names))
	pass

# That Guard takes its share off every blow, and the levels of Ether raise it only as far as its
# cap.
func _check_guard() -> void:
	var aeron: Entity = _find(&"aeron")
	_expect(aeron.guard() == 3 and aeron.guarded(100.0) == 97, "Guard 3%% leaves 97 of 100: %d"
			% aeron.guarded(100.0))
	aeron.adorn(ETHER, 0, 20)
	_expect(aeron.guard() == Entity.GUARD_MOST and aeron.guarded(100.0) == 40,
			"Ether at 20 would add 100%%, but Guard stops at %d%%: %d" % [Entity.GUARD_MOST,
			aeron.guarded(100.0)])
	aeron.lift(ETHER)
	pass

# That stacks sit in the order they were first laid, never more than three of one element, and
# an element a Nightmare resists lays half.
func _check_stacks() -> void:
	var aeron: Entity = _find(&"aeron")
	var wraith: Entity = _foe("Wraith")
	var husk: Entity = _foe("Husk")
	_lay(aeron, wraith, [&"fire", 2])
	_lay(aeron, wraith, [&"bolt", 1])
	_lay(aeron, wraith, [&"fire", 1])
	_expect(wraith.stacks.keys() == [&"fire", &"bolt"] and wraith.stack(&"fire") == 3,
			"stacks sit in the order first laid, an element's together: %s" % wraith.stacks)
	_lay(aeron, husk, [&"poison", 2])
	_expect(husk.stack(&"poison") == 1, "a resisted element lays half: %d" % husk.stack(&"poison"))
	wraith.stacks.clear()
	husk.stacks.clear()
	pass

# That a fourth stack bursts every stack of the element, those there and those laid: a blow of
# the triangular number of them times the burster's unit, and the Condition at a level of that
# many, on the target or on the burster as the element says.
func _check_bursts() -> void:
	var aeron: Entity = _find(&"aeron")
	var wraith: Entity = _foe("Wraith")
	wraith.stacks[&"fire"] = 3
	var made: Outcome = _lay_outcome(aeron, wraith, [&"fire", 1])
	_expect(made.blows.size() == 1 and made.blows[0].amount == 10
			and made.effects.size() == 1 and made.effects[0].condition == BLAZE
			and made.effects[0].level == 4 and made.effects[0].unit == wraith,
			"a fourth Fire bursts four: 10 damage (4 x 5 / 2, Intellect 2 halved) and Blaze 4 "
			+ "on the Wraith: %s" % "; ".join(made.lines()))
	_battle.runner.push(made)
	_battle.runner.resolve_all()
	_expect(wraith.stack(&"fire") == 0 and wraith.level_of(BLAZE) == 4,
			"the stacks are spent and the Blaze worn at 4")
	wraith.lift(BLAZE)
	wraith.life = wraith.vitals().life
	wraith.stacks[&"fire"] = 3
	var over: Outcome = _lay_outcome(aeron, wraith, [&"fire", 3])
	_expect(over.blows.size() == 1 and over.blows[0].amount == 21
			and over.effects[0].level == 6, "three laid on three burst all six: 21 damage and "
			+ "Blaze 6: %s" % "; ".join(over.lines()))
	wraith.stacks[&"water"] = 3
	var flood: Outcome = _lay_outcome(aeron, wraith, [&"water", 1])
	var confluence: ConditionChange = null
	for one: ConditionChange in flood.effects:
		if one.condition == CONFLUENCE:
			confluence = one
	_expect(confluence != null and confluence.unit == aeron and confluence.level == 4,
			"Water's burst leaves Confluence on the burster, not the target")
	wraith.stacks.clear()
	pass

# That the bursts one Action sets off on one target go in the target's order, left to right, not
# the Action's, each after the first dealing half again the one before.
func _check_chains() -> void:
	var aeron: Entity = _find(&"aeron")
	var wraith: Entity = _foe("Wraith")
	wraith.stacks[&"bolt"] = 3
	wraith.stacks[&"fire"] = 3
	var made: Outcome = _lay_outcome(aeron, wraith, [&"fire", 1, &"bolt", 1])
	var first: String = made.blows[0].remarks[0] if made.blows.size() == 2 else ""
	_expect(made.blows.size() == 2 and first.begins_with("Bolt")
			and made.blows[0].amount == 10 and made.blows[1].amount == 15,
			"Bolt, laid first on the Wraith, bursts first; Fire's chained burst deals half again: "
			+ "%s" % "; ".join(made.lines()))
	wraith.stacks.clear()
	pass

# That Light, laid on an ally, bursts into a mend rather than a blow, and leaves Dawn.
func _check_friendly_burst() -> void:
	var idris: Entity = _find(&"idris")
	var aeron: Entity = _find(&"aeron")
	aeron.wound(30)
	aeron.stacks[&"light"] = 3
	var made: Outcome = _lay_outcome(idris, aeron, [&"light", 1], Action.Target.ALLY)
	var heal: int = 0
	for flow: PoolChange in made.flows:
		heal += flow.amount if flow.unit == aeron else 0
	_expect(made.blows.is_empty() and heal == 30 and made.effects.size() == 1
			and made.effects[0].condition == DAWN and made.effects[0].level == 4,
			"Light bursts into a mend of 30 (Psyche 5 halved, times 10) and Dawn 4: %s"
			% "; ".join(made.lines()))
	aeron.stacks.clear()
	aeron.flow(Vitals.Pool.LIFE, 99)
	pass

# That spending an element's stacks adds half again the damage for each and takes them all, and
# that Gwynt blows the last harmful stack off every ally onto its target while its empowered form
# blows every harmful stack off them.
func _check_spend_and_cleanse() -> void:
	var elinor: Entity = _find(&"elinor")
	var wraith: Entity = _foe("Wraith")
	var spender: Action = SPENDER
	var plain: int = _damage(elinor, spender, wraith)
	wraith.stacks[&"poison"] = 2
	var spent: Outcome = spender.outcome(Order.on(elinor, spender, wraith), _battle)
	var gone: int = 0
	for dose: ElementChange in spent.doses:
		gone += dose.amount if dose.key == &"poison" else 0
	_expect(spent.blows[0].amount == plain * 2 and gone == -2, "spending two Poison doubles the "
			+ "blow, %d to %d, and takes both" % [plain, spent.blows[0].amount])
	wraith.stacks.clear()
	var aeron: Entity = _find(&"aeron")
	var gwynt: Action = _deed(aeron, "Gwynt")
	elinor.stacks[&"fire"] = 2
	elinor.stacks[&"bolt"] = 1
	aeron.stacks[&"poison"] = 1
	aeron.power = 9
	aeron.essence = 9
	_do(aeron, gwynt, wraith)
	_expect(elinor.stacks == {&"fire": 2} and aeron.stacks.is_empty()
			and wraith.stack(&"bolt") == 1 and wraith.stack(&"poison") == 1,
			"Gwynt blows the last harmful stack off every ally onto its target: "
			+ "Elinor %s, the Wraith %s" % [elinor.stacks, wraith.stacks])
	wraith.stacks.clear()
	_find(&"idris").stacks[&"bramble"] = 2
	_do(aeron, gwynt, wraith, true)
	_expect(elinor.stacks.is_empty() and _find(&"idris").stacks.is_empty()
			and wraith.stack(&"fire") == 2 and wraith.stack(&"bramble") == 2,
			"empowered, it blows every harmful stack off them all: the Wraith %s" % wraith.stacks)
	wraith.stacks.clear()
	for worn: Condition in wraith.worn():
		wraith.lift(worn)
	wraith.life = wraith.vitals().life
	_expect(gwynt.orders(aeron, _battle).is_empty() or not gwynt.outcome(Order.on(aeron, gwynt,
			wraith), _battle).valid, "and with no harm on anyone it has nothing to do")
	pass

# That every burst Condition does what its level says and wears off as written: Fracture takes
# Power from the next turn and clears when it ends, Confluence takes Power off the next Action and
# clears once it acts, Blaze burns and loses a level a turn, Spark bites every Action, Miasma
# softens blows, Vampirism heals a share of them, Night saps Essence and Dawn heals.
func _check_levels() -> void:
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	aeron.adorn(FRACTURE, 0, 2)
	_battle.cycle.open_turn(aeron)
	_battle.runner.resolve_all()
	_expect(aeron.power == 3, "Fracture 2 starts the turn two Power short: %d" % aeron.power)
	_battle.cycle.close_turn()
	_expect(not aeron.wears(FRACTURE), "and clears when that turn ends")
	var toriad: Action = _deed(aeron, "Toriad")
	var berlewyg: Action = _deed(aeron, "Berlewyg")
	aeron.adorn(CONFLUENCE, 0, 2)
	_expect(toriad.price(aeron) == 0 and berlewyg.price(aeron) == 1,
			"Confluence 2 takes two Power off the next Action: %d, %d" % [toriad.price(aeron),
			berlewyg.price(aeron)])
	aeron.power = 9
	_battle.runner.push(toriad.outcome(Order.on(aeron, toriad, husk), _battle))
	_battle.runner.resolve_all()
	_expect(not aeron.wears(CONFLUENCE), "and clears once he acts")
	husk.life = husk.vitals().life
	husk.stacks.clear()
	husk.adorn(BLAZE, 0, 3)
	var life: int = husk.life
	_open(husk)
	_expect(husk.life == life - 3 and husk.level_of(BLAZE) == 2,
			"Blaze 3 burns 6%% of 48 at the top of the turn, then drops to 2: %d, %d"
			% [life - husk.life, husk.level_of(BLAZE)])
	husk.lift(BLAZE)
	husk.life = husk.vitals().life
	aeron.adorn(SPARK, 0, 2)
	var sparked: Outcome = toriad.outcome(Order.on(aeron, toriad, husk), _battle)
	var bite: int = 0
	for flow: PoolChange in sparked.flows:
		bite += flow.amount if flow.unit == aeron else 0
	_expect(bite == -2, "Spark 2 bites 2 Life whenever he acts: %d" % bite)
	aeron.lift(SPARK)
	var plain: int = _damage(aeron, toriad, husk)
	aeron.adorn(MIASMA, 0, 4)
	var soft: int = _damage(aeron, toriad, husk)
	_expect(soft == roundi(float(plain) * 0.8), "Miasma 4 takes a fifth off his blows: %d to %d"
			% [plain, soft])
	aeron.lift(MIASMA)
	aeron.adorn(VAMPIRISM, 0, 4)
	var drank: Outcome = toriad.outcome(Order.on(aeron, toriad, husk), _battle)
	var healed: int = 0
	for flow: PoolChange in drank.flows:
		healed += flow.amount if flow.unit == aeron else 0
	_expect(healed == maxi(roundi(float(drank.blows[0].amount) * 0.2), 1),
			"Vampirism 4 heals a fifth of what he deals: %d of %d" % [healed,
			drank.blows[0].amount])
	aeron.lift(VAMPIRISM)
	var mage: Entity = _find(&"dreamer")
	mage.adorn(NIGHT, 0, 2)
	var essence: int = mage.essence
	_open(mage)
	_expect(mage.essence == essence - 2, "Night 2 saps two Essence at the top of the turn")
	mage.lift(NIGHT)
	var idris: Entity = _find(&"idris")
	idris.wound(20)
	idris.adorn(DAWN, 0, 2)
	var before: int = idris.life
	_open(idris)
	_expect(idris.life - before == roundi(float(idris.vitals().life) * 0.1),
			"Dawn 2 heals a tenth of Life at the top of the turn: %d" % (idris.life - before))
	idris.lift(DAWN)
	idris.flow(Vitals.Pool.LIFE, 99)
	pass

# That a Condition that costs a turn costs it, and one that ages goes on time.
func _check_conditions() -> void:
	var aeron: Entity = _find(&"aeron")
	aeron.adorn(STUNNED, STUNNED.turns)
	_expect(not _open(aeron), "a Stunned unit loses its turn")
	_expect(_open(aeron), "and acts the one after")
	aeron.adorn(DREAD, DREAD.turns)
	_expect(aeron.score(Attributes.Kind.STRENGTH) == 5, "Dread lowers every attribute by 1")
	_open(aeron)
	_expect(aeron.wears(DREAD), "still there after one turn of two")
	_open(aeron)
	_expect(not aeron.wears(DREAD), "and gone after two")
	pass

# That asking what any deed would do, of any unit at any target, plain or empowered, changes
# nothing.
func _check_pure() -> void:
	var asked: int = 0
	for unit: Entity in _battle.units():
		unit.power = 99
		unit.essence = 99
	var before: String = _snapshot()
	for unit: Entity in _battle.units():
		for deed: Action in unit.deeds():
			for empower: bool in [false, true]:
				for order: Order in deed.orders(unit, _battle, empower):
					order.action.outcome(order, _battle)
					asked += 1
	_expect(_snapshot() == before, "%d outcomes asked for, nothing changed" % asked)
	_expect(asked > 60, "every unit had orders to ask about")
	pass

# -------------------------------------------------------------------------------------------------

# A free Action that lays the given elements, as pairs of key and stacks, on a unit.
func _layer(pairs: Array, aim: Action.Target) -> Ability:
	var made: Ability = Ability.new()
	made.display_name = "Probe"
	made.target = aim
	made.cost = 0
	var doses: Array[ElementDose] = []
	for index: int in range(0, pairs.size(), 2):
		var dose: ElementDose = ElementDose.new()
		dose.element = Element.of(pairs[index] as StringName)
		dose.stacks = int(pairs[index + 1])
		doses.append(dose)
	made.doses = doses
	return made

# What laying the given elements on a unit would do.
func _lay_outcome(actor: Entity, mark: Entity, pairs: Array,
		aim: Action.Target = Action.Target.FOE) -> Outcome:
	var deed: Ability = _layer(pairs, aim)
	return deed.outcome(Order.on(actor, deed, mark), _battle)

# Lays the given elements on a unit, through the runner.
func _lay(actor: Entity, mark: Entity, pairs: Array) -> void:
	_battle.runner.push(_lay_outcome(actor, mark, pairs))
	_battle.runner.resolve_all()
	pass

# The unit with that id on the field.
func _find(id: StringName) -> Entity:
	for unit: Entity in _battle.units():
		if unit.character != null and unit.character.id == id:
			return unit
	return null

# The first foe whose name begins so.
func _foe(called: String) -> Entity:
	for unit: Entity in _battle.side(Entity.Team.FOE):
		if unit.title().begins_with(called):
			return unit
	return null

# That Aeron is the party's shield: Toriad draws the intents of whoever it strikes onto him, for
# as long as that enemy's turn, even if it declares anew; and Berlewyg lands half again harder
# for every intent that names him.
func _check_aeron() -> void:
	var aeron: Entity = _find(&"aeron")
	var elinor: Entity = _find(&"elinor")
	var husk: Entity = _foe("Husk")
	_reset()
	_refill()
	_battle.declare(husk)
	for aim: Intent in husk.declared:
		aim.retarget(elinor, _battle)
	var naming: int = 0
	for aim: Intent in husk.declared:
		naming += 1 if aim.target == elinor else 0
	var berlewyg: Action = _deed(aeron, "Berlewyg")
	var base: int = berlewyg.outcome(Order.everyone(aeron, berlewyg), _battle).blows[0].amount
	husk.power = 0
	_do(aeron, _deed(aeron, "Toriad"), husk)
	var drawn: int = 0
	var told: bool = true
	for aim: Intent in husk.declared:
		drawn += 1 if aim.target == aeron else 0
		told = told and aim.outcome.valid and aim.forecast > 0
	_expect(naming > 0 and drawn == naming and husk.wears(DRAWN) and aeron.named_by() == drawn,
			"Toriad draws the Husk's %d steps off Elinor onto Aeron: %d name him now" % [naming,
			drawn])
	_expect(told and husk.power == 0, "and each still says how hard it will land, worked out on "
			+ "the Power the Husk's turn opens with though it has none left now")
	var named: int = berlewyg.outcome(Order.everyone(aeron, berlewyg), _battle).blows[0].amount
	_expect(absf(float(named) - float(base) * (1.0 + 0.5 * float(drawn))) <= 1.0,
			"Berlewyg lands half again harder for every intent naming him: %d to %d" % [base,
			named])
	_battle.declare(husk)
	var held: bool = true
	for aim: Intent in husk.declared:
		held = held and (aim.target == null or aim.target == aeron or not husk.hostile(aim.target))
	_expect(held and not husk.declared.is_empty(),
			"and a Husk that declares again while drawn still names him")
	_refill()
	var before: int = aeron.level_of(ETHER)
	_do(aeron, _deed(aeron, "Toriad"), husk, true)
	_expect(aeron.level_of(ETHER) == maxi(before, 2), "empowered, Toriad gives him Ether 2")
	_open(husk)
	_expect(not husk.wears(DRAWN), "the draw ends with that enemy's turn")
	_reset()
	pass

# That Elinor hunts one quarry: Arogl marks a Quarry she follows every ally's blow on with a hit
# of her own; Neidio strikes it once for every stack, and nobody else; and Helfa, when it kills,
# frees her next Action this turn and carries the Quarry on to the weakest enemy.
func _check_elinor() -> void:
	var elinor: Entity = _find(&"elinor")
	var aeron: Entity = _find(&"aeron")
	var wraith: Entity = _foe("Wraith")
	_refill()
	_do(elinor, _deed(elinor, "Arogl"), wraith)
	_expect(wraith.level_of(QUARRY) == 2 and QUARRY.laid_by(wraith) == elinor,
			"Arogl marks the Wraith as Elinor's Quarry 2")
	var follows: Array[Hit] = []
	var seen: Callable = func(blow: Hit) -> void:
			if blow.reflex and blow.source == elinor:
				follows.append(blow)
	_battle.runner.struck.connect(seen)
	_do(aeron, aeron.attack(), wraith)
	_expect(follows.size() == 1 and follows[0].target == wraith and follows[0].amount > 0,
			"she follows Aeron's blow on it with a hit of her own: %d" % follows.size())
	follows.clear()
	wraith.life = wraith.vitals().life
	wraith.stacks[&"fire"] = 2
	wraith.stacks[&"poison"] = 1
	var flurried: Action = _deed(elinor, "Neidio")
	var hunted: Array[Order] = flurried.orders(elinor, _battle)
	_expect(hunted.size() == 1 and hunted[0].target == wraith,
			"Neidio can be aimed at her Quarry and at nobody else")
	var flurry: Outcome = flurried.outcome(Order.on(elinor, flurried, wraith), _battle)
	wraith.stacks.clear()
	var single: Outcome = flurried.outcome(Order.on(elinor, flurried, wraith), _battle)
	_expect(flurry.blows.size() == 3 and single.blows.size() == 1,
			"it strikes once for every stack the Quarry carries, 3 for three, and once for none")
	wraith.stacks[&"fire"] = 2
	_do(elinor, flurried, wraith, true)
	_expect(wraith.stack(&"blood") == 2 and follows.size() == 2,
			"empowered, every strike lays a Blood, and she follows each with a hit of her own: "
			+ "%d Blood, %d hits" % [wraith.stack(&"blood"), follows.size()])
	_battle.runner.struck.disconnect(seen)
	_reset()
	_refill()
	var husks: Array[Entity] = []
	for one: Entity in _battle.side(Entity.Team.FOE):
		if one.title().begins_with("Husk"):
			husks.append(one)
	var chase: Action = _deed(elinor, "Helfa")
	var whole: int = chase.outcome(Order.on(elinor, chase, husks[0]), _battle).blows[0].amount
	husks[0].life = floori(float(husks[0].vitals().life) * 0.5) - 1
	var strong: Array[Order] = chase.orders(elinor, _battle, true).filter(func(one: Order) -> bool:
			return one.target == husks[0])
	var culled: int = strong[0].action.outcome(strong[0], _battle).blows[0].amount
	_expect(absi(culled - whole * 2) <= 1, "empowered, Helfa deals double under half Life: "
			+ "%d to %d" % [whole, culled])
	husks[0].life = 1
	husks[0].adorn(QUARRY, 0, 3)
	husks[0].notes[QUARRY.layer_note()] = elinor
	husks[1].life = 5
	_do(elinor, chase, husks[0])
	_expect(not husks[0].alive() and elinor.level_of(MOMENTUM) == 3
			and _deed(elinor, "Neidio").price(elinor) == 0 and chase.price(elinor) == 0,
			"Helfa puts the Husk down and Elinor's next Action costs nothing")
	_expect(husks[1].level_of(QUARRY) == 3 and QUARRY.laid_by(husks[1]) == elinor,
			"and the Quarry leaps to the enemy with the least Life, still hers")
	elinor.wear_down()
	_expect(not elinor.wears(MOMENTUM), "unused, that ends with her turn")
	_reset()
	pass

# That Gwendolyn is the mirror: Llewyrch lays whichever element was laid last this turn;
# Cysgodion repeats the last Action an ally took this round, as her own; and Drych turns
# an enemy's Action aimed at her side back on it at half strength until her next turn.
func _check_gwendolyn() -> void:
	var gwen: Entity = _battle.formation.line_of(Entity.Team.ALLY)[0]
	gwen.character = Character.template(&"gwendolyn").copied()
	gwen.rebuild()
	var aeron: Entity = _find(&"aeron")
	var elinor: Entity = _find(&"elinor")
	var wraith: Entity = _foe("Wraith")
	var husk: Entity = _standing("Husk")
	_refill()
	var glimmer: Action = _deed(gwen, "Llewyrch")
	_battle.runner.last_laid = &""
	var bare: Outcome = glimmer.outcome(Order.on(gwen, glimmer, wraith), _battle)
	_battle.runner.last_laid = &"fire"
	var echoed: Outcome = glimmer.outcome(Order.on(gwen, glimmer, wraith), _battle)
	_expect(bare.doses.is_empty() and bare.blows.size() == 1 and echoed.doses.size() == 1
			and echoed.doses[0].key == &"fire" and echoed.doses[0].amount == 1 + gwen.potency(),
			"Llewyrch lays the element laid last this turn, Fire, and nothing when none was")
	_do(aeron, _deed(aeron, "Toriad"), wraith)
	_expect(_battle.runner.last_laid == &"air", "the runner remembers Air as the last laid")
	wraith.stacks.clear()
	var reflection: Action = _deed(gwen, "Cysgodion")
	_battle.runner._round_orders.clear()
	_expect(reflection.orders(gwen, _battle).is_empty(),
			"Cysgodion has nothing to repeat when no ally has acted this round")
	_do(aeron, aeron.attack(), husk)
	husk.life = husk.vitals().life
	var orders: Array[Order] = reflection.orders(gwen, _battle)
	var again: Outcome = orders[0].action.outcome(orders[0], _battle) if not orders.is_empty() \
			else null
	var own: int = (aeron.attack() as Ability).damage_on(gwen, orders[0].target).amount \
			if again != null else -1
	_expect(again != null and again.valid and orders[0].action == reflection
			and again.blows.size() == 1 and again.blows[0].source == gwen
			and again.blows[0].amount == own and again.cost == reflection.cost,
			"Cysgodion repeats Aeron's Attack as her own blow, at its own price: %d" % own)
	_do(aeron, _deed(aeron, "Toriad"), wraith)
	var strong: Array[Order] = reflection.orders(gwen, _battle, true)
	var grand: Outcome = strong[0].action.outcome(strong[0], _battle) if not strong.is_empty() \
			else null
	var guarded: bool = false
	if grand != null:
		for charm: ConditionChange in grand.effects:
			guarded = guarded or (charm.unit == gwen and charm.condition == ETHER)
	_expect(grand != null and grand.valid and grand.essence == reflection.empower_cost and guarded,
			"empowered, it repeats Toriad's empowered form, Ether on her and all")
	_reset()
	_refill()
	var bite: Action = husk.deeds()[0]
	for deed: Action in husk.deeds():
		if deed.target == Action.Target.FOE and (deed as Ability).harm > 0:
			bite = deed
	var plain: Outcome = bite.outcome(Order.on(husk, bite, elinor), _battle)
	_do(gwen, _deed(gwen, "Drych"), gwen)
	var turned: Outcome = bite.outcome(Order.on(husk, bite, elinor), _battle)
	var half: int = (bite as Ability).damage_on(husk, husk, 0.5).amount
	var spared: bool = true
	for blow: Hit in turned.blows:
		spared = spared and blow.target == husk
	_expect(gwen.wears(MIRRORED) and plain.blows[0].target == elinor and spared
			and turned.blows[0].amount == half and turned.blows[0].reflex,
			"Drych turns a Husk's %s at Elinor back on it at half strength: %d"
			% [bite.display_name, half])
	var sweep: Ability = Ability.new()
	sweep.target = Action.Target.FOES
	sweep.harm = 4
	sweep.cost = 0
	var swept: Outcome = sweep.outcome(Order.everyone(husk, sweep), _battle)
	_expect(swept.blows.size() == 1 and swept.blows[0].target == husk,
			"an Action aimed at her whole side comes back once, not once an ally: %d blows"
			% swept.blows.size())
	husk.declared.clear()
	_battle.declare(husk)
	var silent: bool = husk.declared.is_empty()
	_open(gwen)
	_expect(not gwen.wears(MIRRORED), "until her next turn")
	_battle.cycle.turn_opened.emit(gwen)
	_expect(silent and not husk.declared.is_empty(), "a Husk with nothing worth declaring "
			+ "behind the mirror says its turn the moment the mirror is down")
	_reset()
	pass

# That Idris's songs build to a finale: a Penillion heartens the party and adds a Stanza, a Galar
# snares and burdens every enemy and adds another, and the Campwaith's blow and mend grow with the
# Stanzas, which it spends.
func _check_idris() -> void:
	var idris: Entity = _find(&"idris")
	var husk: Entity = _standing("Husk")
	_refill()
	_do(idris, _deed(idris, "Penillion"), null)
	var heartened: bool = true
	for one: Entity in _battle.side(Entity.Team.ALLY):
		heartened = heartened and one.wears(INSPIRED)
	_expect(heartened and idris.level_of(STANZA) == 1,
			"a Penillion inspires the party and gives Idris a Stanza")
	var cost: int = husk.deeds()[0].price(husk)
	_do(idris, _deed(idris, "Galar"), null)
	var snared: bool = true
	for one: Entity in _battle.side(Entity.Team.FOE):
		snared = snared and one.level_of(ENTANGLEMENT) == 2 and one.wears(BURDENED)
	_expect(snared and idris.level_of(STANZA) == 2 and husk.deeds()[0].price(husk) == cost + 1,
			"a Galar entangles and burdens every enemy, and gives a second Stanza; an enemy's "
			+ "next Action costs %d, not %d" % [cost + 1, cost])
	husk.spend(0)
	_expect(not husk.wears(BURDENED), "the burden goes once it acts")
	var finale: Action = _deed(idris, "Campwaith")
	var grown: Outcome = finale.outcome(Order.everyone(idris, finale), _battle)
	idris.lift(STANZA)
	var flat: Outcome = finale.outcome(Order.everyone(idris, finale), _battle)
	idris.adorn(STANZA, 0, 2)
	var mends: int = 0
	for flow: PoolChange in grown.flows:
		mends += 1 if flow.amount > 0 and not idris.hostile(flow.unit) else 0
	_expect(absf(float(grown.blows[0].amount) - float(flat.blows[0].amount) * 2.0) <= 1.0
			and mends == _battle.side(Entity.Team.ALLY).size()
			and grown.flows[0].amount > flat.flows[0].amount,
			"the Campwaith's blow doubles with two Stanzas, %d to %d, and it mends every ally"
			% [flat.blows[0].amount, grown.blows[0].amount])
	_do(idris, finale, null, true)
	_expect(idris.level_of(STANZA) == 2, "empowered, the Stanzas are kept")
	_refill()
	_do(idris, finale, null)
	_expect(not idris.wears(STANZA), "plain, they are all spent")
	_reset()
	pass

# Gives a deed, plain or empowered, at one target or at its whole side, and plays it out at once;
# returns what it did, or null when it could not be given.
func _do(actor: Entity, deed: Action, mark: Entity, empower: bool = false) -> Outcome:
	for order: Order in deed.orders(actor, _battle, empower):
		if mark != null and order.target != null and order.target != mark:
			continue
		var made: Outcome = order.action.outcome(order, _battle)
		if not made.valid:
			return null
		_battle.runner.push(made)
		_battle.runner.resolve_all()
		return made
	return null

# Fills everyone's Power and Essence, so no check is refused for want of them.
func _refill() -> void:
	for unit: Entity in _battle.units():
		unit.power = 99
		unit.essence = 99
	pass

# Puts everyone standing back to full Life with no stacks, no Conditions and nothing declared.
func _reset() -> void:
	for unit: Entity in _battle.units():
		if not unit.alive():
			continue
		unit.life = unit.vitals().life
		unit.stacks.clear()
		unit.declared.clear()
		for worn: Condition in unit.worn():
			unit.lift(worn)
	pass

# The first foe still standing whose name begins so.
func _standing(called: String) -> Entity:
	for unit: Entity in _battle.side(Entity.Team.FOE):
		if unit.alive() and unit.title().begins_with(called):
			return unit
	return null

# One unit's deed by display name.
func _deed(unit: Entity, called: String) -> Action:
	for deed: Action in unit.deeds():
		if deed.display_name == called:
			return deed
	return null

# The damage a deed's first blow would deal.
func _damage(actor: Entity, deed: Action, mark: Entity) -> int:
	var made: Outcome = deed.outcome(Order.on(actor, deed, mark), _battle)
	return made.blows[0].amount if not made.blows.is_empty() else -1

# Opens a unit's turn, plays out its upkeep, closes it, and says whether it could act.
func _open(unit: Entity) -> bool:
	var acts: bool = _battle.cycle.open_turn(unit)
	_battle.runner.resolve_all()
	_battle.cycle.close_turn()
	return acts

# Every unit's pools, stacks and Conditions, as a line.
func _snapshot() -> String:
	var bits: PackedStringArray = []
	for unit: Entity in _battle.units():
		bits.append("%s %d %d %d %s %d" % [unit.name, unit.life, unit.power, unit.essence,
				unit.stacks, unit.worn().size()])
	return "|".join(bits)

# Waits a number of physics frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
