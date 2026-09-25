extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const BURNING: Condition = preload("res://characters/conditions/burning.tres")
const STUNNED: Condition = preload("res://characters/conditions/stunned.tres")
const HIDDEN: Condition = preload("res://characters/conditions/hidden.tres")
const FIRE: Hazard = preload("res://battle/hazards/burning.tres")

var _fails: int = 0
var _battle: Battle = null

# Stages a battle and runs every skill-check and condition check in this probe.
func _ready() -> void:
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(_battle)
	await _frames(4)
	_check_odds()
	_check_ticks()
	_check_skips()
	_check_shaken()
	_check_hide()
	_check_fall()
	_check_shove()
	_check_weather()
	print("CHECKS done fails=%d" % _fails)
	get_tree().quit()
	pass

# The ally with that id on the staged field.
func _find(id: StringName) -> Entity:
	for unit: Entity in _battle.units():
		if unit.character != null and unit.character.id == id:
			return unit
	return null

# The foe of that name on the staged field.
func _foe(called: String) -> Entity:
	for unit: Entity in _battle.units():
		if unit.nightmare != null and unit.nightmare.display_name == called:
			return unit
	return null

# Rolls a check many times and returns how often it passed, to test the computed odds.
func _empirical(one: SkillCheck, times: int) -> float:
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = 99
	var wins: int = 0
	for index: int in range(times):
		if one.roll(rolls):
			wins += 1
	return float(wins) / float(times)

# That the odds a check reports match what rolling it thousands of times actually gives.
func _check_odds() -> void:
	var trev: Entity = _find(&"trevelyan")
	var wraith: Entity = _foe("Wraith")
	var even: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 13)
	_expect(trev.skill(Skills.Kind.WISDOM) == 2 and is_equal_approx(even.chance(), 0.5),
			"d20 + 2 against 13 is an even chance: %.3f" % even.chance())
	var high: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 13, SkillCheck.Edge.ADVANTAGE)
	_expect(is_equal_approx(high.chance(), 0.75), "advantage turns it to 75%%: %.3f" % high.chance())
	var low: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 13, SkillCheck.Edge.DISADVANTAGE)
	_expect(is_equal_approx(low.chance(), 0.25), "disadvantage to 25%%: %.3f" % low.chance())
	var hopeless: SkillCheck = SkillCheck.test(trev, Skills.Kind.WISDOM, 40)
	_expect(is_equal_approx(hopeless.chance(), 0.05), "a natural 20 always passes: %.3f" %
			hopeless.chance())
	for one: SkillCheck in [even, high, low, hopeless]:
		var seen: float = _empirical(one, 20000)
		_expect(absf(seen - one.chance()) < 0.015, "%s rolls %.3f against a printed %.3f" %
				[one.line(), seen, one.chance()])
	var sneak: SkillCheck = SkillCheck.contest(trev, Skills.Kind.FINESSE, wraith,
			Skills.Kind.PERCEPTION)
	var seen_contest: float = _empirical(sneak, 20000)
	print("finesse 5 vs perception 3: printed %.3f rolled %.3f" % [sneak.chance(), seen_contest])
	_expect(absf(seen_contest - sneak.chance()) < 0.015, "contests roll what they print")
	var mirror: SkillCheck = SkillCheck.contest(trev, Skills.Kind.FINESSE, trev, Skills.Kind.FINESSE)
	_expect(mirror.chance() < 0.5, "ties go to the defender: %.3f" % mirror.chance())
	var twice: CheckGate = CheckGate.winning([sneak, sneak] as Array[SkillCheck])
	_expect(is_equal_approx(twice.chance(), sneak.chance() * sneak.chance()),
			"a gate of two contests multiplies them")
	var failing: CheckGate = CheckGate.unless(even)
	_expect(is_equal_approx(failing.chance(), 0.5), "an 'unless' gate lands on failure")
	pass

# That conditions count down and expire on the turn they should.
func _check_ticks() -> void:
	var gwen: Entity = _find(&"sharona")
	gwen.adorn(BURNING, BURNING.turns)
	var before: int = gwen.life
	_expect(gwen.guard() == 8, "Sharona wears 8 guard")
	_open(gwen)
	_expect(gwen.life == before - 4, "Burning takes 4 at her turn, past her guard: %d" %
			(before - gwen.life))
	_expect(gwen.wears(BURNING), "one turn of two left")
	_open(gwen)
	_expect(gwen.life == before - 8 and not gwen.wears(BURNING), "then it burns out")
	gwen.adorn(HIDDEN, HIDDEN.turns)
	_open(gwen)
	_open(gwen)
	_expect(gwen.wears(HIDDEN), "a lasting condition does not age")
	gwen.lift(HIDDEN)
	gwen.flow(Vitals.Pool.LIFE, 99)
	_expect(gwen.life == gwen.vitals().life, "restoring stops at the maximum")
	pass

# Opens a unit's turn and says whether they may act.
func _open(unit: Entity) -> bool:
	var acts: bool = _battle.cycle.open_turn(unit)
	_battle.runner.resolve_all()
	_battle.cycle.close_turn()
	return acts

# That a condition which costs a turn actually costs it.
func _check_skips() -> void:
	var evan: Entity = _find(&"evan")
	evan.adorn(STUNNED, STUNNED.turns)
	_expect(not _open(evan), "a stunned unit loses its turn")
	_expect(_open(evan), "and acts the turn after")
	pass

# That running out of essence breaks a companion and unnerves a foe.
func _check_shaken() -> void:
	var mage: Entity = _find(&"dreamer")
	var hurt: Outcome = Outcome.natural()
	hurt.flows.append(PoolChange.drain(mage, Vitals.Pool.ESSENCE, 99))
	_expect(hurt.lines()[0].contains("essence"), "the preview names the pool: %s" % hurt.lines()[0])
	_battle.runner.push(hurt)
	_battle.runner.resolve_all()
	_expect(mage.essence == 0 and mage.skips(), "Essence at 0 leaves the Mage Shaken")
	_expect(not _open(mage), "Shaken loses the next turn")
	_expect(_open(mage), "then passes")
	pass

# That hiding holds, grants its bonuses, and drops when it should.
func _check_hide() -> void:
	var trev: Entity = _find(&"trevelyan")
	_battle.formation.place(trev, _battle.formation.home(Entity.Team.ALLY, BattleArea.Row.FLANK),
			true)
	var hide: Stealth = null
	for one: Rule in trev.rules():
		if one is Stealth:
			hide = one as Stealth
	_expect(hide != null, "every Rogue carries the Hide passive")
	_expect(not trev.deeds().any(func(one: Action) -> bool: return one.display_name == "Hide"),
			"Hide is no longer an action")
	var eyes: Array[Entity] = Stealth.watchers(trev, _battle)
	_expect(eyes.size() == 2, "only the wraiths' spells reach his flank")
	var tries: int = 0
	while not trev.hidden() and tries < 20:
		var made: Outcome = hide.on_turn_start(trev, _battle)
		if tries == 0:
			print("hide preview: ", " / ".join(made.lines()))
			_expect(made.gates.size() == 1 and made.gates[0].checks.size() == 2,
					"one gate of two contests at his turn start")
		_battle.runner.push(made)
		_battle.runner.resolve_all()
		tries += 1
	_expect(trev.hidden(), "Trevelyan slips out of sight (took %d tries)" % tries)
	_expect(hide.on_turn_start(trev, _battle) == null, "already hidden, he does not roll again")
	var wraith: Entity = _foe("Wraith")
	var hex: OffensiveAction = wraith.deeds()[0] as OffensiveAction
	_expect(not hex.can_hit(wraith, trev, _battle), "a hidden unit cannot be singled out")
	var blast: OffensiveAction = OffensiveAction.new()
	blast.harm = 4
	blast.cost = 0
	blast.reach = Action.Reach.SPELL
	blast.whole_area = true
	var sweep: Outcome = blast.resolve(Order.at(wraith, blast, trev.area), _battle)
	_expect(sweep.valid and sweep.blows.size() == 1 and sweep.blows[0].target == trev,
			"an area effect still catches him")
	var bow: Action = trev.deeds()[0]
	var shot: Outcome = bow.outcome(Order.on(trev, bow, _foe("Husk")), _battle)
	_expect(shot.effects.size() == 1 and shot.effects[0].lifted, "attacking gives him away")
	_expect(is_equal_approx(shot.blows[0].chance, 1.0), "and that attack is a certain crit")
	_battle.runner.push(shot)
	_battle.runner.resolve_all()
	_expect(not trev.hidden(), "and he is seen again")
	pass

# That a unit going down is recorded once, and that sparing holds them at one Life.
func _check_fall() -> void:
	var evan: Entity = _find(&"evan")
	var area: BattleArea = evan.area
	var hit: Outcome = Outcome.natural()
	hit.blows.append(Hit.upon(evan, null, 999))
	_battle.runner.push(hit)
	_battle.runner.resolve_all()
	await_frames_sync()
	_expect(not evan.alive() and evan.down, "Evan falls")
	_expect(evan.visible and not _battle.units().has(evan), "he lies Unconscious, out of the fight")
	_expect(not _battle.formation.within(area).has(evan), "and frees his place in the area")
	var husk: Entity = _foe("Husk")
	var kill: Outcome = Outcome.natural()
	kill.flows.append(PoolChange.drain(husk, Vitals.Pool.LIFE, 999))
	_expect(kill.kills().has(husk), "a lethal drain counts as a kill")
	_battle.runner.push(kill)
	_battle.runner.resolve_all()
	_expect(not husk.alive() and husk.down, "a Nightmare dies")
	pass

# Waits a couple of frames, for checks that need the tree to catch up.
func await_frames_sync() -> void:
	pass

# That forced steps land, and that steadfastness refuses them.
func _check_shove() -> void:
	var husk: Entity = _foe("Husk")
	var back: BattleArea = _battle.formation.behind(husk)
	_expect(back != null and back.display_name == "Right Rearguard", "behind a husk is their rear")
	var push: Outcome = Outcome.natural()
	push.steps.append(Step.shove(husk, back))
	_expect(push.lines()[0].contains("driven to"), "the preview reads 'driven to'")
	_battle.runner.push(push)
	_battle.runner.resolve_all()
	_expect(husk.area == back, "the husk is driven back")
	var firm: Condition = Condition.new()
	firm.display_name = "Probe Stance"
	firm.steadfast = true
	firm.turns = 0
	husk.adorn(firm, 0)
	var home: BattleArea = _battle.formation.ahead(husk)
	var pull: Outcome = Outcome.natural()
	pull.steps.append(Step.shove(husk, home))
	_battle.runner.push(pull)
	_battle.runner.resolve_all()
	_expect(husk.area == back, "steadfast holds its ground")
	pass

# That hazards tick, ward, mend and clear as authored.
func _check_weather() -> void:
	var gwen: Entity = _find(&"sharona")
	gwen.area.set_hazard(FIRE, FIRE.rounds)
	var sky: Outcome = _battle.formation.tick_hazards()
	var caught: bool = false
	for charm: ConditionChange in sky.effects:
		caught = caught or (charm.unit == gwen and charm.condition == BURNING)
	_expect(caught, "a burning area sets whoever stands there Burning")
	_battle.runner.push(sky)
	_battle.runner.resolve_all()
	_expect(gwen.wears(BURNING), "and it takes")
	pass

# Waits a number of frames.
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
