extends Node

# The Sheet (GAME.md): every authored file loads, the 24 companions derive their attributes and
# fundamentals by the rules, a Dreamer made on the new-game page is whole, the save round-trips
# the rework's fields (points, ring, class) and carries a version-6 save forward, a torn save file
# is read from its backup, the enums a save stores keep their numbers, and the stranger omen brings
# each companion once.

const IDS: Array[String] = ["aeron", "elinor", "gwendolyn", "idris", "sharona", "illyas",
		"illyana", "belanor", "danteros", "astraros", "pandemonica", "lunarica", "velyar", "mora",
		"vedomar", "jareva", "veyrath", "naeve", "eldryn", "nyrun", "ur", "bren", "dorn", "wyn"]
const RING: Article = preload("res://items/library/ring_of_vigor.tres")

var _fails: int = 0

# Runs the roster, sheet, save-format and omen checks.
func _ready() -> void:
	await _frames(2)
	_check_files("res://")
	_check_sheets()
	_check_origin()
	_check_save()
	_check_migration()
	_check_backup()
	_check_stored_enums()
	_check_translation()
	_check_omen()
	print("SHEET done fails=%d" % _fails)
	get_tree().quit()
	pass

# That every authored resource and scene under a folder loads.
func _check_files(dir: String) -> void:
	for sub: String in DirAccess.get_directories_at(dir):
		if not sub.begins_with(".") and sub != "addons":
			_check_files(dir.path_join(sub))
	for file: String in DirAccess.get_files_at(dir):
		if file.ends_with(".tres") or file.ends_with(".tscn"):
			if load(dir.path_join(file)) == null:
				_expect(false, "loads " + dir.path_join(file))
	pass

# One Character flattened to a line, for readable failure messages.
func _line(one: Character) -> String:
	var whole: Vitals = one.vitals()
	return "%s [%s] %s  L%d G%d P%d S%d I%d" % [one.display_name, one.calling(),
			one.attributes().line(), whole.life, whole.guard, whole.power, whole.essence,
			whole.initiative]

# That the 24 companions are GAME.md's, four to a race and one to a class each, and derive.
func _check_sheets() -> void:
	var races: Dictionary[String, int] = {}
	var calls: Dictionary[String, bool] = {}
	var lowest: int = 99
	for key: String in IDS:
		var one: Character = Character.template(StringName(key))
		_expect(one != null and String(one.id) == key, "template " + key)
		if one == null:
			continue
		print(_line(one))
		races[one.race.display_name] = races.get(one.race.display_name, 0) + 1
		calls["%s %s" % [one.race.display_name, one.vocation.display_name]] = true
		var score: Attributes = one.attributes()
		lowest = mini(lowest, mini(mini(score.strength, score.dexterity),
				mini(score.intellect, score.psyche)))
		_expect(one.archetype().vocation == one.vocation, "%s's archetype is of their class"
				% one.display_name)
	_expect(races.size() == 6 and races.values().max() == 4 and races.values().min() == 4,
			"six races, four companions each: %s" % races)
	_expect(calls.size() == 24, "every race has one of each class")
	_expect(lowest >= 1, "every attribute on the roster is at least 1 (lowest %d)" % lowest)
	var veyrath: Character = Character.template(&"veyrath").copied()
	_expect(_line(veyrath).ends_with("STR 7  DEX 3  INT 1  PSY 1  L37 G3 P4 S4 I3"),
			"Veyrath the Drake Warrior Barbarian derives by hand: %s" % _line(veyrath))
	var wyn: Character = Character.template(&"wyn").copied()
	_expect(_line(wyn).ends_with("STR 3  DEX 1  INT 1  PSY 7  L33 G1 P4 S7 I1"),
			"Wyn the Colossus Cleric Theurge derives by hand: %s" % _line(wyn))
	_expect(Character.template(&"illyana").gender == Character.Gender.FEMALE
			and Character.template(&"danteros").gender == Character.Gender.MALE,
			"genders as GAME.md gives them")
	veyrath.level = 3
	_expect(veyrath.vitals().life == 71, "life grows by 10 + Strength a level: %d"
			% veyrath.vitals().life)
	veyrath.take_scar(Scar.taken("Test", Attributes.Kind.STRENGTH))
	_expect(veyrath.vitals().life == 68 and veyrath.attributes().strength == 6,
			"a Strength scar lowers Strength, and Life with it")
	_expect(Character.template(&"veyrath").scars.is_empty(), "the template stays untouched")
	var names: PackedStringArray = []
	for action: Action in veyrath.all_actions():
		names.append(action.display_name)
	_expect(names == PackedStringArray(["Warrior Action I", "Warrior Action II", "Warrior Action III",
			"Cleave", "Sunder", "Rampage", "Use an Item"]), "their Actions (the class's three "
			+ "stand-ins), their Skills (the class's two and the archetype's), and an item: %s"
			% names)
	var carried: PackedStringArray = []
	for rule: Passive in veyrath.passives():
		carried.append(rule.display_name)
	_expect(carried.slice(0, 2) == PackedStringArray(["Cataclysm", "Scales"]),
			"a Drake carries its race's two Passives: %s" % ", ".join(carried))
	pass

# That a Dreamer built on the new-game page comes out whole, and a ring adds what it grants.
func _check_origin() -> void:
	var kinds: Array[Vocation] = GameState.vocations()
	var rogue: Vocation = kinds[1]
	var thief: Archetype = GameState.archetypes(rogue)[0]
	var face: Texture2D = load(
			"res://assets/textures/portraits/player_male_portrait.png") as Texture2D
	var made: Character = Character.dreamer("Aster", rogue, thief, face, Character.Gender.FEMALE,
			GameState.dreamer())
	print(_line(made))
	_expect(made.immortal() and made.cognomen == "Vanquisher of the Night",
			"the Dreamer is immortal and titled")
	_expect(made.attributes().dexterity == 7 and made.vitals().guard == 7
			and made.vitals().power == 5, "a Rogue Thief Dreamer has Dexterity 7, Guard 7% and "
			+ "5 Power")
	var life: int = made.vitals().life
	made.wear(Item.of(RING, 2))
	_expect(made.vitals().life == life + 16, "a tier-2 Ring of Vigor adds 16 Life")
	pass

# That a journey round-trips with the rework's fields: points, ring, a class changed by rebirth.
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
	run.experience = 300
	for id: StringName in [&"sharona", &"naeve", &"ur"]:
		run.recruit(Character.template(id))
	var sharona: Character = run.member(&"sharona")
	sharona.level_up(Attributes.Kind.PSYCHE)
	sharona.hurt = 5
	sharona.strain = 2
	sharona.take_scar(Scar.taken("Dexterity scar", Attributes.Kind.DEXTERITY))
	run.inventory.add(RING)
	run.wear_ring(sharona, run.inventory.fitting(Article.Slot.RING)[0])
	sharona.rings[0].tier = 3
	var naeve: Character = run.member(&"naeve")
	naeve.reborn(kinds[2], GameState.archetypes(kinds[2])[5])
	run.enlist(run.member(&"ur"), false)
	var before: String = _sketch(run)
	GameState.slot = 3
	_expect(GameState.save(), "stored to slot 3")
	GameState.save_data = null
	_expect(GameState.load_slot(3), "recalled from slot 3")
	var back: SaveData = GameState.save_data
	print("before ", before)
	print("after  ", _sketch(back))
	_expect(_sketch(back) == before, "the journey round-trips")
	_expect(back.leader().portrait == face and back.leader().archetype() == oracle
			and back.leader().gender == Character.Gender.MALE,
			"the Dreamer is stored in full")
	_expect(back.member(&"sharona").points.psyche == 1
			and back.member(&"sharona").rings.size() == 1
			and back.member(&"sharona").rings[0].tier == 3,
			"a level's point and a ring's tier come back")
	_expect(back.member(&"naeve").vocation.display_name == "Wizard"
			and back.member(&"naeve").archetype().display_name == "Enchanter",
			"a class chosen again at rebirth comes back")
	pass

# That a version-6 save, from before the rework, is carried forward: companions renamed, the old
# gear dropped, and every level to be taken again; and that the ladder's ends still refuse.
func _check_migration() -> void:
	_write_save(2, {"version": 6, "day": 5, "tower": 2, "sora": 30, "experience": 300,
			"inventory": [{"path": "res://items/library/life_potion.tres", "tier": 1,
			"count": 3}, {"path": "res://items/library/light_blade.tres", "tier": 1,
			"count": 1}],
			"roster": [{"id": "dreamer", "party": true, "level": 3, "name": "Aster",
			"face": "res://assets/textures/portraits/player_female_portrait.png",
			"gender": 0, "race": "res://characters/races/dreamer.tres",
			"vocation": "res://characters/vocations/wizard.tres",
			"archetypes": ["res://characters/archetypes/mage.tres"], "traits": ["knack_2_0"],
			"armaments": [{"path": "res://items/library/light_focus.tres", "tier": 1}],
			"armor": null, "amulet": null, "scars": []},
			{"id": "evan", "party": true, "level": 3, "hurt": 4,
			"archetypes": ["res://characters/archetypes/barbarian.tres"], "traits": [],
			"armaments": [], "armor": null, "amulet": null,
			"scars": [{"name": "Battle wound", "attribute": 0}]}]})
	var carried: SaveData = SaveManager.load_slot(2)
	_expect(carried != null and carried.day == 5 and carried.inventory.currency == 30,
			"a version-6 save is carried forward, not refused")
	if carried == null:
		return
	_expect(carried.inventory.items.size() == 1, "gear that no longer exists is dropped: %d left"
			% carried.inventory.items.size())
	_expect(carried.roster.size() == 2 and carried.roster[1].id == &"danteros"
			and carried.roster[1].display_name == "Danteros", "Evan comes across as Danteros")
	_expect(carried.roster[1].scars.size() == 1 and carried.roster[1].hurt == 4,
			"with his scar and his wounds")
	_expect(carried.roster[0].level == 1 and carried.roster[1].level == 1
			and carried.pending(carried.roster[0]) > 0,
			"and every level to be taken again, as the party's experience allows")
	_write_save(2, {"version": 7, "day": 2, "roster": [{"id": "adam", "party": true,
			"level": 2, "ring": null, "archetypes": ["res://characters/archetypes/knight.tres"],
			"traits": [], "scars": []}, {"id": "trevelyan", "party": false, "level": 2,
			"ring": {"path": "res://items/library/ring_of_might.tres", "tier": 2, "count": 1},
			"archetypes": [], "traits": [], "scars": []}]})
	var named: SaveData = SaveManager.load_slot(2)
	_expect(named != null and named.roster.size() == 2 and named.roster[0].id == &"aeron"
			and named.roster[0].rings.size() == 1
			and named.roster[0].rings[0].article.display_name == "Eagle Talisman"
			and named.roster[1].id == &"idris" and named.roster[1].rings[0].tier == 2,
			"a version-7 save names Adam Aeron, who puts on his Eagle Talisman, and Trevelyan "
			+ "Idris, who keeps the ring he wore")
	_write_save(2, {"version": 1, "day": 1, "roster": []})
	_expect(SaveManager.load_slot(2) == null, "a v1 save is older than the ladder reaches")
	_write_save(2, {"version": SaveManager.VERSION + 1, "day": 1, "roster": []})
	_expect(SaveManager.load_slot(2) == null, "a save from a later version is refused")
	SaveManager.delete(2)
	SaveManager.delete(3)
	pass

# That a save lands by way of a temporary file and keeps the one it replaced as a backup, that a
# slot whose file was torn mid-write is read from that backup (by the slot list too), and that
# deleting a slot takes the backup with it.
func _check_backup() -> void:
	var path: String = "user://saves/slot3.json"
	var run: SaveData = GameState.new_run()
	run.day = 3
	SaveManager.save(3, run)
	run.day = 4
	SaveManager.save(3, run)
	_expect(FileAccess.file_exists(path + AtomicFile.BACKUP)
			and not FileAccess.file_exists(path + AtomicFile.TEMPORARY),
			"a save keeps the one before it and leaves no temporary file behind")
	_expect(SaveManager.load_slot(3) != null and SaveManager.load_slot(3).day == 4,
			"the slot reads as the newer save")
	var torn: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	torn.store_string("{\"version\": 7, \"day\": ")
	torn.close()
	var back: SaveData = SaveManager.load_slot(3)
	_expect(back != null and back.day == 3, "a torn slot is read from its backup: day %d"
			% (back.day if back != null else -1))
	_expect(SaveManager.is_playable(3) and SaveManager.describe(3).contains("day 3"),
			"and the slot list reads the backup too: %s" % SaveManager.describe(3))
	SaveManager.delete(3)
	_expect(not SaveManager.has_save(3) and not FileAccess.file_exists(path + AtomicFile.BACKUP),
			"deleting a slot takes its backup with it")
	pass

# That the text a player reads goes through the string table: a translation laid in for a locale
# turns a save slot's line into its words, template and difficulty both, and taking it out again
# gives the English back.
func _check_translation() -> void:
	var words: Translation = Translation.new()
	words.locale = "pt_BR"
	words.add_message("%s, day %d, %s", "%s, dia %d, %s")
	words.add_message("Twilight", "Crepúsculo")
	TranslationServer.add_translation(words)
	var was: String = TranslationServer.get_locale()
	var run: SaveData = GameState.new_run()
	run.day = 3
	SaveManager.save(3, run)
	TranslationServer.set_locale("pt_BR")
	var spoken: String = SaveManager.describe(3)
	TranslationServer.set_locale(was)
	TranslationServer.remove_translation(words)
	var plain: String = SaveManager.describe(3)
	SaveManager.delete(3)
	_expect(spoken.ends_with(", dia 3, Crepúsculo") and plain.ends_with(", day 3, Twilight"),
			"a slot's line speaks the player's language: %s, and English again: %s"
			% [spoken, plain])
	pass

# That the enums a save stores as numbers keep them: a member moved or taken out would turn every
# old save's number into another member, so new members only ever go on the end.
func _check_stored_enums() -> void:
	_expect(SaveData.Difficulty.DAWN == 0 and SaveData.Difficulty.TWILIGHT == 1
			and SaveData.Difficulty.DUSK == 2, "the difficulties keep their stored numbers")
	_expect(Character.Gender.FEMALE == 0 and Character.Gender.MALE == 1,
			"the genders keep their stored numbers")
	_expect(Attributes.Kind.STRENGTH == 0 and Attributes.Kind.DEXTERITY == 1
			and Attributes.Kind.INTELLECT == 2 and Attributes.Kind.PSYCHE == 3,
			"the attributes a scar marks keep their stored numbers")
	pass

# Writes a raw dictionary straight to a slot, to plant an old-format save.
func _write_save(slot: int, raw: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(SaveManager.FOLDER)
	var file: FileAccess = FileAccess.open("user://saves/slot%d.json" % slot, FileAccess.WRITE)
	file.store_string(JSON.stringify(raw))
	file.close()
	pass

# That the stranger omen brings every companion once, as a copy, to the tower.
func _check_omen() -> void:
	var run: SaveData = GameState.new_run()
	_expect(run.roster.size() == 25 and run.party().size() == 4,
			"a new journey starts with every companion, four of them marching")
	run.roster.resize(1)
	var omen: DailyEvent = load("res://world/tower/omens/stranger.tres") as DailyEvent
	var rolls: RandomNumberGenerator = RandomNumberGenerator.new()
	rolls.seed = 7
	for index: int in range(30):
		omen.befall(run, rolls)
	_expect(run.roster.size() == 25, "all twenty-four join, once each: %d" % run.roster.size())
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
		bits.append("%s/%s/%s/%d/%d/%d/%s/%s/%s" % [one.display_name, one.calling(),
				one.in_party, one.level, one.hurt, one.strain, ",".join(marks),
				one.attributes().line(), ", ".join(one.rings.map(
				func(worn: Item) -> String: return worn.title()))])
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
