extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const IDS: Array[String] = ["dreamer", "trevelyan", "sharona", "evan", "adam", "gwendolyn",
		"leonie", "owen", "morgan", "bellanor", "astraros", "rya", "olga", "wallace", "mistra",
		"alpachol", "erina"]

var _fails: int = 0

# Runs the roster, sheet, save-format and omen checks.
func _ready() -> void:
	await _frames(2)
	_check_files("res://")
	_check_sheets()
	_check_origin()
	await _check_order()
	_check_save()
	_check_omen()
	print("SHEET done fails=%d" % _fails)
	get_tree().quit()
	pass

# That every authored resource in a folder loads and names a script.
func _check_files(dir: String) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with("."):
			_check_files(dir.path_join(sub))
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".gd") or file.ends_with(".tres") or file.ends_with(".tscn"):
			if file == "sheet_probe.gd":
				continue
			var made: Resource = load(dir.path_join(file))
			if made == null:
				_expect(false, "loads " + dir.path_join(file))
	pass

# One Character flattened to a line, for readable failure messages.
func _line(one: Character) -> String:
	var whole: Vitals = one.vitals()
	return "%s [%s] %s  L%d E%d P%d S%d I%d" % [one.display_name, one.calling(),
			one.attributes().line(), whole.life, whole.energy, whole.power, whole.essence,
			whole.initiative]

# That every roster Character derives a full, sane sheet.
func _check_sheets() -> void:
	var lowest: int = 99
	for key: String in IDS:
		var one: Character = Character.template(StringName(key))
		_expect(one != null, "template " + key)
		if one == null:
			continue
		print(_line(one))
		var score: Attributes = one.attributes()
		lowest = mini(lowest, mini(mini(score.strength, score.dexterity),
				mini(score.intellect, score.psyche)))
	_expect(lowest >= 1, "every attribute on the roster is at least 1 (lowest %d)" % lowest)
	var evan: Character = Character.template(&"evan").copied()
	_expect(_line(evan).ends_with("STR 6  DEX 2  INT 1  PSY 1  L36 E4 P3 S3 I2"),
			"Evan the Barbarian derives by hand")
	var trev: Character = Character.template(&"trevelyan").copied()
	_expect(_line(trev).ends_with("STR 1  DEX 5  INT 2  PSY 2  L31 E5 P4 S4 I5"),
			"Trevelyan the Hunter derives by hand")
	_expect(trev.skill(Skills.Kind.FINESSE) == 5 and trev.skill(Skills.Kind.VOLITION) == 2,
			"skills read their attribute")
	_expect(trev.farsighted(), "the Hunter is farsighted")
	evan.level = 3
	_expect(evan.vitals().life == 68, "life scales by level: %d" % evan.vitals().life)
	evan.take_scar(Scar.taken("Test", Attributes.Kind.STRENGTH))
	_expect(evan.vitals().life == 65 and evan.attributes().strength == 5,
			"a strength scar lowers strength and life")
	_expect(Character.template(&"evan").scars.is_empty(), "the template stays untouched")
	var deeds: PackedStringArray = []
	for deed: Action in Character.template(&"trevelyan").deeds():
		deeds.append(deed.display_name)
	print("trevelyan deeds ", deeds)
	_expect(deeds.has("Light Bow") and deeds.has("Mark") and not deeds.has("Hide"),
			"deeds gather base and archetype actions")
	var tree: TraitTree = Character.template(&"gwendolyn").tree
	_expect(tree != null and tree.at(2).size() == 2 and tree.at(10).size() == 2,
			"the placeholder tree offers two traits a level")
	pass

# That a Dreamer built on the new-game page comes out whole.
func _check_origin() -> void:
	var kinds: Array[Vocation] = GameState.vocations()
	_expect(kinds.size() == 4, "four vocations")
	var total: int = 0
	for kind: Vocation in kinds:
		var paths: Array[Archetype] = GameState.archetypes(kind)
		total += paths.size()
		_expect(paths.size() == 4, "%s has four archetypes" % kind.display_name)
	_expect(total == 16, "sixteen archetypes")
	var rogue: Vocation = kinds[1]
	var thief: Archetype = GameState.archetypes(rogue)[0]
	var face: Texture2D = load(
			"res://assets/textures/portraits/player_male_portrait.png") as Texture2D
	var made: Character = Character.dreamer("Aster", rogue, thief, face, Character.Gender.FEMALE,
			GameState.dreamer())
	print(_line(made))
	_expect(made.immortal() and made.cognomen == "Vanquisher of the Night",
			"the Dreamer is immortal and titled")
	_expect(made.attributes().dexterity == 6 and made.vitals().energy == 6,
			"a Rogue Thief Dreamer has DEX 6 and 6 energy")
	pass

# That the roster orders the marching party first.
func _check_order() -> void:
	GameState.save_data = null
	GameState.battle_request = null
	var battle: Battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(battle)
	await _frames(4)
	var names: PackedStringArray = []
	for unit: Entity in TurnCycle.ordered(battle.units()):
		names.append("%s:%d" % [unit.title(), unit.initiative])
	print("order ", names)
	_expect(names[0].begins_with("Trevelyan"), "the most dextrous acts first")
	var mage: Entity = null
	for unit: Entity in battle.side(Entity.Team.ALLY):
		if unit.character.id == &"dreamer":
			mage = unit
	_expect(mage != null and mage.power == 6 and mage.energy == 3 and mage.life == 31,
			"the unit reads life, energy and power from the sheet")
	var bolt: Action = null
	for deed: Action in mage.deeds():
		if deed.spell:
			bolt = deed
	_expect(bolt != null and not bolt.targets(mage, battle).is_empty(), "the Mage can cast")
	if bolt != null:
		mage.spend(bolt.price(mage), true)
		_expect(mage.power == 4 and mage.energy == 3, "a spell spends power, not energy")
	get_tree().root.remove_child(battle)
	battle.queue_free()
	await _frames(2)
	pass

# That saves round-trip, and that every older version migrates up the ladder.
func _check_save() -> void:
	GameState.start_run(GameState.new_run())
	var run: SaveData = GameState.save_data
	var face: Texture2D = load(
			"res://assets/textures/portraits/player_male_portrait.png") as Texture2D
	var kinds: Array[Vocation] = GameState.vocations()
	var oracle: Archetype = GameState.archetypes(kinds[3])[3]
	run.lead(Character.dreamer("Aster", kinds[3], oracle, face, Character.Gender.MALE,
			GameState.dreamer()))
	run.day = 4
	run.experience = 120
	var gwen: Character = run.member(&"sharona")
	gwen.level = 2
	gwen.hurt = 5
	gwen.strain = 2
	gwen.take_scar(Scar.taken("Battle wound", Attributes.Kind.DEXTERITY))
	gwen.traits.append(gwen.tree.at(2)[1])
	run.leader().take_scar(Scar.taken("Broken mind", Attributes.Kind.PSYCHE))
	run.enlist(run.member(&"evan"), false)
	var before: String = _sketch(run)
	GameState.slot = 3
	_expect(GameState.save(), "stored to slot 3")
	GameState.save_data = null
	_expect(GameState.load_slot(3), "recalled from slot 3")
	var back: SaveData = GameState.save_data
	print("before ", before)
	print("after  ", _sketch(back))
	_expect(_sketch(back) == before, "the journey round-trips")
	_expect(back.leader().portrait == face and back.leader().archetype() == oracle,
			"the Dreamer's face and archetype relink")
	_expect(back.leader().gender == Character.Gender.MALE, "and the Dreamer stays a man")
	_expect(back.member(&"sharona").portrait != null, "companions relink their template")
	_write_save(2, {"version": 2, "day": 3, "fragments": 40, "tower": 2,
			"roster": [{"id": "trevelyan", "party": true, "level": 3}]})
	var carried: SaveData = SaveManager.load_slot(2)
	_expect(carried != null and carried.day == 3 and carried.tower_level == 2,
			"a v2 save is carried forward, not refused")
	_expect(carried != null and carried.inventory.currency == 40,
			"its fragments come across as Sora: %d" % (carried.inventory.currency
			if carried != null else -1))
	_expect(carried != null and carried.roster.size() == 1 and carried.roster[0].level == 3
			and not carried.roster[0].armaments.is_empty(),
			"and its roster keeps the gear the old format never stored")
	_write_save(2, {"version": 4, "day": 6, "tower": 1,
			"inventory": [{"path": "res://articles/library/life_potion.tres", "tier": 1,
			"count": 2}],
			"roster": [{"id": "trevelyan", "party": true, "level": 2,
			"armaments": [{"path": "res://articles/library/light_blade.tres", "tier": 1,
			"count": 1}]}]})
	var moved: SaveData = SaveManager.load_slot(2)
	_expect(moved != null and moved.day == 6, "a v4 save from before the move still reads")
	_expect(moved != null and moved.inventory.items.size() == 1
			and moved.inventory.items[0].article.resource_path.begins_with("res://items/"),
			"and its stored article paths are carried to where the files now live")
	_expect(moved != null and not moved.roster.is_empty()
			and not moved.roster[0].armaments.is_empty()
			and moved.roster[0].armaments[0].article != null,
			"including the gear each character was carrying")
	_write_save(2, {"version": 5, "day": 2, "tower": 1,
			"roster": [{"id": "dreamer", "party": true, "level": 1, "name": "Aster",
			"face": "res://assets/textures/portraits/player_female_portrait.png",
			"race": "res://characters/races/dreamer.tres", "vocation": ""}]})
	var born: SaveData = SaveManager.load_slot(2)
	_expect(born != null and not born.roster.is_empty()
			and born.roster[0].gender == Character.Gender.FEMALE,
			"a v5 Dreamer takes the gender of the face picked for her")
	_write_save(2, {"version": 1, "day": 1, "roster": []})
	_expect(SaveManager.load_slot(2) == null, "a v1 save is older than the ladder reaches")
	_write_save(2, {"version": SaveManager.VERSION + 1, "day": 1, "roster": []})
	_expect(SaveManager.load_slot(2) == null, "a save from a later version is refused")
	SaveManager.delete(2)
	SaveManager.delete(3)
	pass

# Writes a raw dictionary straight to a slot, to plant an old-format save.
func _write_save(slot: int, raw: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(SaveManager.FOLDER)
	var file: FileAccess = FileAccess.open("user://saves/slot%d.json" % slot, FileAccess.WRITE)
	file.store_string(JSON.stringify(raw))
	file.close()
	pass

# That the day's omen is drawn by weight and applies what it says.
func _check_omen() -> void:
	var run: SaveData = GameState.new_run()
	var omen: DailyEvent = load("res://world/tower/omens/stranger.tres") as DailyEvent
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = 7
	for index: int in range(16):
		omen.befall(run, rolls)
	_expect(run.roster.size() == 17, "all thirteen strangers join, once each: %d" % run.roster.size())
	var joined: Character = run.roster[4]
	_expect(not joined.in_party and joined != Character.template(joined.id),
			"a stranger joins as a copy, at the tower")
	pass

# A run flattened to one string, so two runs can be compared for equality.
func _sketch(run: SaveData) -> String:
	var bits: PackedStringArray = ["d%d x%d" % [run.day, run.experience]]
	for one: Character in run.roster:
		var marks: PackedStringArray = []
		for scar: Scar in one.scars:
			marks.append(scar.line())
		var picks: PackedStringArray = []
		for pick: Trait in one.traits:
			picks.append(pick.key)
		bits.append("%s/%s/%s/%d/%d/%d/%d/%s/%s" % [one.display_name, one.calling(),
				one.in_party, one.level, one.hurt, one.spent, one.strain, ",".join(marks),
				",".join(picks)])
	return " ".join(bits)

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
