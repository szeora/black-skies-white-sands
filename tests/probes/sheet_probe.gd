extends Node

# The Sheet (GAME.md): every authored file loads, the 24 companions derive their attributes and
# fundamentals by the rules, a Dreamer made on the new-game page is whole, the save round-trips
# the rework's fields (points, ring, class), a save of another version is refused, a torn save
# file is read from its backup, journeys list their saves newest first and keep only the last few
# quick ones, an ended journey loads no more, and the enums a save stores keep their numbers.

const IDS: Array[String] = ["aeron", "elinor", "gwendolyn", "idris", "sharona", "illyas",
		"illyana", "belanor", "danteros", "astraros", "pandemonica", "lunarica", "velyar", "mora",
		"vedomar", "jareva", "veyrath", "naeve", "eldryn", "nyrun", "ur", "bren", "dorn", "wyn"]
const RING: Article = preload("res://items/library/ring_of_vigor.tres")
const PROBE_JOURNEY: String = "0probe"
const OTHER_JOURNEY: String = "0probe2"

var _fails: int = 0

# Runs the roster, sheet, save-format and omen checks.
func _ready() -> void:
	await _frames(2)
	_check_files("res://")
	_check_sheets()
	_check_origin()
	_check_save()
	_check_save_keys()
	_check_save_signals()
	_check_versions()
	_check_backup()
	_check_journeys()
	_check_stored_enums()
	_check_translation()
	_check_new_roster()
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
		_expect(one.archetype() != null, "%s has an archetype" % one.display_name)
	var crossed: Dictionary[StringName, String] = {&"idris": "Rogue Bard",
			&"aeron": "Wizard Knight", &"elinor": "Warrior Hunter", &"gwendolyn": "Cleric Arcanist"}
	var callings: PackedStringArray = []
	for key: StringName in crossed:
		var one: Character = Character.template(key)
		callings.append("%s %s" % [one.vocation.display_name, one.archetype().display_name])
	_expect(callings == PackedStringArray(crossed.values()),
			"an archetype need not be of the class: %s" % ", ".join(callings))
	_expect(races.size() == 6 and races.values().max() == 4 and races.values().min() == 4,
			"six races, four companions each: %s" % races)
	_expect(calls.size() == 24, "every race has one of each class")
	_expect(lowest >= 1, "every attribute on the roster is at least 1 (lowest %d)" % lowest)
	var veyrath: Character = Character.template(&"veyrath").copied()
	_expect(_line(veyrath).ends_with("STR 7  DEX 3  INT 1  PSY 1  L37 G2 P4 S4 I3"),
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
	_expect(made.attributes().dexterity == 7 and made.vitals().guard == 4
			and made.vitals().power == 5, "a Rogue Thief Dreamer has Dexterity 7, 4 Guard and "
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
	var naeve_star: Color = naeve.star_tint()
	naeve.reborn(kinds[2], GameState.archetypes(kinds[2])[5])
	var chief_star: Color = run.leader().star_tint()
	run.leader().reborn(kinds[0], oracle)
	run.enlist(run.member(&"ur"), false)
	run.play_time = 125.5
	run.set_flag(&"probe_door", 3)
	run.advance_quest(&"probe_quest", 2)
	var before: String = _sketch(run)
	var made: SaveEntry = GameState.save_game()
	_expect(made != null and made.kind == SaveEntry.Kind.MANUAL and not run.journey.is_empty()
			and made.journey == run.journey, "stored as a save of a journey of its own")
	GameState.save_data = null
	_expect(made != null and GameState.load_save(made.path), "and loaded back")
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
	_expect(back.member(&"naeve").starting_class() == Character.template(&"naeve").vocation
			and back.member(&"naeve").star_tint() == naeve_star
			and naeve_star != back.member(&"naeve").race.tint
			and back.leader().vocation == kinds[0] and back.leader().starting_class() == kinds[3]
			and back.leader().star_tint() == chief_star and back.leader().star_shines(),
			"and the class each began as is kept through it, so their star keeps its tint")
	_expect(is_equal_approx(back.play_time, 125.5) and back.journey == made.journey
			and is_equal_approx(made.play_time, 125.5) and made.leader == "Aster",
			"with the time played and its journey, which the list reads without loading it")
	SaveManager.delete_journey(made.journey)
	_expect(SaveManager.entries(made.journey).is_empty()
			and not DirAccess.dir_exists_absolute(SaveManager.saves_root.path_join(made.journey)),
			"deleting a journey takes every save and the folder")
	pass

# That a save names the game's resources by their keys and finds every one again: every
# archetype, class, race, article and face the game offers is found under its key; and a save of
# version 10, which named them by their paths, is carried forward and loads whole.
func _check_save_keys() -> void:
	var lost: PackedStringArray = []
	var offered: Array[Resource] = []
	for kind: Vocation in GameState.vocations():
		offered.append(kind)
		offered.append_array(GameState.archetypes(kind))
	for path: String in ["res://characters/races/human.tres", "res://items/library/moon_shard.tres",
			"res://assets/textures/portraits/player_female_portrait.png"]:
		offered.append(load(path))
	for one: Resource in offered:
		var kind: SaveKeys.Kind = SaveKeys.Kind.ARCHETYPE if one is Archetype \
				else SaveKeys.Kind.VOCATION if one is Vocation else SaveKeys.Kind.RACE \
				if one is Race else SaveKeys.Kind.ARTICLE if one is Article \
				else SaveKeys.Kind.PORTRAIT
		if SaveKeys.find(kind, SaveKeys.key_of(one)) != one:
			lost.append(one.resource_path)
	_expect(lost.is_empty(),
			"every resource a save names is found again by its key: %s lost" % [lost])
	var old: Dictionary = {"version": 10, "experience": 100, "sora": 7,
			"inventory": [{"path": "res://items/library/moon_shard.tres", "tier": 1,
			"count": 2}],
			"roster": [{"id": "dreamer", "party": true, "level": 2, "archetypes":
			["res://characters/archetypes/oracle.tres"], "vocation":
			"res://characters/vocations/cleric.tres", "name": "Aster", "face":
			"res://assets/textures/portraits/player_male_portrait.png", "gender": 0, "race":
			"res://characters/races/dreamer.tres", "rings": [{"path":
			"res://items/library/ring_of_vigor.tres", "tier": 2, "count": 1}]}]}
	var path: String = _write_save(old)
	var back: SaveData = SaveManager.load_save(path)
	var leader: Character = back.leader() if back != null else null
	print("version 10 carried forward: %s" % (_line(leader) if leader != null else "nothing"))
	_expect(leader != null and leader.archetype() != null
			and leader.archetype().display_name == "Oracle" and leader.portrait != null
			and leader.race != null and leader.rings.size() == 1 and leader.rings[0].tier == 2
			and back.inventory.items.size() == 1 and back.inventory.items[0].count == 2,
			"a save of version 10, naming resources by path, is carried forward whole")
	SaveManager.delete_journey(PROBE_JOURNEY)
	pass

# That a run says what changed as it changes: its party, its bag, its Tower, a flag and a quest,
# each once, and a quest never back.
func _check_save_signals() -> void:
	var run: SaveData = GameState.new_run()
	var heard: Dictionary[String, int] = {}
	for called: String in ["party_changed", "bag_changed", "tower_raised", "flag_set",
			"quest_advanced"]:
		run.connect(called, func(_first: Variant = null, _second: Variant = null) -> void:
				heard[called] = heard.get(called, 0) + 1)
	run.inventory.currency = 1000
	run.raise_tower()
	run.enlist(run.roster[1], false)
	run.set_flag(&"probe_door", 1)
	run.set_flag(&"probe_door", 1)
	run.advance_quest(&"probe_quest", 2)
	var back: bool = run.advance_quest(&"probe_quest", 1)
	print("heard: %s" % heard)
	_expect(heard.get("party_changed", 0) == 1 and heard.get("bag_changed", 0) == 1
			and heard.get("tower_raised", 0) == 1 and heard.get("flag_set", 0) == 1
			and heard.get("quest_advanced", 0) == 1 and not back and run.quest_stage(
			&"probe_quest") == 2, "a run says what changed as it changes, once a change")
	pass

# That only a save of the game's own version loads: one from before it and one from after it are
# both refused rather than half-read, and are listed as unreadable.
func _check_versions() -> void:
	var path: String = _write_save({"version": SaveManager.VERSION, "experience": 300,
			"roster": []})
	_expect(SaveManager.describe(path).readable, "a save of the game's own version is readable")
	_write_save({"version": SaveManager.OLDEST - 1, "roster": []})
	_expect(SaveManager.load_save(path) == null and not SaveManager.describe(path).readable,
			"a save older than the game reads is refused")
	_write_save({"version": SaveManager.VERSION + 1, "roster": []})
	_expect(SaveManager.load_save(path) == null and not SaveManager.describe(path).readable,
			"a save from a later version is refused")
	SaveManager.delete_journey(PROBE_JOURNEY)
	pass

# That a save lands whole by way of a temporary file; that one written over keeps what it replaced
# as a backup, and is read from that backup (by the list too) when it was torn mid-write; and that
# deleting it takes the backup and, its journey left empty, the journey's folder.
func _check_backup() -> void:
	var run: SaveData = GameState.new_run()
	run.journey = PROBE_JOURNEY
	run.experience = 3
	var made: SaveEntry = SaveManager.save(run, SaveEntry.Kind.MANUAL, "Probe")
	var path: String = made.path if made != null else ""
	_expect(FileAccess.file_exists(path)
			and not FileAccess.file_exists(path + AtomicFile.TEMPORARY),
			"a save lands whole and leaves no temporary file behind")
	run.experience = 4
	AtomicFile.write_text(path, JSON.stringify(SaveManager._pack(run)))
	_expect(FileAccess.file_exists(path + AtomicFile.BACKUP)
			and SaveManager.load_save(path).experience == 4,
			"a save written over keeps the one before it, and reads as the newer")
	var torn: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	torn.store_string("{\"version\": 7, \"experience\": ")
	torn.close()
	var back: SaveData = SaveManager.load_save(path)
	_expect(back != null and back.experience == 3, "a torn save is read from its backup: %d"
			% (back.experience if back != null else -1))
	var listed: SaveEntry = SaveManager.describe(path)
	_expect(listed.playable() and listed.place == "Probe",
			"and the list reads the backup too: %s" % listed.place)
	SaveManager.delete(path)
	_expect(not AtomicFile.exists(path)
			and not DirAccess.dir_exists_absolute(SaveManager.saves_root.path_join(PROBE_JOURNEY)),
			"deleting the last save takes its backup and its journey's folder with it")
	pass

# That journeys list their saves newest first and the journey played last first; that only the
# last few quick and automatic saves are kept, every one made by hand; and that a journey ended
# (its Dreamer fallen on Dusk) is still listed but loads no more.
func _check_journeys() -> void:
	var run: SaveData = GameState.new_run()
	run.journey = PROBE_JOURNEY
	var other: SaveData = GameState.new_run()
	other.journey = OTHER_JOURNEY
	for index: int in range(SaveManager.QUICK_KEPT + 1):
		run.experience = index
		SaveManager.save(run, SaveEntry.Kind.QUICK, "Probe")
	for index: int in range(SaveManager.QUICK_KEPT + 1):
		SaveManager.save(run, SaveEntry.Kind.MANUAL, "Probe")
	var quick: Array[SaveEntry] = SaveManager.entries(PROBE_JOURNEY).filter(
			func(entry: SaveEntry) -> bool: return entry.kind == SaveEntry.Kind.QUICK)
	_expect(quick.size() == SaveManager.QUICK_KEPT,
			"only the last %d quick saves are kept: %d" % [SaveManager.QUICK_KEPT, quick.size()])
	_expect(SaveManager.entries(PROBE_JOURNEY).size() == SaveManager.QUICK_KEPT * 2 + 1,
			"and every save made by hand")
	var newest_quick: SaveEntry = SaveManager.latest(PROBE_JOURNEY, SaveEntry.Kind.QUICK)
	_expect(newest_quick != null and SaveManager.load_save(newest_quick.path).experience
			== SaveManager.QUICK_KEPT, "the quick load takes the newest quick save")
	var listed: Array[SaveEntry] = SaveManager.entries(PROBE_JOURNEY)
	var ordered: bool = true
	for index: int in range(1, listed.size()):
		ordered = ordered and listed[index - 1].saved_at > listed[index].saved_at
	_expect(ordered, "a journey's saves are listed newest first")
	var together: SaveEntry = SaveManager.save(run, SaveEntry.Kind.AUTO, "Probe")
	var stamps: Dictionary[int, bool] = {}
	for entry: SaveEntry in SaveManager.entries(PROBE_JOURNEY):
		stamps[entry.saved_at] = true
	_expect(together != null and stamps.size() == SaveManager.entries(PROBE_JOURNEY).size(),
			"and no two of them, of whatever kind, share the moment that orders them")
	SaveManager.save(other, SaveEntry.Kind.AUTO, "Probe")
	var named: PackedStringArray = SaveManager.journeys()
	_expect(named.find(OTHER_JOURNEY) >= 0 and named.find(OTHER_JOURNEY) < named.find(PROBE_JOURNEY),
			"the journey saved last is listed first")
	SaveManager.end_journey(OTHER_JOURNEY)
	var fallen: SaveEntry = SaveManager.entries(OTHER_JOURNEY)[0]
	_expect(not fallen.playable() and not GameState.load_save(fallen.path)
			and SaveManager.latest(OTHER_JOURNEY) == null and SaveManager.journeys().has(OTHER_JOURNEY),
			"an ended journey is still listed, and none of its saves loads")
	SaveManager.delete_journey(PROBE_JOURNEY)
	SaveManager.delete_journey(OTHER_JOURNEY)
	_expect(not SaveManager.journeys().has(PROBE_JOURNEY)
			and not SaveManager.journeys().has(OTHER_JOURNEY), "and both go when deleted")
	pass

# That the text a player reads goes through the string table: a translation laid in for a locale
# turns a journey's line on the save list into its words, template and difficulty both, and
# taking it out again gives the English back.
func _check_translation() -> void:
	var words: Translation = Translation.new()
	words.locale = "pt_BR"
	words.add_message("Level %d    %s    %s", "Nível %d    %s    %s")
	words.add_message("Twilight", "Crepúsculo")
	TranslationServer.add_translation(words)
	var was: String = TranslationServer.get_locale()
	var run: SaveData = GameState.new_run()
	run.journey = PROBE_JOURNEY
	SaveManager.save(run, SaveEntry.Kind.MANUAL, "Probe")
	var browser: SaveBrowser = (load("res://interface/saves/save_browser.tscn") as PackedScene) \
			.instantiate() as SaveBrowser
	add_child(browser)
	TranslationServer.set_locale("pt_BR")
	browser.open()
	var spoken: String = _journey_line(browser)
	TranslationServer.set_locale(was)
	TranslationServer.remove_translation(words)
	browser.open()
	var plain: String = _journey_line(browser)
	browser.queue_free()
	SaveManager.delete_journey(PROBE_JOURNEY)
	_expect(spoken.begins_with("Nível 1") and spoken.contains("Crepúsculo")
			and plain.begins_with("Level 1") and plain.contains("Twilight"),
			"a journey's line speaks the player's language: %s, and English again: %s"
			% [spoken, plain])
	pass

# The second line of the probe journey's row on a save list.
func _journey_line(browser: SaveBrowser) -> String:
	var row: Button = browser._journey_pips.get(PROBE_JOURNEY, null)
	var line: Label = row.find_child("Line1", true, false) as Label if row != null else null
	return line.text if line != null else ""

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

# Writes a raw dictionary straight to the probe journey's one save, to plant an old-format save;
# the save's path.
func _write_save(raw: Dictionary) -> String:
	var folder: String = SaveManager.saves_root.path_join(PROBE_JOURNEY)
	DirAccess.make_dir_recursive_absolute(folder)
	var path: String = folder.path_join("save-1000.json")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(raw))
	file.close()
	return path

# That a new journey starts with every companion on the roster, four of them marching: recruits
# come from the world and its quests now, not from omens.
func _check_new_roster() -> void:
	var run: SaveData = GameState.new_run()
	_expect(run.roster.size() == 25 and run.party().size() == 4,
			"a new journey starts with every companion, four of them marching")
	pass

# A run flattened to one string, so two runs can be compared for equality.
func _sketch(run: SaveData) -> String:
	var bits: PackedStringArray = ["x%d" % run.experience, str(run.flags), str(run.quests)]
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
