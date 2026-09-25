extends Node

var _fails: int = 0

# Runs the levelling, scar and permadeath checks.
func _ready() -> void:
	await _frames(2)
	_check_levels()
	_check_scars()
	await _check_banish()
	print("LEVELS done fails=%d" % _fails)
	get_tree().quit()
	pass

# That experience buys levels at the authored rate and that owed levels are tracked.
func _check_levels() -> void:
	var run: SaveData = GameState.new_run()
	_expect(run.party_level() == 1 and run.toward() == 0, "a fresh journey stands at level 1")
	run.experience = 100
	_expect(run.party_level() == 2, "100 experience is level 2")
	run.experience = 299
	_expect(run.party_level() == 2 and run.toward() == 199,
			"and 300 is level 3: %d" % run.party_level())
	run.experience = 300
	_expect(run.party_level() == 3, "300 experience is level 3")
	run.experience = 999999
	_expect(run.party_level() == Character.LEVEL_CAP, "the cap holds at 10")
	run.experience = 300
	var trev: Character = run.member(&"trevelyan")
	_expect(run.pending(trev) == 2, "Trevelyan owes two levels")
	var picks: Array[Trait] = trev.choices()
	_expect(picks.size() == 2, "a level offers two traits")
	var before: int = trev.vitals().life
	trev.level_up(picks[0], null)
	_expect(trev.level == 2 and trev.traits.size() == 1, "taking one advances him")
	_expect(trev.vitals().life > before, "and Life grows: %d -> %d" % [before, trev.vitals().life])
	_expect(run.pending(trev) == 1, "one level still owed")
	trev.level_up(trev.choices()[0], null)
	_expect(run.pending(trev) == 0, "then he is up to date")
	run.experience = 1000
	while run.pending(trev) > 0:
		var path: Archetype = null
		if trev.level + 1 == SaveData.SECOND_PATH:
			path = load("res://characters/archetypes/knight.tres") as Archetype
		trev.level_up(trev.choices()[0] if not trev.choices().is_empty() else null, path)
	_expect(trev.archetypes.size() == 2, "level 5 grants a second archetype")
	var names: PackedStringArray = []
	for deed: Action in trev.deeds():
		names.append(deed.display_name)
	_expect(names.has("Stance") and names.has("Mark"), "and its kit comes with it")
	trev.reborn()
	_expect(trev.traits.is_empty() and trev.archetypes.size() == 1 and trev.level == 1,
			"a Tonic of Rebirth unmakes the build")
	pass

# That falls leave scars, and that the third one dooms a companion.
func _check_scars() -> void:
	var run: SaveData = GameState.new_run()
	var evan: Character = run.member(&"evan")
	var result: BattleResult = BattleResult.new()
	result.fell.append(evan)
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = 4
	var battle_request: BattleRequest = BattleRequest.against(
			load("res://world/library/husks.tres") as Encounter,
			&"probe", 1)
	for index: int in range(3):
		run.apply_result(result, battle_request, rolls)
	_expect(evan.scars.size() == 3 and evan.doomed(), "three falls, three scars")
	_expect(run.roster.has(evan), "still with the party")
	run.apply_result(result, battle_request, rolls)
	_expect(not run.roster.has(evan), "the fourth fall is permanent")
	_expect(not result.lost_forever.is_empty(), "and the result says who was lost")
	var spared: SaveData = GameState.new_run()
	spared.difficulty = SaveData.Difficulty.DAWN
	var other: Character = spared.member(&"evan")
	var kept: BattleResult = BattleResult.new()
	kept.fell.append(other)
	for index: int in range(5):
		spared.apply_result(kept, battle_request, rolls)
	_expect(spared.roster.has(other) and other.scars.size() == 3,
			"on Dawn, nobody is lost")
	var harsh: SaveData = GameState.new_run()
	harsh.difficulty = SaveData.Difficulty.DUSK
	var owen: Character = harsh.member(&"evan")
	var sharp: BattleResult = BattleResult.new()
	sharp.fell.append(owen)
	harsh.apply_result(sharp, battle_request, rolls)
	_expect(not harsh.roster.has(owen) and sharp.lost_forever.has(owen),
			"on Dusk, a companion who falls is dead at once")
	var shaken: Character = harsh.member(&"sharona")
	var mind: BattleResult = BattleResult.new()
	mind.broken.append(shaken)
	harsh.apply_result(mind, battle_request, rolls)
	_expect(harsh.roster.has(shaken) and shaken.scars.size() == 1,
			"a broken mind still only scars")
	var dreamer: Character = harsh.leader()
	var last: BattleResult = BattleResult.new()
	last.fell.append(dreamer)
	for index: int in range(3):
		harsh.apply_result(last, battle_request, rolls)
	_expect(dreamer.scars.size() == 3 and not harsh.is_over, "the Dreamer scars three times on Dusk")
	var end: BattleResult = BattleResult.new()
	end.fell.append(dreamer)
	end.banished = true
	harsh.apply_result(end, battle_request, rolls)
	_expect(end.perished and not end.banished and harsh.is_over and not harsh.in_world,
			"the fourth fall on Dusk is the end of the journey")
	_expect(SaveManager.save(3, harsh) and SaveManager.load_slot(3).is_over
			and SaveManager.load_slot(3).difficulty == SaveData.Difficulty.DUSK,
			"the broken journey saves as broken")
	_expect(not GameState.load_slot(3), "and can never be loaded again")
	SaveManager.delete(3)
	pass

# That the three difficulties each do what they promise on a fourth fall.
func _check_banish() -> void:
	var run: SaveData = GameState.new_run()
	GameState.start_run(run)
	var dreamer: Character = run.leader()
	for index: int in range(3):
		dreamer.take_scar(Scar.taken("Probe scar", Attributes.Kind.STRENGTH))
	_expect(dreamer.immortal() and dreamer.doomed(), "the Dreamer stands at three scars")
	var battle: Battle = load("res://battle/battle.tscn").instantiate() as Battle
	GameState.battle_request = BattleRequest.against(
			load("res://world/library/husks.tres") as Encounter, &"probe", 1)
	get_tree().root.add_child(battle)
	await _frames(4)
	var hero: Entity = null
	for one: Entity in battle.units():
		if one.character == dreamer:
			hero = one
	_expect(hero != null, "the Dreamer marches")
	var doom: Outcome = Outcome.natural()
	doom.blows.append(Hit.upon(hero, null, 999))
	battle.runner.push(doom)
	battle.runner.resolve_all()
	await _frames(2)
	_expect(battle.banished and battle.verdict() == 0, "his fourth fall ends the battle")
	battle.finish()
	_expect(GameState.result.banished, "the result carries it home")
	_expect(dreamer.scars.size() == 3, "and he takes no fourth scar")
	_expect(run.roster.has(dreamer), "the Dreamer is never lost")
	get_tree().root.remove_child(battle)
	battle.queue_free()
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
