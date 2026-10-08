extends Node

# The rules under every fight: the sheets and Guard, the element engine (stacks capped at three,
# the burst on a fourth with its triangular blow and its Condition at a level, the left-to-right
# order, chains, resistances, spending and cleansing), a burst's Condition going where its
# nature says — a boon to the burster, a harm to the target — and Light healing whoever bursts
# it, what every burst Condition does at its level and how it wears off, the Conditions being
# those ten
# and the characters' own and no others, what every race's Passives and every class's Skills
# do, the four Humans' own Actions, and every outcome staying a prediction until the runner
# applies it.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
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
const MARKED: Condition = preload("res://characters/conditions/marked.tres")
const MOMENTUM: Condition = preload("res://characters/conditions/momentum.tres")
const MIRRORED: Condition = preload("res://characters/conditions/mirrored.tres")
const STANZA: Condition = preload("res://characters/conditions/stanza.tres")
const BURDENED: Condition = preload("res://characters/conditions/burdened.tres")
const INSPIRED: Condition = preload("res://characters/conditions/inspired.tres")
const ENTANGLEMENT: Condition = preload("res://characters/conditions/entanglement.tres")
const SPENDER: Ability = preload("res://actions/library/stand_ins/rogue_2.tres")
const CONDITIONS: String = "res://characters/conditions"
const ALLOWED: Array[String] = ["fracture", "confluence", "blaze", "ether", "spark", "miasma",
		"entanglement", "vampirism", "night", "dawn", "broken", "drawn", "marked", "momentum",
		"mirrored", "mirrored_whole", "inspired", "stanza", "burdened"]
const BOONS: Dictionary[StringName, bool] = {&"earth": false, &"water": true, &"fire": false,
		&"air": true, &"bolt": false, &"poison": false, &"bramble": false, &"blood": true,
		&"dark": false, &"light": true}
const RACE: String = "res://characters/races/%s.tres"
const ARCHETYPE: String = "res://characters/archetypes/%s.tres"
const WORKED_OUT: Dictionary[StringName, String] = {&"aeron": "warrior", &"elinor": "rogue",
		&"idris": "cleric"}
const VOCATION: String = "res://characters/vocations/%s.tres"

var _fails: int = 0
var _battle: Battle = null

# Stages a standalone battle, holds its turns still, and runs every rules check.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	_battle.allies = _as_worked_out(_battle.allies)
	get_tree().root.add_child(_battle)
	await _frames(2)
	_battle.set_process(false)
	_battle.cycle.rush()
	for rider: Entity in _battle.units():
		rider.mounted = false
		rider.mount_life = 0
	_check_sheets()
	_check_guard()
	_check_stacks()
	_check_bursts()
	_check_chains()
	_check_nature()
	_check_spend_and_cleanse()
	_check_levels()
	_check_conditions()
	_check_pure()
	_check_races()
	_check_skills()
	_check_mounted()
	_check_companion()
	_check_summon()
	_check_shape()
	for rider: Entity in _battle.units():
		rider.mounted = false
		rider.mount_life = 0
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
	_expect(whole.life == 36 and whole.power == 5 and whole.essence == 4 and whole.guard == 2
			and Stats.barriers(0) == 0 and Stats.barriers(1) == 1 and Stats.barriers(7) == 4,
			"Life 20 + (10 + Str) x level, Power and Essence 4 + half Intellect and Psyche, "
			+ "Guard a barrier for every two Dexterity, the odd point counting: %d %d %d %d"
			% [whole.life, whole.power, whole.essence, whole.guard])
	var order: Array[Entity] = TurnCycle.ordered(_battle.units())
	var names: PackedStringArray = []
	for one: Entity in order:
		names.append(one.title())
	_expect(order[0].title() == "Elinor" and order.back().title() == "Wanderer",
			"initiative by Dexterity: %s" % ", ".join(names))
	pass

# That Guard is barriers (Roberto, October 2026): whole when the fight starts; a blow that meets
# one loses three quarters of itself to it and spends it as it lands, the blows of one action in
# order, so the third of them meets none; a blow that pierces meets none and spends none; Ether
# adds a barrier a level, standing, and takes it back as it fades, Entanglement takes one a level
# and gives none back; the planner's play-out puts them back; and whoever plans counts a barrier
# spent as worth something.
func _check_guard() -> void:
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	var kept: EntityState = aeron.state()
	var struck: Outcome = Outcome.natural()
	for index: int in range(3):
		struck.strike(Hit.upon(aeron, husk, 100))
	var through: Hit = Hit.upon(aeron, husk, 100)
	through.pierces = true
	var past: Outcome = Outcome.natural()
	past.strike(through)
	_expect(aeron.guard == 2 and aeron.guard_whole() == 2 and aeron.barrier_share() == 0.75
			and struck.blows[0].amount == 25 and struck.blows[0].barred
			and struck.blows[1].amount == 25 and struck.blows[2].amount == 100
			and not struck.blows[2].barred and through.amount == 100 and not through.barred,
			"a barrier takes three quarters off a blow, the blows of one action in order, and a "
			+ "piercing one meets none: %d, %d, %d; %d" % [struck.blows[0].amount,
			struck.blows[1].amount, struck.blows[2].amount, through.amount])
	var brain: Tactics = husk.tactics()
	var tally: Dictionary[Entity, float] = {}
	var barred: float = brain._blow_worth(husk, struck.blows[0], tally)
	OutcomeApplier.apply(past, null)
	var after_piercing: int = aeron.guard
	aeron.life = 999
	OutcomeApplier.apply(struck, null)
	_expect(after_piercing == 2 and aeron.guard == 0 and aeron.life == 999 - 150
			and is_equal_approx(barred, 25.0 * brain.harm_weight + Tactics.GUARD_WORTH),
			"each blow that met a barrier spends it as it lands, a piercing one spends none, "
			+ "and a planner counts the barrier with the blow: %d left, %d Life taken"
			% [aeron.guard, 999 - aeron.life])
	aeron.adorn(ETHER, 0, 2)
	var raised: Vector2i = Vector2i(aeron.guard, aeron.guard_whole())
	aeron.lift(ETHER)
	aeron.guard = 2
	aeron.adorn(ETHER, 0, 2)
	aeron.lift(ETHER)
	var faded: Vector2i = Vector2i(aeron.guard, aeron.guard_whole())
	aeron.adorn(ENTANGLEMENT, 0, 2)
	var lowered: Vector2i = Vector2i(aeron.guard, aeron.guard_whole())
	aeron.lift(ENTANGLEMENT)
	_expect(raised == Vector2i(2, 4) and faded == Vector2i(2, 2) and lowered == Vector2i(1, 1)
			and aeron.guard == 1 and aeron.guard_whole() == 2,
			"Ether adds a barrier a level, standing, and takes it back as it fades; "
			+ "Entanglement (a level lower on a Human) takes one a level and gives none back: "
			+ "%s, %s, %s, then %d of %d"
			% [raised, faded, lowered, aeron.guard, aeron.guard_whole()])
	aeron.restore(kept)
	_expect(aeron.guard == 2 and aeron.life == kept.life,
			"and the planner's play-out puts the barriers back: %d" % aeron.guard)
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

# That a burst's Condition goes where its nature says, for every one of the ten elements: a boon
# to whoever set the burst off, a harm to whoever burst; that Light's burst heals its burster and
# strikes nobody; and that no action lays an element on its user's own side.
func _check_nature() -> void:
	var idris: Entity = _find(&"idris")
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	var wraith: Entity = _foe("Wraith")
	var wrong: PackedStringArray = []
	for key: StringName in BOONS:
		var kind: Element = Element.of(key)
		var mark: Entity = wraith if husk.resists(key) else husk
		var made: Outcome = _lay_outcome(aeron, mark, [key, 4])
		var bearer: Entity = made.effects[0].unit if made.effects.size() == 1 else null
		if kind.boon() != BOONS[key] or bearer != (aeron if BOONS[key] else mark) \
				or made.effects[0].condition != kind.condition:
			wrong.append(String(key))
	_expect(wrong.is_empty(), "a burst's Condition goes to the burster when it is a boon and to "
			+ "the target when it is a harm, for all ten elements: %s" % ", ".join(wrong))
	idris.wound(30)
	husk.stacks[&"light"] = 3
	var lit: Outcome = _lay_outcome(idris, husk, [&"light", 1])
	var heal: int = 0
	for flow: PoolChange in lit.flows:
		heal += flow.amount if flow.unit == idris else 0
	_expect(lit.blows.is_empty() and heal == 30 and lit.effects.size() == 1
			and lit.effects[0].condition == DAWN and lit.effects[0].unit == idris
			and lit.effects[0].level == 4,
			"Light bursts into a mend of 30 for its burster (Psyche 5 halved, times 10) and "
			+ "Dawn 4 on them, and no blow: %s" % "; ".join(lit.lines()))
	husk.stacks.clear()
	idris.flow(Vitals.Pool.LIFE, 99)
	var kindly: Outcome = _lay_outcome(idris, aeron, [&"light", 1], Action.Target.ALLY)
	_expect(not kindly.valid, "an action aimed at an ally lays no element on them")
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
	var gwynt: Action = _action(aeron, "Gwynt")
	elinor.stacks[&"fire"] = 2
	elinor.stacks[&"bolt"] = 1
	aeron.stacks[&"poison"] = 1
	aeron.power = 9
	aeron.essence = 9
	_do(aeron, gwynt, wraith)
	_expect(elinor.stacks == {&"fire": 2} and aeron.stacks.is_empty()
			and wraith.stack(&"bolt") == 1 and wraith.stack(&"poison") == 1,
			"Gwynt blows the last stack off every ally onto its target: "
			+ "Elinor %s, the Wraith %s" % [elinor.stacks, wraith.stacks])
	wraith.stacks.clear()
	_find(&"idris").stacks[&"bramble"] = 2
	_do(aeron, gwynt, wraith, true)
	_expect(elinor.stacks.is_empty() and _find(&"idris").stacks.is_empty()
			and wraith.stack(&"fire") == 2 and wraith.stack(&"bramble") == 2,
			"empowered, it blows every stack off them all: the Wraith %s" % wraith.stacks)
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
# softens blows, Vampirism heals a share of them, Night saps Essence and Dawn heals. Aeron
# stands in as a Faerie for it, since a Human takes every harm a level lower.
func _check_levels() -> void:
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	var born: Race = _become(aeron, "faerie")
	aeron.adorn(FRACTURE, 0, 2)
	_battle.cycle.open_turn(aeron)
	_battle.runner.resolve_all()
	_expect(aeron.power == 3, "Fracture 2 starts the turn two Power short: %d" % aeron.power)
	_battle.cycle.close_turn()
	_expect(not aeron.wears(FRACTURE), "and clears when that turn ends")
	var toriad: Action = _action(aeron, "Toriad")
	var berlewyg: Action = _action(aeron, "Berlewyg")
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
	aeron.character.race = born
	aeron.rebuild()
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

# That the Conditions are the ten the elements leave, Broken and the characters' own, and no
# others; and that one worn for turns ages on time.
func _check_conditions() -> void:
	var found: PackedStringArray = []
	for file: String in DirAccess.get_files_at(CONDITIONS):
		if file.ends_with(".tres") and not ALLOWED.has(file.get_basename()):
			found.append(file)
	_expect(found.is_empty(), "the only Conditions are the ten the elements leave, Broken and "
			+ "the characters' own: %s" % ", ".join(found))
	var aeron: Entity = _find(&"aeron")
	var strength: int = aeron.score(Attributes.Kind.STRENGTH)
	aeron.adorn(INSPIRED, 2)
	_expect(aeron.score(Attributes.Kind.STRENGTH) == strength + 1,
			"Inspired raises every attribute by 1")
	_open(aeron)
	_expect(aeron.wears(INSPIRED), "still there after one turn of two")
	_open(aeron)
	_expect(not aeron.wears(INSPIRED) and aeron.score(Attributes.Kind.STRENGTH) == strength,
			"and gone after two")
	pass

# That asking what any action would do, of any unit at any target, plain or empowered, changes
# nothing.
func _check_pure() -> void:
	var asked: int = 0
	for unit: Entity in _battle.units():
		unit.power = 99
		unit.essence = 99
	var before: String = _snapshot()
	for unit: Entity in _battle.units():
		for action: Action in unit.all_actions():
			for empower: bool in [false, true]:
				for order: Order in action.orders(unit, _battle, empower):
					order.action.outcome(order, _battle)
					asked += 1
	_expect(_snapshot() == before, "%d outcomes asked for, nothing changed" % asked)
	_expect(asked > 60, "every unit had orders to ask about")
	pass

# That every race's two Passives do what they say (KITS.md): the Dreamer's Power for an empty
# place and the fall survived; a Human's harms landing lighter and Items costing less; a Faerie's
# Essence for a burst and Guard against a sweep; a Daemon's empowered form paid in Life and more
# damage against the afflicted; a Leshy's Life regrown and thorns; a Drake's larger bursts and
# half taken from them; a Colossus's Guard that cannot be lowered and shelter for its neighbours.
func _check_races() -> void:
	var dreamer: Entity = _find(&"dreamer")
	var aeron: Entity = _find(&"aeron")
	var elinor: Entity = _find(&"elinor")
	var idris: Entity = _find(&"idris")
	var husk: Entity = _foe("Husk")
	var wraith: Entity = _foe("Wraith")
	_reset()
	dreamer.renew()
	var full: int = dreamer.power
	idris.team = Entity.Team.FOE
	dreamer.renew()
	_expect(full == dreamer.vitals().power and dreamer.power == full + 1,
			"Lone Light: the Dreamer starts a turn with 1 more Power for an empty place: %d to %d"
			% [full, dreamer.power])
	idris.team = Entity.Team.ALLY
	var kept: EntityState = dreamer.state()
	var husk_blow: Outcome = Outcome.natural()
	husk_blow.blows.append(Hit.upon(dreamer, husk, 999))
	var foretold: bool = husk_blow.kills().is_empty() and not husk_blow.blows[0].lethal()
	husk_blow.blows.append(Hit.upon(dreamer, husk, 999))
	var twice: bool = husk_blow.kills() == [dreamer]
	dreamer.wound(999)
	var first: int = dreamer.life
	dreamer.life = 10
	dreamer.wound(999)
	_expect(first == 1 and dreamer.life == 0, "Lucid: a blow that would put the Dreamer down "
			+ "leaves them at 1 Life, once a fight")
	_expect(foretold and twice, "and what an action would do knows it: one such blow is no kill, a "
			+ "second is")
	dreamer.restore(kept)
	aeron.adorn(BLAZE, 0, 4)
	aeron.adorn(SPARK, 0, 1)
	aeron.adorn(ETHER, 0, 2)
	_expect(aeron.level_of(BLAZE) == 3 and not aeron.wears(SPARK) and aeron.level_of(ETHER) == 2,
			"Adaptable: a harm lands on a Human a level lower, a boon as it is")
	var use: Action = _action(aeron, "Use an Item")
	_expect(use.price(aeron) == 1 and use.price(dreamer) == 2,
			"Resourceful: an Item costs a Human 1 Power, anyone else 2")
	_reset()
	var was: Race = _become(aeron, "faerie")
	var burst: Outcome = _lay_outcome(aeron, husk, [&"fire", 4])
	var essence: int = 0
	for flow: PoolChange in burst.flows:
		essence += flow.amount if flow.pool == Vitals.Pool.ESSENCE and flow.unit == aeron else 0
	_expect(essence == 1, "Starborn: a Faerie regains 1 Essence for a burst they set off")
	_expect(aeron.barrier_share(true) == 1.0 and aeron.barrier_share() == Entity.BARRIER_SHARE,
			"Weightless: their Guard counts double against a sweep, a barrier taking the whole "
			+ "blow: %.2f to %.2f" % [aeron.barrier_share(), aeron.barrier_share(true)])
	_become(aeron, "daemon")
	_refill()
	var toriad: Action = _action(aeron, "Toriad")
	aeron.essence = 0
	var price: int = aeron.essence_price()
	var life: int = aeron.life
	var paid: Outcome = _do(aeron, toriad, wraith, true)
	_expect(price == ceili(float(aeron.vitals().life) * 0.1) and paid != null
			and aeron.life == life - price * toriad.empower_cost,
			"Pact: with no Essence a Daemon pays for an empowered form in Life: %d" % price)
	_reset()
	_refill()
	var cleave: Action = _action(aeron, "Cleave")
	var plain: int = _damage(aeron, cleave, husk)
	husk.adorn(BLAZE, 0, 1)
	_expect(_damage(aeron, cleave, husk) == roundi(float(plain) * 1.25),
			"Malice: a quarter more damage to an enemy wearing a harm: %d to %d"
			% [plain, _damage(aeron, cleave, husk)])
	husk.lift(BLAZE)
	husk.adorn(DRAWN, 1)
	_expect(_damage(aeron, cleave, husk) == plain,
			"and none against one wearing only something else harmful, such as Drawn")
	_reset()
	_become(aeron, "leshy")
	aeron.wound(20)
	var grown: Outcome = aeron.upkeep()
	_expect(grown.flows.size() == 1 and grown.flows[0].amount
			== roundi(float(aeron.vitals().life) * 0.05),
			"Rooted: a Leshy heals 5%% of their Life at the top of their turn: %d"
			% (grown.flows[0].amount if not grown.flows.is_empty() else 0))
	_refill()
	_do(husk, husk.all_actions()[0], aeron)
	_expect(husk.stack(&"bramble") == 1,
			"Thornhide: an enemy that strikes them in melee takes 1 Bramble")
	_reset()
	var human_burst: int = _lay_outcome(husk, elinor, [&"fire", 4]).blows[0].amount
	_become(aeron, "drake")
	var larger: Outcome = _lay_outcome(aeron, husk, [&"fire", 4])
	_expect(larger.effects[0].level == 5 and larger.doses[0].burst == 5,
			"Cataclysm: a burst a Drake sets off counts one stack more: Blaze %d"
			% larger.effects[0].level)
	aeron.guard = 0
	var scaled: int = _lay_outcome(husk, aeron, [&"fire", 4]).blows[0].amount
	_expect(absf(float(scaled) - float(human_burst) * 0.5) <= 1.0,
			"Scales: a Drake takes half the damage of a burst: %d of %d" % [scaled, human_burst])
	_become(aeron, "colossus")
	var guard: int = aeron.guard
	aeron.adorn(ENTANGLEMENT, 0, 4)
	aeron.adorn(ETHER, 0, 2)
	_expect(guard == 2 and aeron.guard == guard + 2 and aeron.guard_whole() == guard + 2,
			"Mountain: nothing a Colossus wears lowers their Guard, only raises it: %d to %d"
			% [guard, aeron.guard])
	var sweep: Ability = Ability.new()
	sweep.target = Action.Target.FOES
	sweep.harm = 20
	sweep.might = 0.0
	sweep.cost = 0
	var swept: Outcome = sweep.outcome(Order.everyone(husk, sweep), _battle)
	var taken: Dictionary[Entity, float] = {}
	for blow: Hit in swept.blows:
		taken[blow.target] = float(blow.amount)
	_expect(absf(taken[elinor] - 15.0) <= 1.0 and absf(taken[dreamer] - 15.0) <= 1.0
			and absf(taken[idris] - 20.0) <= 1.0,
			"Shelter: the allies beside a Colossus take a quarter less from a sweep, the rest "
			+ "all of it: %d, %d, %d" % [roundi(taken[dreamer]), roundi(taken[elinor]),
			roundi(taken[idris])])
	aeron.character.race = was
	aeron.rebuild()
	_reset()
	pass

# That every class's two Skills do what they say (KITS.md): the Warrior's Cleave reaching the
# enemies beside its target and Sunder past Guard, wearing poise, its Power back on a Break; the
# Rogue's Backstab a critical on whoever is not looking and Exploit spending every stack; the
# Wizard's Amplify adding to what is there and Detonate bursting it on the spot; the Cleric's
# Mend doubled for the badly hurt and Absolve paying Life for every stack it takes.
func _check_skills() -> void:
	var dreamer: Entity = _find(&"dreamer")
	var aeron: Entity = _find(&"aeron")
	var elinor: Entity = _find(&"elinor")
	var idris: Entity = _find(&"idris")
	var wraith: Entity = _foe("Wraith")
	var husk: Entity = _foe("Husk")
	_reset()
	_refill()
	var cleave: Action = _action(aeron, "Cleave")
	var cut: Outcome = cleave.outcome(Order.on(aeron, cleave, wraith), _battle)
	var wide: Array[Order] = cleave.orders(aeron, _battle, true).filter(
			func(one: Order) -> bool: return one.target == wraith)
	var whole: Outcome = wide[0].action.outcome(wide[0], _battle)
	_expect(cut.blows.size() == 3 and cut.blows[0].target == wraith
			and cut.blows[1].target != wraith and cut.blows[1].amount < cut.blows[0].amount
			and whole.blows.size() == 3,
			"Cleave strikes its target and, for half, the enemies standing beside it: %d, %d, %d"
			% [cut.blows[0].amount, cut.blows[1].amount, cut.blows[2].amount])
	var sunder: Ability = _action(aeron, "Sunder") as Ability
	husk.adorn(ETHER, 0, 4)
	var open: Hit = sunder.damage_on(aeron, husk)
	var met: Outcome = Outcome.natural()
	met.strike(open)
	met.strike((cleave as Ability).damage_on(aeron, husk))
	var raw: int = roundi(float(sunder.harm) + float(aeron.score(sunder.attribute))
			* sunder.might)
	_expect(husk.guard == 4 and open.amount == raw and not open.barred and open.wear == 1
			and met.blows[1].barred,
			"Sunder ignores Guard and wears a point of poise: %d past %d barriers, which a "
			% [open.amount, husk.guard] + "Cleave would meet")
	aeron.power = 5
	_do(aeron, sunder, husk)
	var after_one: int = husk.poise
	_do(aeron, sunder, husk)
	_expect(after_one == 1 and husk.wears(Entity.broken_mark()) and aeron.power == 3,
			"a second Breaks the Husk, and the Power it cost comes back: %d left" % aeron.power)
	_reset()
	husk.poise = 1
	aeron.adorn(CONFLUENCE, 0, 1)
	aeron.power = aeron.vitals().power + 2
	var above: int = aeron.power
	_do(aeron, sunder, husk)
	_expect(aeron.power == above, "what comes back is what it was paid with, a Power less for "
			+ "Confluence, and Power above the whole stays: %d of %d" % [aeron.power, above])
	aeron.power = aeron.vitals().power + 2
	aeron.flow(Vitals.Pool.POWER, 1)
	_expect(aeron.power == aeron.vitals().power + 2,
			"a gain never lowers a pool that stands above its whole")
	_reset()
	husk.poise = husk.poise_most()
	_refill()
	var backstab: Ability = _action(elinor, "Backstab") as Ability
	var unseen: float = backstab.damage_on(elinor, husk).chance
	_battle.declare(husk)
	for aim: Intent in husk.declared:
		aim.retarget(elinor, _battle)
	_expect(is_equal_approx(unseen, 1.0) and backstab.damage_on(elinor, husk).chance < 1.0
			and not husk.declared.is_empty(),
			"Backstab is a critical hit on an enemy none of whose intents names the Rogue")
	husk.declared.clear()
	var exploit: Ability = _action(elinor, "Exploit") as Ability
	var bare: int = _damage(elinor, exploit, wraith)
	wraith.stacks[&"fire"] = 2
	wraith.stacks[&"bramble"] = 1
	var spent: Outcome = exploit.outcome(Order.on(elinor, exploit, wraith), _battle)
	var gone: int = 0
	for dose: ElementChange in spent.doses:
		gone -= dose.amount
	var kept: Array[Order] = exploit.orders(elinor, _battle, true).filter(
			func(one: Order) -> bool: return one.target == wraith)
	var stay: Outcome = kept[0].action.outcome(kept[0], _battle)
	_expect(absi(spent.blows[0].amount - roundi(float(bare) * 2.5)) <= 1 and gone == 3
			and stay.doses.is_empty() and stay.blows[0].amount == spent.blows[0].amount,
			"Exploit spends every stack for half again the damage each, %d to %d; empowered, "
			% [bare, spent.blows[0].amount] + "the stacks stay")
	var amplify: Action = _action(dreamer, "Amplify")
	var swollen: Outcome = amplify.outcome(Order.on(dreamer, amplify, wraith), _battle)
	wraith.stacks.clear()
	var kindled: Outcome = amplify.outcome(Order.on(dreamer, amplify, wraith), _battle)
	_expect(swollen.doses.size() == 2 and swollen.doses[0].amount == 1
			and swollen.doses[1].key == &"bramble" and kindled.doses.size() == 1
			and kindled.doses[0].key == &"fire",
			"Amplify adds a stack to every element the target carries, and lays Fire on one "
			+ "carrying none")
	wraith.stacks[&"fire"] = 2
	wraith.stacks[&"bolt"] = 1
	var detonate: Action = _action(dreamer, "Detonate")
	var blast: Outcome = detonate.outcome(Order.on(dreamer, detonate, wraith), _battle)
	var chain: Array[Order] = detonate.orders(dreamer, _battle, true).filter(
			func(one: Order) -> bool: return one.target == wraith)
	var both: Outcome = chain[0].action.outcome(chain[0], _battle)
	_expect(blast.effects.size() == 1 and blast.effects[0].condition == BLAZE
			and blast.effects[0].level == 2 and blast.doses[0].burst == 2
			and both.effects.size() == 2 and both.blows.size() == 2,
			"Detonate bursts the element the target carries most of, whatever its count: Blaze "
			+ "%d; empowered, every element it carries" % blast.effects[0].level)
	wraith.stacks.clear()
	var none: Outcome = detonate.outcome(Order.on(dreamer, detonate, wraith), _battle)
	_expect(not none.valid, "and with nothing on the target it has nothing to do")
	var mend: Ability = _action(idris, "Mend") as Ability
	var light: int = mend.mend_on(idris, aeron)
	aeron.wound(aeron.life - 5)
	_expect(mend.mend_on(idris, aeron) == light * 2,
			"Mend restores twice as much to an ally under half their Life: %d to %d"
			% [light, mend.mend_on(idris, aeron)])
	_reset()
	var absolve: Action = _action(idris, "Absolve")
	aeron.stacks[&"poison"] = 1
	elinor.stacks[&"fire"] = 2
	aeron.wound(10)
	var cleared: Outcome = absolve.outcome(Order.everyone(idris, absolve), _battle)
	var mended: int = 0
	for flow: PoolChange in cleared.flows:
		mended += flow.amount if flow.unit == aeron else 0
	_expect(cleared.doses.size() == 2 and mended == 6
			and cleared.flows.size() == _battle.side(Entity.Team.ALLY).size(),
			"Absolve takes the last stack off every ally and restores 3 Life to each for every "
			+ "stack taken: %d" % mended)
	_reset()
	husk.poise = husk.poise_most()
	pass

# Makes a unit's Character one of another race, and returns the race it was.
func _become(unit: Entity, key: String) -> Race:
	var was: Race = unit.character.race
	for worn: Condition in unit.worn():
		unit.lift(worn)
	unit.character.race = load(RACE % key) as Race
	unit.rebuild()
	return was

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
	var action: Ability = _layer(pairs, aim)
	return action.outcome(Order.on(actor, action, mark), _battle)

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
	var berlewyg: Action = _action(aeron, "Berlewyg")
	var base: int = berlewyg.outcome(Order.everyone(aeron, berlewyg), _battle).blows[0].amount
	husk.power = 0
	husk.poise = 99
	_do(aeron, _action(aeron, "Toriad"), husk)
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
	_do(aeron, _action(aeron, "Toriad"), husk, true)
	_expect(aeron.level_of(ETHER) == maxi(before, 2), "empowered, Toriad gives him Ether 2")
	_open(husk)
	_expect(not husk.wears(DRAWN), "the draw ends with that enemy's turn")
	husk.poise = husk.poise_most()
	_reset()
	pass

# That Elinor hunts one quarry: Arogl marks an enemy she follows every ally's blow on with a
# hit of her own; Neidio strikes it once for every stack, and nobody else; and Helfa, when it
# kills, frees her next Action this turn and carries the Mark on to the weakest enemy.
func _check_elinor() -> void:
	var elinor: Entity = _find(&"elinor")
	var aeron: Entity = _find(&"aeron")
	var wraith: Entity = _foe("Wraith")
	_refill()
	_do(elinor, _action(elinor, "Arogl"), wraith)
	_expect(wraith.level_of(MARKED) == 2 and MARKED.laid_by(wraith) == elinor,
			"Arogl marks the Wraith as Marked 2, Elinor's")
	var follows: Array[Hit] = []
	var fangs: Array[Hit] = []
	var seen: Callable = func(blow: Hit) -> void:
			if blow.fanged:
				fangs.append(blow)
			elif blow.reflex and blow.source == elinor:
				follows.append(blow)
	_battle.runner.struck.connect(seen)
	_do(aeron, _action(aeron, "Toriad"), wraith)
	_expect(follows.size() == 1 and follows[0].target == wraith and follows[0].amount > 0,
			"she follows Aeron's blow on it with a hit of her own: %d" % follows.size())
	follows.clear()
	wraith.life = wraith.vitals().life
	wraith.stacks.clear()
	wraith.stacks[&"fire"] = 2
	wraith.stacks[&"poison"] = 1
	var flurried: Action = _action(elinor, "Neidio")
	var hunted: Array[Order] = flurried.orders(elinor, _battle)
	_expect(hunted.size() == 1 and hunted[0].target == wraith,
			"Neidio can be aimed at the Marked enemy and at nobody else")
	var flurry: Outcome = flurried.outcome(Order.on(elinor, flurried, wraith), _battle)
	wraith.stacks.clear()
	var single: Outcome = flurried.outcome(Order.on(elinor, flurried, wraith), _battle)
	_expect(flurry.blows.size() == 3 and single.blows.size() == 1,
			"it strikes once for every stack the Marked enemy carries, 3 for three, and once for none")
	wraith.stacks[&"fire"] = 2
	_do(elinor, flurried, wraith, true)
	_expect(wraith.stack(&"blood") == 2 and follows.size() == 2,
			"empowered, every strike lays a Blood, and she follows each with a hit of her own: "
			+ "%d Blood, %d hits" % [wraith.stack(&"blood"), follows.size()])
	_expect(not fangs.is_empty() and fangs[-1].source == elinor and fangs[-1].target == wraith,
			"and her companion bites whoever she has just struck, once an Action: %d bites"
			% fangs.size())
	_battle.runner.struck.disconnect(seen)
	_reset()
	_refill()
	var husks: Array[Entity] = []
	for one: Entity in _battle.side(Entity.Team.FOE):
		if one.title().begins_with("Husk"):
			husks.append(one)
	var chase: Action = _action(elinor, "Helfa")
	var whole: int = chase.outcome(Order.on(elinor, chase, husks[0]), _battle).blows[0].amount
	husks[0].life = floori(float(husks[0].vitals().life) * 0.5) - 1
	var strong: Array[Order] = chase.orders(elinor, _battle, true).filter(func(one: Order) -> bool:
			return one.target == husks[0])
	var culled: int = strong[0].action.outcome(strong[0], _battle).blows[0].amount
	_expect(absi(culled - whole * 2) <= 1, "empowered, Helfa deals double under half Life: "
			+ "%d to %d" % [whole, culled])
	husks[0].life = 1
	husks[0].adorn(MARKED, 0, 3)
	husks[0].layers[MARKED] = elinor
	husks[1].life = 5
	_do(elinor, chase, husks[0])
	_expect(not husks[0].alive() and elinor.level_of(MOMENTUM) == 3
			and _action(elinor, "Neidio").price(elinor) == 0 and chase.price(elinor) == 0,
			"Helfa puts the Husk down and Elinor's next Action costs nothing")
	_expect(husks[1].level_of(MARKED) == 3 and MARKED.laid_by(husks[1]) == elinor,
			"and the Mark leaps to the enemy with the least Life, still hers")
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
	var glimmer: Action = _action(gwen, "Llewyrch")
	_battle.runner.last_laid = &""
	var bare: Outcome = glimmer.outcome(Order.on(gwen, glimmer, wraith), _battle)
	_battle.runner.last_laid = &"fire"
	var echoed: Outcome = glimmer.outcome(Order.on(gwen, glimmer, wraith), _battle)
	_expect(bare.doses.is_empty() and bare.blows.size() == 1 and echoed.doses.size() == 1
			and echoed.doses[0].key == &"fire" and echoed.doses[0].amount == 1 + gwen.potency(),
			"Llewyrch lays the element laid last this turn, Fire, and nothing when none was")
	_do(aeron, _action(aeron, "Toriad"), wraith)
	_expect(_battle.runner.last_laid == &"air", "the runner remembers Air as the last laid")
	wraith.stacks.clear()
	var reflection: Action = _action(gwen, "Cysgodion")
	_battle.runner._round_orders.clear()
	_expect(reflection.orders(gwen, _battle).is_empty(),
			"Cysgodion has nothing to repeat when no ally has acted this round")
	var cleave: Ability = _action(aeron, "Cleave") as Ability
	_do(aeron, cleave, husk)
	_reset()
	var orders: Array[Order] = reflection.orders(gwen, _battle)
	var again: Outcome = orders[0].action.outcome(orders[0], _battle) if not orders.is_empty() \
			else null
	var own: int = cleave.damage_on(gwen, orders[0].target).amount if again != null else -1
	_expect(again != null and again.valid and orders[0].action == reflection
			and again.blows.size() >= 1 and again.blows[0].source == gwen
			and again.blows[0].amount == own and again.cost == reflection.cost,
			"Cysgodion repeats Aeron's Cleave as her own blow, at its own price: %d" % own)
	_do(aeron, _action(aeron, "Toriad"), wraith)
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
	var bite: Action = husk.all_actions()[0]
	for action: Action in husk.all_actions():
		if action.target == Action.Target.FOE and (action as Ability).harm > 0:
			bite = action
	var plain: Outcome = bite.outcome(Order.on(husk, bite, elinor), _battle)
	_do(gwen, _action(gwen, "Drych"), gwen)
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
	_do(idris, _action(idris, "Penillion"), null)
	var heartened: bool = true
	for one: Entity in _battle.side(Entity.Team.ALLY):
		heartened = heartened and one.wears(INSPIRED)
	_expect(heartened and idris.level_of(STANZA) == 1,
			"a Penillion inspires the party and gives Idris a Stanza")
	var cost: int = husk.all_actions()[0].price(husk)
	_do(idris, _action(idris, "Galar"), null)
	var snared: bool = true
	for one: Entity in _battle.side(Entity.Team.FOE):
		snared = snared and one.level_of(ENTANGLEMENT) == 2 and one.wears(BURDENED)
	_expect(snared and idris.level_of(STANZA) == 2 and husk.all_actions()[0].price(husk) == cost + 1,
			"a Galar entangles and burdens every enemy, and gives a second Stanza; an enemy's "
			+ "next Action costs %d, not %d" % [cost + 1, cost])
	husk.spend(0)
	_expect(not husk.wears(BURDENED), "the burden goes once it acts")
	var finale: Action = _action(idris, "Campwaith")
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

# Gives an action, plain or empowered, at one target or at its whole side, and plays it out at
# once; returns what it did, or null when it could not be given.
func _do(actor: Entity, action: Action, mark: Entity, empower: bool = false) -> Outcome:
	for order: Order in action.orders(actor, _battle, empower):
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

# Puts everyone standing back to full Life with no stacks, no Conditions, nothing declared and
# no barrier standing, so that a check which is not about Guard counts whole blows.
func _reset() -> void:
	for unit: Entity in _battle.units():
		if not unit.alive():
			continue
		unit.life = unit.vitals().life
		unit.guard = 0
		unit.mounted = false
		unit.mount_life = 0
		unit.stacks.clear()
		unit.declared.clear()
		for worn: Condition in unit.worn():
			unit.lift(worn)
	pass

# That a Knight rides (KITS.md, Mounted): on a mount with half his Life, which takes his blows
# first and at none throws him; the first melee blow of his turn a charge, half again and a
# point of poise, and only that one; and that what the forecasts and the planner read knows it.
func _check_mounted() -> void:
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	_reset()
	_refill()
	aeron.rebuild()
	_refill()
	husk.poise = 99
	var whole: int = aeron.mount_whole()
	_expect(aeron.mounted and aeron.mount_life == whole and aeron.view.body.riding()
			and whole == roundi(float(aeron.vitals().life) * 0.5),
			"a Knight rides into the fight, on a mount with half his Life: %d" % whole)
	var cleave: Action = _action(aeron, "Cleave")
	aeron.charged = true
	var plain: int = _damage(aeron, cleave, husk)
	aeron.charged = false
	var charge: Outcome = cleave.outcome(Order.on(aeron, cleave, husk), _battle)
	_expect(charge.blows[0].amount == roundi(float(plain) * 1.5) and charge.blows[0].wear == 1
			and not aeron.charged, "his first melee blow of a turn is a charge, half again and "
			+ "a point of poise: %d to %d" % [plain, charge.blows[0].amount])
	_battle.runner.push(charge)
	_battle.runner.resolve_all()
	_expect(aeron.charged and _damage(aeron, cleave, husk) == plain,
			"and only the first: the next lands as it would on foot")
	aeron.renew()
	_expect(not aeron.charged, "until his next turn gives him the charge again")
	var life: int = aeron.life
	var saved: EntityState = aeron.state()
	aeron.wound(whole - 1)
	var held: bool = aeron.life == life and aeron.mount_life == 1 and aeron.mounted
	var blow: Hit = Hit.upon(aeron, husk, aeron.life)
	var spared: bool = not blow.lethal()
	var tale: Outcome = Outcome.natural()
	tale.blows.append(blow)
	_expect(held and spared and tale.kills().is_empty(), "the mount takes his blows first, and "
			+ "what an action would do knows it: a blow of all his Life is no kill")
	aeron.wound(5)
	_expect(not aeron.mounted and aeron.life == life - 4 and not aeron.charging(cleave)
			and aeron.states() == PackedStringArray(["Unhorsed"]),
			"at none he is thrown, takes what is left of the blow, and fights on foot: %s"
			% aeron.states())
	aeron.restore(saved)
	_expect(aeron.mounted and aeron.mount_life == whole and aeron.life == life,
			"and the planner's play-out puts him back in the saddle")
	_reset()
	husk.poise = husk.poise_most()
	pass

# That a Hunter keeps an animal (KITS.md, Companion): beside her and nobody in the line; biting
# whoever she has just struck with an Action or Skill on one enemy, and nothing after a sweep;
# set on an enemy by Sic, biting it at the top of each of her turns and easing its blows on
# anyone but her, with Blood in every bite when empowered.
func _check_companion() -> void:
	var elinor: Entity = _find(&"elinor")
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	var wraith: Entity = _foe("Wraith")
	_reset()
	_refill()
	husk.poise = 99
	var beside_her: Creature = _battle.formation.escort_of(elinor)
	_expect(beside_her != null and beside_her.beast == elinor.companion()
			and _battle.formation.line_of(Entity.Team.ALLY).size() == 4,
			"a Hunter's animal stands beside her, and is nobody in the line")
	var fangs: Array[Hit] = []
	var seen: Callable = func(blow: Hit) -> void:
			if blow.fanged:
				fangs.append(blow)
	_battle.runner.struck.connect(seen)
	_do(elinor, _action(elinor, "Backstab"), husk)
	_expect(fangs.size() == 1 and fangs[0].target == husk and fangs[0].source == elinor
			and fangs[0].reflex and fangs[0].amount > 0,
			"it bites whoever she has just struck: %d for %d" % [fangs.size(),
			fangs[0].amount if not fangs.is_empty() else 0])
	_battle.runner.push(_lay_outcome(elinor, null, [&"fire", 1], Action.Target.FOES))
	_battle.runner.resolve_all()
	_expect(fangs.size() == 1, "and nobody after an Action on a whole side")
	var sic: Action = _action(elinor, "Sic")
	var idle: Outcome = sic.outcome(Order.on(elinor, sic, wraith), _battle)
	_expect(idle.valid and idle.changes.size() == 1 and elinor.prey == null,
			"Sic is worked out without setting anything")
	_do(elinor, sic, wraith)
	_expect(elinor.prey == wraith and wraith.hounds == [elinor] and fangs.size() == 2
			and elinor.states() == PackedStringArray(["Set on Wraith"]),
			"Sic sets it on an enemy, with a first bite: %s" % elinor.states())
	var claw: Action = null
	for one: Action in wraith.all_actions():
		if one is Ability and (one as Ability).harm > 0 and one.target == Action.Target.FOE:
			claw = one
	var eased: int = _damage(wraith, claw, aeron)
	var own: int = _damage(wraith, claw, elinor)
	elinor.set_prey(null, false)
	var free: int = _damage(wraith, claw, aeron)
	var open: int = _damage(wraith, claw, elinor)
	elinor.set_prey(wraith, false)
	_expect(absi(eased - roundi(float(free) * 0.75)) <= 1 and eased < free and own == open,
			"that enemy deals a quarter less to anyone but her: %d for %d, her own %d" % [eased,
			free, own])
	aeron.set_prey(wraith, false)
	aeron.set_prey(null, false)
	_expect(wraith.hounds == [elinor] and _damage(wraith, claw, aeron) == eased,
			"and another setting on it and off again leaves her hold on it as it was")
	var before: int = wraith.life
	_open(elinor)
	_expect(wraith.life < before and fangs.size() == 3,
			"and is bitten at the top of each of her turns: %d Life" % (before - wraith.life))
	_refill()
	wraith.stacks.clear()
	_do(elinor, sic, wraith, true)
	_expect(elinor.prey_bleeds and wraith.stack(&"blood") == 1,
			"empowered, every bite lays a Blood: %d" % wraith.stack(&"blood"))
	var whole: int = wraith.life
	wraith.life = 0
	var none: Outcome = elinor.hunt()
	wraith.life = whole
	_expect(none == null and elinor.prey == null and wraith.hounds.is_empty(),
			"and once its prey is down it is set on nobody")
	_expect(sic.aims(aeron, _battle).is_empty() and not sic.aims(elinor, _battle).is_empty(),
			"and nobody without a companion can be handed Sic to do in their name")
	_battle.runner.struck.disconnect(seen)
	husk.poise = husk.poise_most()
	_reset()
	pass

# That a Summoner calls a fifth (KITS.md, Summon): a creature in their line after everyone's
# people, with its own turns and Actions, half its Summoner's Life and attributes, that fills no
# place in the party, takes nothing the party gives and can be aimed at by its enemies; the line
# standing closer to fit it; Call hurrying it on while it stands and bringing it back when it
# has fallen; and nothing of it kept once the fight is over.
func _check_summon() -> void:
	var dreamer: Entity = _find(&"dreamer")
	var idris: Entity = _find(&"idris")
	var husk: Entity = _foe("Husk")
	_reset()
	var paths: Array[Archetype] = dreamer.character.archetypes.duplicate()
	dreamer.character.archetypes.assign([load(ARCHETYPE % "summoner") as Archetype])
	dreamer.rebuild()
	_refill()
	var creature: Entity = _battle.servant_of(dreamer)
	var line: Array[Entity] = _battle.formation.line_of(Entity.Team.ALLY)
	_expect(creature != null and creature.summon != null and creature.team == Entity.Team.ALLY
			and line.size() == 5 and line[4] == creature
			and _battle.party_size(Entity.Team.ALLY) == 4,
			"a Summoner's creature stands as a fifth in the line, and fills no place in the party")
	var master: Vitals = dreamer.vitals()
	_expect(creature.vitals().life == roundi(float(master.life) * 0.5)
			and creature.score(Attributes.Kind.INTELLECT)
			== roundi(float(dreamer.character.attributes().intellect) * 0.5)
			and creature.vitals().essence == 0 and creature.life == creature.vitals().life,
			"with half its Summoner's Life and attributes: %d Life, INT %d" % [
			creature.vitals().life, creature.score(Attributes.Kind.INTELLECT)])
	_expect(creature.menu(Entity.ACTION_GROUP).size() == 2
			and creature.menu(Entity.SKILL_GROUP).is_empty()
			and creature.menu(Entity.ITEM_GROUP).is_empty()
			and TurnCycle.ordered(_battle.units()).has(creature),
			"its own turns, and Actions of its own and nothing else")
	var widest: float = 0.0
	for one: Entity in line:
		widest = maxf(widest, absf(_battle.formation.seat_of(one).z))
	_expect(widest <= Formation.LINE_SPAN * 0.5,
			"the five stand closer to fit the field: %.1f m from the middle at most" % widest)
	var helped: bool = false
	for order: Order in _action(idris, "Mend").orders(idris, _battle):
		helped = helped or order.target == creature
	var aimed: bool = false
	for order: Order in husk.all_actions()[0].orders(husk, _battle):
		aimed = aimed or order.target == creature
	_expect(not helped and aimed, "it takes nothing the party gives, and its enemies may aim "
			+ "at it")
	var summons: Action = _action(dreamer, "Call")
	_do(dreamer, summons, null)
	_expect(_battle.cycle.queue().front() == creature,
			"Call hurries a standing creature on: it acts next, out of turn")
	var lost: int = _battle.fallen(Entity.Team.ALLY)
	var end: Outcome = Outcome.natural()
	end.blows.append(Hit.upon(creature, husk, 999))
	_battle.runner.react(end)
	_battle.runner.resolve_all()
	_expect(not creature.alive() and creature.down and _battle.fallen(Entity.Team.ALLY) == lost
			and _battle.stands(Entity.Team.ALLY), "it falls like anyone, and is nobody lost")
	var fallen: EntityState = creature.state()
	creature.quiet = true
	StateChange.call_back(dreamer, creature, 5).land()
	var risen: bool = creature.alive() and not creature.down
	creature.restore(fallen)
	creature.quiet = false
	dreamer.tactics().declare(dreamer, _battle)
	_expect(risen and not creature.alive() and creature.down
			and _battle.everyone().has(creature) and not _battle.units().has(creature),
			"the planner's play-out takes in the fallen too, so one it calls back in a plan is "
			+ "put back down")
	_refill()
	_do(dreamer, summons, null)
	_expect(creature.alive() and not creature.down
			and creature.life == roundi(float(creature.vitals().life) * 0.5),
			"and Call brings a fallen one back at half its Life: %d" % creature.life)
	var tale: BattleResult = BattleResult.of(_battle, true)
	_expect(not tale.left.has(null) and not tale.survivors.has(creature.title())
			and tale.left.size() == 4, "nothing of it is kept when the fight is over")
	dreamer.character.archetypes.assign(paths)
	dreamer.rebuild()
	_expect(_battle.servant_of(dreamer) == null
			and _battle.formation.line_of(Entity.Team.ALLY).size() == 4,
			"and one who no longer summons has no creature")
	for rider: Entity in _battle.units():
		rider.mounted = false
	_reset()
	pass

# That a Druid changes shape (KITS.md, Wild Shape): Shift into a beast and back, a tenth of
# their Life each time; shifted, the beast's two Skills in their class's place, no Item,
# Strength for Psyche and each barrier taking half again as much off a blow; worked out without
# changing anything, and put back by the planner.
func _check_shape() -> void:
	var idris: Entity = _find(&"idris")
	_reset()
	var paths: Array[Archetype] = idris.character.archetypes.duplicate()
	idris.character.archetypes.assign([load(ARCHETYPE % "druid") as Archetype])
	idris.rebuild()
	_refill()
	var shift: Action = _action(idris, "Shift")
	var own: Array[Action] = idris.menu(Entity.SKILL_GROUP).duplicate()
	var share: float = idris.barrier_share()
	idris.life -= 20
	var hurt: int = idris.life
	var idle: Outcome = shift.outcome(Order.on(idris, shift, idris), _battle)
	_expect(idle.valid and not idris.shifted and idris.life == hurt,
			"Shift is worked out without changing anything")
	_do(idris, shift, null)
	var beast: Array[Action] = idris.menu(Entity.SKILL_GROUP)
	_expect(idris.shifted and idris.view.body.shifted()
			and idris.life == hurt + maxi(roundi(float(idris.vitals().life) * 0.1), 1),
			"Shift changes a Druid into their beast, restoring a tenth of their Life: %d to %d"
			% [hurt, idris.life])
	_expect(beast.size() == 3 and beast[0].display_name == "Beast Skill I"
			and beast[1].display_name == "Beast Skill II" and beast[2] == shift
			and idris.menu(Entity.ITEM_GROUP).is_empty() and own.size() == 3 and own[2] == shift,
			"shifted, the beast's two Skills take their class's place, and there is no Item")
	_expect(idris.score(Attributes.Kind.PSYCHE) == idris.score(Attributes.Kind.STRENGTH)
			and share == Entity.BARRIER_SHARE
			and idris.barrier_share() == minf(share * idris.shape().guard_scale, 1.0)
			and idris.states() == PackedStringArray(["Shifted"]),
			"Strength stands in for Psyche and a barrier takes half again as much off a blow: "
			+ "%.2f to %.2f" % [share, idris.barrier_share()])
	var saved: EntityState = idris.state()
	idris.set_shifted(false)
	idris.restore(saved)
	_expect(idris.shifted, "the planner's play-out puts the shape back")
	_refill()
	_do(idris, shift, null)
	_expect(not idris.shifted and not idris.view.body.shifted()
			and idris.menu(Entity.SKILL_GROUP) == own
			and idris.menu(Entity.ITEM_GROUP).size() == 1, "and Shift again changes them back")
	idris.adorn(BLAZE, 0, 2)
	_refill()
	_do(idris, shift, null, true)
	_expect(idris.shifted and not idris.wears(BLAZE),
			"empowered, it throws off every harmful Condition as well")
	idris.character.archetypes.assign([load(ARCHETYPE % "druid") as Archetype,
			load(ARCHETYPE % "knight") as Archetype])
	idris.rebuild()
	_refill()
	var steed: int = idris.mount_life
	_do(idris, _action(idris, "Shift"), null)
	var borne: int = idris.life
	idris.wound(3)
	_expect(idris.shifted and idris.mounted and not idris.astride() and idris.buffer() == 0
			and idris.life == borne - 3 and idris.mount_life == steed
			and not idris.view.body.riding() and idris.view.body.shifted(),
			"a Druid who is a Knight too gets down to take their shape: the mount waits, and "
			+ "takes no blow meanwhile: %s" % idris.states())
	_refill()
	_do(idris, _action(idris, "Shift"), null)
	_expect(idris.astride() and idris.view.body.riding() and not idris.view.body.shifted(),
			"and is back in the saddle in their own shape")
	idris.character.archetypes.assign(paths)
	idris.rebuild()
	_expect(not idris.shifted and idris.shape() == null and not idris.view.body.shifted(),
			"and one who is no longer a Druid has no shape to take")
	_reset()
	pass

# The first foe still standing whose name begins so.
func _standing(called: String) -> Entity:
	for unit: Entity in _battle.side(Entity.Team.FOE):
		if unit.alive() and unit.title().begins_with(called):
			return unit
	return null

# The battle scene's own party with the classes the sums here were worked out on (Aeron a
# Warrior, Elinor a Rogue, Idris a Cleric), so the rules are what is checked and not the roster,
# whose classes Roberto is changing (Idris is a Rogue and a Bard now).
func _as_worked_out(party: Array[Character]) -> Array[Character]:
	var found: Array[Character] = []
	for one: Character in party:
		var copy: Character = one.copied()
		if WORKED_OUT.has(copy.id):
			copy.vocation = load(VOCATION % WORKED_OUT[copy.id]) as Vocation
		found.append(copy)
	return found

# One unit's action by display name.
func _action(unit: Entity, called: String) -> Action:
	for action: Action in unit.all_actions():
		if action.display_name == called:
			return action
	return null

# The damage an action's first blow would deal.
func _damage(actor: Entity, action: Action, mark: Entity) -> int:
	var made: Outcome = action.outcome(Order.on(actor, action, mark), _battle)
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
