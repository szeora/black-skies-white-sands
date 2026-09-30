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
# that Gwynt cleanses one stack of each ally's last element while its empowered form ends every
# harmful stack and Condition.
func _check_spend_and_cleanse() -> void:
	var elinor: Entity = _find(&"elinor")
	var wraith: Entity = _foe("Wraith")
	var spender: Action = _deed(elinor, "Rogue Deed II")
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
	elinor.adorn(STUNNED, STUNNED.turns)
	aeron.power = 9
	_battle.runner.push(gwynt.outcome(Order.everyone(aeron, gwynt), _battle))
	_battle.runner.resolve_all()
	_expect(elinor.stacks == {&"fire": 2} and elinor.wears(STUNNED),
			"Gwynt cleanses one stack of the last element, Bolt: %s" % elinor.stacks)
	var strong: Array[Order] = gwynt.orders(aeron, _battle, true)
	_battle.runner.push(strong[0].action.outcome(strong[0], _battle))
	_battle.runner.resolve_all()
	_expect(elinor.stacks.is_empty() and not elinor.wears(STUNNED),
			"empowered, it ends every harmful stack and Condition")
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
