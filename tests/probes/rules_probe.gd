extends Node

# The rules under every fight: Tests and Contests with natural 20s and 1s, the element reaction
# table, what each element's stacks do on a unit, the ability maths, Conditions, and every
# outcome staying a prediction until the runner applies it.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const STUNNED: Condition = preload("res://characters/conditions/stunned.tres")
const MARKED: Condition = preload("res://characters/conditions/marked.tres")
const DREAD: Condition = preload("res://characters/conditions/dread.tres")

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
	_check_checks()
	_check_brews()
	_check_stacks()
	_check_upkeep()
	_check_abilities()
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
	_expect(whole.life == 36 and whole.energy == 4 and whole.power == 4 and whole.essence == 3,
			"Life 20 + (10 + Str) x level, pools 3 + half their attribute: %d %d %d %d"
			% [whole.life, whole.energy, whole.power, whole.essence])
	var order: Array[Entity] = TurnCycle.ordered(_battle.units())
	var names: PackedStringArray = []
	for one: Entity in order:
		names.append(one.title())
	_expect(order[0].title() == "Elinor" and order.back().title() == "Wanderer",
			"initiative by Dexterity: %s" % ", ".join(names))
	pass

# That a Test is a d20 and the skill against a difficulty, a natural 20 always passes and a
# natural 1 always fails, the edges reshape it, and seeded rolls land on the printed odds.
func _check_checks() -> void:
	var trev: Entity = _find(&"idris")
	var husk: Entity = _foe("Husk")
	var even: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 12)
	_expect(trev.skill(Skills.Kind.WISDOM) == 1 and is_equal_approx(even.chance(), 0.5),
			"d20 + 1 against 12 is an even chance: %.3f" % even.chance())
	var high: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 12, SkillCheck.Edge.ADVANTAGE)
	_expect(is_equal_approx(high.chance(), 0.75), "advantage turns it to 75%%: %.3f"
			% high.chance())
	var low: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 12,
			SkillCheck.Edge.DISADVANTAGE)
	_expect(is_equal_approx(low.chance(), 0.25), "disadvantage to 25%%: %.3f" % low.chance())
	var hopeless: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 40)
	_expect(is_equal_approx(hopeless.chance(), 0.05), "a natural 20 always passes: %.3f"
			% hopeless.chance())
	var certain: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 2)
	_expect(is_equal_approx(certain.chance(), 0.95), "a natural 1 always fails: %.3f"
			% certain.chance())
	for one: SkillCheck in [even, high, low, hopeless, certain]:
		var seen: float = _empirical(one, 20000)
		_expect(absf(seen - one.chance()) < 0.015, "%s rolls %.3f against a printed %.3f"
				% [one.line(), seen, one.chance()])
	_expect(not even.line().contains("12"), "the preview never shows the difficulty: %s"
			% even.line())
	var duel: SkillCheck = SkillCheck.contest(trev, Skills.Kind.PERFORMANCE, husk,
			Skills.Kind.VOLITION)
	var seen_duel: float = _empirical(duel, 20000)
	_expect(absf(seen_duel - duel.chance()) < 0.015, "a contest rolls what it prints: %.3f %.3f"
			% [duel.chance(), seen_duel])
	var mirror: SkillCheck = SkillCheck.contest(trev, Skills.Kind.FINESSE, trev,
			Skills.Kind.FINESSE)
	_expect(mirror.chance() < 0.5, "ties go to the defender: %.3f" % mirror.chance())
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	var fumbles: int = 0
	var crits: int = 0
	for index: int in range(2000):
		certain.roll(rolls)
		fumbles += 1 if certain.fumbled and not certain.passed else 0
		crits += 1 if certain.critical and certain.verdict() == "CRITICAL SUCCESS" else 0
	_expect(fumbles > 60 and crits > 60, "natural 1s fail and 20s read as criticals: %d %d"
			% [fumbles, crits])
	pass

# That the reaction table does what GAME.md says: opposites cancel, three pairs double, three
# pairs burst on what is already there.
func _check_brews() -> void:
	var table: ElementReactions = _battle.reactions
	var cancel: ElementBrew = table.brew(_stacks({&"air": 3}), &"earth", 2)
	_expect(cancel.changes.get(&"air", 0) == -2 and not cancel.changes.has(&"earth"),
			"Earth and Air cancel one for one: %s" % cancel.changes)
	var burn: ElementBrew = table.brew(_stacks({&"bramble": 1}), &"fire", 2)
	_expect(burn.changes.get(&"fire", 0) == 4 and burn.notes.has("Burn"),
			"Fire on Bramble doubles (Burn): %s" % burn.changes)
	var charge: ElementBrew = table.brew(_stacks({&"water": 2}), &"bolt", 1)
	_expect(charge.changes.get(&"bolt", 0) == 2 and charge.notes.has("Charge"),
			"Bolt on Water doubles (Charge): %s" % charge.changes)
	var scourge: ElementBrew = table.brew(_stacks({&"blood": 1}), &"poison", 1)
	_expect(scourge.changes.get(&"poison", 0) == 2, "Poison on Blood doubles (Scourge)")
	var reverse: ElementBrew = table.brew(_stacks({&"fire": 1}), &"bramble", 1)
	_expect(reverse.changes.get(&"bramble", 0) == 1, "Bramble on Fire does not double")
	var bloom: ElementBrew = table.brew(_stacks({&"bramble": 2}), &"earth", 1)
	_expect(bloom.burst == 6 and bloom.changes.get(&"bramble", 0) == -2
			and bloom.changes.get(&"earth", 0) == 1 and bloom.notes.has("Bloom"),
			"Earth on Bramble bursts for both stacks and takes the Bramble (Bloom): %d %s"
			% [bloom.burst, bloom.changes])
	var plasma: ElementBrew = table.brew(_stacks({&"water": 1, &"bolt": 2}), &"fire", 3)
	_expect(plasma.changes.get(&"water", 0) == -1 and plasma.burst == 8
			and plasma.changes.get(&"bolt", 0) == -2 and plasma.changes.get(&"fire", 0) == 2,
			"Fire cancelled by Water, then bursting on Bolt (Plasma): %d %s"
			% [plasma.burst, plasma.changes])
	var miasma: ElementBrew = table.brew(_stacks({&"dark": 1}), &"poison", 1)
	_expect(miasma.burst == 4 and miasma.notes.has("Miasma"), "Poison on Dark (Miasma): %d"
			% miasma.burst)
	pass

# That each element's stacks do what GAME.md says while a unit carries them.
func _check_stacks() -> void:
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	var attack: Action = aeron.deeds()[0]
	_expect(attack is Ability and (attack as Ability).basic and attack.cost == 1,
			"a Character's first deed is the one-Energy Attack")
	var plain: int = _damage(aeron, attack, husk)
	_expect(plain == 4, "Attack: 1 + a quarter of Strength 6, and the Warrior's +1: %d" % plain)
	aeron.add_stacks(&"earth", 2)
	aeron.renew()
	_expect(aeron.energy == 2, "Earth takes Energy from the start of the turn: %d" % aeron.energy)
	aeron.stacks.clear()
	aeron.add_stacks(&"air", 1)
	aeron.renew()
	_expect(aeron.energy == 5, "Air adds Energy to it: %d" % aeron.energy)
	aeron.stacks.clear()
	var mage: Entity = _find(&"dreamer")
	var spell: Action = _deed(mage, "Divergence")
	mage.add_stacks(&"water", 1)
	_expect(spell.price(mage) == 1, "Water takes Power off every Spell: %d" % spell.price(mage))
	mage.stacks.clear()
	aeron.add_stacks(&"fire", 3)
	var burnt: Outcome = attack.outcome(Order.on(aeron, attack, husk), _battle)
	var self_burn: bool = false
	for flow: PoolChange in burnt.flows:
		self_burn = self_burn or (flow.unit == aeron and flow.amount == -3)
	_expect(self_burn, "Fire burns the bearer for using anything")
	aeron.stacks.clear()
	husk.add_stacks(&"bolt", 2)
	_expect(_damage(aeron, attack, husk) == 6, "Bolt adds to every blow on the bearer")
	husk.stacks.clear()
	aeron.add_stacks(&"poison", 2)
	_expect(_damage(aeron, attack, husk) == 2, "Poison takes from every blow the bearer deals")
	aeron.stacks.clear()
	aeron.add_stacks(&"bramble", 1)
	aeron.energy = 4
	var denied: Outcome = attack.outcome(Order.on(aeron, attack, husk), _battle)
	_expect(denied.entangled and denied.blows.is_empty(), "Bramble denies the deed")
	var whole: int = husk.life
	_battle.runner.push(denied)
	_battle.runner.resolve_all()
	_expect(aeron.stack(&"bramble") == 0 and husk.life == whole and aeron.energy == 3,
			"and is spent on it, the Energy paid and nothing done")
	pass

# That Blood, Dark and Light act at the top of the bearer's turn, and stacks wear down.
func _check_upkeep() -> void:
	var aeron: Entity = _find(&"aeron")
	var husk: Entity = _foe("Husk")
	aeron.wound(10)
	husk.add_stacks(&"blood", 2, aeron)
	husk.add_stacks(&"bramble", 1)
	var before: Vector2i = Vector2i(husk.life, aeron.life)
	_open(husk)
	_expect(husk.life == before.x - 2 and aeron.life == before.y + 2,
			"Blood drains the bearer to whoever bled it: %d %d" % [husk.life, aeron.life])
	_expect(husk.stack(&"blood") == 1 and husk.stack(&"bramble") == 1,
			"stacks wear down a turn, Bramble only when spent")
	husk.stacks.clear()
	var mage: Entity = _find(&"dreamer")
	mage.add_stacks(&"dark", 1)
	var essence: int = mage.essence
	_open(mage)
	_expect(mage.essence == essence - 1, "Dark saps Essence")
	var trev: Entity = _find(&"idris")
	trev.wound(6)
	trev.add_stacks(&"light", 2)
	var life: int = trev.life
	_open(trev)
	_expect(trev.life == life + 2, "Light heals")
	aeron.flow(Vitals.Pool.LIFE, 99)
	trev.flow(Vitals.Pool.LIFE, 99)
	for one: Entity in _battle.units():
		one.stacks.clear()
	pass

# That abilities strike, mend, cleanse and gate their secondary effects as authored.
func _check_abilities() -> void:
	var husk: Entity = _foe("Husk")
	var mage: Entity = _find(&"dreamer")
	var aeron: Entity = _find(&"aeron")
	var dawn: Action = _deed(mage, "Dawn")
	aeron.wound(12)
	var mended: Outcome = dawn.outcome(Order.on(mage, dawn, aeron), _battle)
	_expect(mended.flows.size() == 1 and mended.flows[0].amount == 4
			and mended.doses.size() == 1 and mended.doses[0].key == &"light",
			"Dawn heals 2 and half of Psyche 3, and lays Light: %s" % mended.lines())
	aeron.flow(Vitals.Pool.LIFE, 99)
	var elinor: Entity = _find(&"elinor")
	elinor.add_stacks(&"fire", 2)
	elinor.add_stacks(&"air", 1)
	var adapt: Action = _deed(elinor, "Adapt")
	_battle.runner.push(adapt.outcome(Order.on(elinor, adapt, elinor), _battle))
	_battle.runner.resolve_all()
	_expect(elinor.stack(&"fire") == 0 and elinor.stack(&"air") == 1,
			"Adapt cleanses what harms and keeps what helps")
	elinor.stacks.clear()
	elinor.renew()
	var mark: Action = _deed(elinor, "Mark")
	var marked: Outcome = mark.outcome(Order.on(elinor, mark, husk), _battle)
	_battle.runner.push(marked)
	_battle.runner.resolve_all()
	_expect(husk.wears(MARKED) and husk.frailty() == 1.25, "Mark lands: blows land a quarter "
			+ "harder")
	husk.lift(MARKED)
	var trev: Entity = _find(&"idris")
	var mock: Action = _deed(trev, "Mockery")
	var gated: Outcome = mock.outcome(Order.on(trev, mock, husk), _battle)
	_expect(gated.blows.size() == 1 and gated.blows[0].amount == 7 and gated.gates.size() == 1,
			"Mockery strikes for 4 and half of Psyche 5, its Dread behind a check: %s"
			% gated.lines())
	var odds: float = gated.gates[0].chance()
	_expect(is_equal_approx(odds, 0.65), "the Husk tests Volition 1 against 10 and Psyche 5,"
			+ " failing 65%%: %.3f" % odds)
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

# That asking what any deed would do, of any unit at any target, changes nothing.
func _check_pure() -> void:
	var before: String = _snapshot()
	var asked: int = 0
	for unit: Entity in _battle.units():
		unit.energy = 99
		unit.power = 99
		unit.essence = 99
	before = _snapshot()
	for unit: Entity in _battle.units():
		for deed: Action in unit.deeds():
			for order: Order in deed.targets(unit, _battle):
				deed.outcome(order, _battle)
				asked += 1
	_expect(_snapshot() == before, "%d outcomes asked for, nothing changed" % asked)
	_expect(asked > 60, "every unit had orders to ask about")
	pass

# -------------------------------------------------------------------------------------------------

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

# A typed stack table from a plain one.
func _stacks(raw: Dictionary) -> Dictionary[StringName, int]:
	var made: Dictionary[StringName, int] = {}
	for key: Variant in raw:
		made[StringName(key)] = int(raw[key])
	return made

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
		bits.append("%s %d %d %d %d %s %d %s" % [unit.name, unit.life, unit.energy, unit.power,
				unit.essence, unit.stacks, unit.worn().size(), unit.held])
	return "|".join(bits)

# The share of seeded rolls a check passes.
func _empirical(one: SkillCheck, count: int) -> float:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = 77
	var wins: int = 0
	for index: int in range(count):
		if one.roll(rolls):
			wins += 1
	return float(wins) / float(count)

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
