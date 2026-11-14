extends Node

# The Sheet (SOURCE.md, Characters): every authored file loads, the twenty companions derive
# their fundamentals by the rules, a Dreamer made on the new-game page is whole, the save
# round-trips what a run changes (levels, nodes of the tree, Life lost, rings), a save of
# another version is refused, a torn save file is read from its backup, journeys list their saves
# newest first and keep only the last few quick ones, an ended journey loads no more, and the
# enums a save stores keep their numbers.

const IDS: Array[String] = ["aeron", "gwendolyn", "sharona", "illyas", "danteros", "lunarica",
		"velyar", "amora", "eldryn", "nyrun", "ur", "dorn", "amphelise", "etheldred", "ozydias",
		"neserettia", "mitros", "melodia", "astraros", "qinoa"]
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
	return "%s [%s] %s  L%d E%d" % [one.display_name, one.calling(),
			one.attributes().line(), whole.life, whole.energy]

# That the twenty companions are SOURCE.md's, two to a race, and derive their fundamentals by
# the rules; a level changes them as it says.
func _check_sheets() -> void:
	var races: Dictionary[String, int] = {}
	var lowest: int = 99
	for key: String in IDS:
		var one: Character = Character.template(StringName(key))
		_expect(one != null and String(one.id) == key, "template " + key)
		if one == null:
			continue
		print(_line(one))
		races[one.race.display_name] = races.get(one.race.display_name, 0) + 1
		var score: Attributes = one.attributes()
		lowest = mini(lowest, mini(mini(score.strength, score.dexterity),
				mini(score.intellect, score.psyche)))
	_expect(races.size() == 10 and races.values().max() == 2 and races.values().min() == 2,
			"ten races, two companions each: %s" % races)
	_expect(lowest >= 1, "every attribute on the roster is at least 1 (lowest %d)" % lowest)
	var ur: Character = Character.template(&"ur").copied()
	_expect(_line(ur).ends_with("STR 7  DEX 2  INT 2  PSY 3  L30 E3"),
			"Úr derives by hand at level 0, his entry's two points with him: %s" % _line(ur))
	_expect(Character.template(&"sharona").gender == Character.Gender.FEMALE
			and Character.template(&"danteros").gender == Character.Gender.MALE,
			"genders as the roster gives them")
	ur.level = 3
	_expect(ur.vitals().life == 30 + 7 * 3, "Life grows by Strength a level: %d"
			% ur.vitals().life)
	_expect(Character.template(&"ur").level == 0, "the template stays untouched")
	pass

# That a Dreamer built on the new-game page comes out whole, and a ring adds what it grants.
func _check_origin() -> void:
	var face: Texture2D = load(
			"res://assets/textures/portraits/player_male_portrait.png") as Texture2D
	var made: Character = Character.dreamer("Aster", face, Character.Gender.FEMALE,
			Attributes.rolled(1, 4, 2, 1))
	print(_line(made))
	_expect(made.immortal() and made.cognomen == "Vanquisher of the Night",
			"the Dreamer is immortal and titled")
	_expect(made.attributes().dexterity == 5 and made.vitals().energy == 6,
			"a Dreamer spreading 4 into Dexterity has Dexterity 5 and 6 charges of Energy")
	var life: int = made.vitals().life
	made.wear(Item.of(RING, 2))
	_expect(made.vitals().life == life + 16, "a tier-2 Ring of Vigor adds 16 Life")
	pass

# That a journey round-trips what a run changes: levels, nodes of the tree, Life lost,
# rings and their tiers, the Dreamer's spread, the Tonic of Rebirth.
func _check_save() -> void:
	GameState.start_run(GameState.new_run(true))
	var run: SaveData = GameState.save_data
	var face: Texture2D = load(
			"res://assets/textures/portraits/player_male_portrait.png") as Texture2D
	run.lead(Character.dreamer("Aster", face, Character.Gender.MALE,
			Attributes.rolled(3, 1, 2, 2)))
	var sharona: Character = run.member(&"sharona")
	run.inventory.earn(SkillTree.cost_of(0))
	run.buy_node(&"dream/strength")
	sharona.life_lost = 5
	run.inventory.add(RING)
	var chief: Character = run.leader()
	var band_before: int = chief.rings.size()
	run.wear_ring(chief, run.inventory.fitting(Article.Slot.RING)[0])
	chief.rings.back().tier = 3
	chief.weapon = Item.of(load(GameState.START_WEAPON) as Article)
	var mitros: Character = run.member(&"mitros")
	mitros.take_node(&"convergence/inner_1")
	mitros.reborn()
	run.match_levels()
	var chief_star: Color = run.leader().star_tint()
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
	_expect(back.leader().portrait == face and back.leader().base.strength == 4
			and back.leader().gender == Character.Gender.MALE,
			"the Dreamer is stored in full, their spread too")
	_expect(back.leader().level == 1 and back.leader().taken.size() == 1
			and back.member(&"sharona").level == 1 and back.inventory.currency == 0
			and back.leader().rings.size() == band_before + 1
			and back.leader().rings.back().tier == 3 and back.leader().weapon != null
			and back.leader().weapon.article is Weapon,
			"a node of the tree bought, the level it is (everyone's), a ring's tier and the "
			+ "leader's weapon come back")
	_expect(back.member(&"mitros").taken.is_empty(),
			"and nodes given back stay given back")
	_expect(back.leader().star_tint() == chief_star and back.leader().star_shines(),
			"and the Dreamer's star keeps its tint")
	_expect(is_equal_approx(back.play_time, 125.5) and back.journey == made.journey
			and is_equal_approx(made.play_time, 125.5) and made.leader == "Aster",
			"with the time played and its journey, which the list reads without loading it")
	SaveManager.delete_journey(made.journey)
	_expect(SaveManager.entries(made.journey).is_empty()
			and not DirAccess.dir_exists_absolute(SaveManager.saves_root.path_join(made.journey)),
			"deleting a journey takes every save and the folder")
	pass

# That a save names the game's resources by their keys and finds every one again: every race,
# article and face the game offers is found under its key; and a save of version 10, which named
# them by their paths, is carried forward through version 11 and loads whole.
func _check_save_keys() -> void:
	var lost: PackedStringArray = []
	var offered: Array[Resource] = []
	offered.append_array(GameState.races())
	for path: String in ["res://items/library/moon_shard.tres",
			"res://assets/textures/portraits/player_female_portrait.png"]:
		offered.append(load(path))
	for one: Resource in offered:
		var kind: SaveKeys.Kind = SaveKeys.Kind.RACE if one is Race \
				else SaveKeys.Kind.ARTICLE if one is Article else SaveKeys.Kind.PORTRAIT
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
	_expect(leader != null and leader.level == 1
			and leader.portrait != null and leader.race != null and leader.rings.size() == 1
			and leader.rings[0].tier == 2 and back.inventory.items.size() == 1
			and back.inventory.items[0].count == 2,
			"a save of version 10, naming resources by path, is carried forward whole")
	SaveManager.delete_journey(PROBE_JOURNEY)
	pass

# That a run says what changed as it changes: its party, its bag, its Tower, a flag and a quest,
# each once, and a quest never back.
func _check_save_signals() -> void:
	var run: SaveData = GameState.new_run(true)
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
	var run: SaveData = GameState.new_run(true)
	run.open_step(&"probe/step")
	var third: int = run.write_spell(Spell.of(Spell.Nature.OFFENSIVE,
			[&"change", &"equilibrium"]))
	run.equip_spell(3, third)
	_write_save(SaveManager._pack(run))
	var back: SaveData = SaveManager.load_save(path)
	var same: bool = back != null and back.spells.size() == run.spells.size() \
			and back.casts == run.casts
	for page: int in range(run.spells.size() if same else 0):
		same = same and back.spells[page].same_as(run.spells[page])
	_expect(same and back.equipped_spells()[3].steps == [&"change", &"equilibrium"]
			and back.equipped_spells()[0].steps == [&"revocation"]
			and back.equipped_spells()[0].shape == &"bolt"
			and back.equipped_spells()[1].shape == &"circle"
			and back.steps_open == run.steps_open and back.step_grants == run.step_grants
			and back.step_grants == [&"probe/step"] and back.steps_open == 3,
			"the Grimoire's spells and the four slots they are set in come back from a save "
			+ "as they were: %d spells, slots %s" % [back.spells.size() if back != null else -1,
			back.casts if back != null else []])
	var older: Dictionary = SaveManager._pack(run)
	older["version"] = 13
	older.erase("spells")
	older.erase("casts")
	_write_save(older)
	var carried: SaveData = SaveManager.load_save(path)
	_expect(carried != null and carried.spells.is_empty()
			and carried.casts == [SaveData.NO_SPELL, SaveData.NO_SPELL, SaveData.NO_SPELL,
			SaveData.NO_SPELL] and carried.leader().weapon != null,
			"a save of version 13, from before the Grimoire, loads with no spell and its "
			+ "sword in hand")
	var before: Dictionary = SaveManager._pack(run)
	before.erase("steps_open")
	before.erase("step_grants")
	(before["spells"] as Array).append({"nature": "offensive",
			"steps": ["creation", "calamity", "change", "divergence"]})
	_write_save(before)
	var kept: SaveData = SaveManager.load_save(path)
	_expect(kept != null and kept.steps_open == 4 and kept.step_grants.is_empty()
			and kept.spells.size() == run.spells.size() + 1,
			"a journey from before steps were opened has as many open as its longest spell, "
			+ "and keeps every spell it wrote: %d open" % (kept.steps_open if kept != null
			else -1))
	SaveManager.delete_journey(PROBE_JOURNEY)
	pass

# That a save lands whole by way of a temporary file; that one written over keeps what it replaced
# as a backup, and is read from that backup (by the list too) when it was torn mid-write; and that
# deleting it takes the backup and, its journey left empty, the journey's folder.
func _check_backup() -> void:
	var run: SaveData = GameState.new_run(true)
	run.journey = PROBE_JOURNEY
	run.inventory.currency = 3
	var made: SaveEntry = SaveManager.save(run, SaveEntry.Kind.MANUAL, "Probe")
	var path: String = made.path if made != null else ""
	_expect(FileAccess.file_exists(path)
			and not FileAccess.file_exists(path + AtomicFile.TEMPORARY),
			"a save lands whole and leaves no temporary file behind")
	run.inventory.currency = 4
	AtomicFile.write_text(path, JSON.stringify(SaveManager._pack(run)))
	_expect(FileAccess.file_exists(path + AtomicFile.BACKUP)
			and SaveManager.load_save(path).inventory.currency == 4,
			"a save written over keeps the one before it, and reads as the newer")
	var torn: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	torn.store_string("{\"version\": 7, \"sora\": ")
	torn.close()
	var back: SaveData = SaveManager.load_save(path)
	_expect(back != null and back.inventory.currency == 3, "a torn save is read from its backup: %d"
			% (back.inventory.currency if back != null else -1))
	var listed: SaveEntry = SaveManager.describe(path)
	_expect(listed.playable() and listed.place == "Probe",
			"and the list reads the backup too: %s" % listed.place)
	SaveManager.delete(path)
	_expect(not AtomicFile.exists(path)
			and not DirAccess.dir_exists_absolute(SaveManager.saves_root.path_join(PROBE_JOURNEY)),
			"deleting the last save takes its backup and its journey's folder with it")
	pass

# That journeys list their saves newest first and the journey played last first; that only the
# last few quick and automatic saves are kept, every one made by hand; and that a journey an
# older version ended (a Dreamer fallen for good, when that could happen) loads as any other.
func _check_journeys() -> void:
	var run: SaveData = GameState.new_run(true)
	run.journey = PROBE_JOURNEY
	var other: SaveData = GameState.new_run(true)
	other.journey = OTHER_JOURNEY
	for index: int in range(SaveManager.QUICK_KEPT + 1):
		run.inventory.currency = index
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
	_expect(newest_quick != null and SaveManager.load_save(newest_quick.path).inventory.currency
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
	AtomicFile.write_text(SaveManager.saves_root.path_join(OTHER_JOURNEY).path_join(
			"ended.json"), JSON.stringify({"ended": true}))
	var once_ended: SaveEntry = SaveManager.entries(OTHER_JOURNEY)[0]
	_expect(once_ended.playable() and SaveManager.latest(OTHER_JOURNEY) != null
			and SaveManager.journeys().has(OTHER_JOURNEY),
			"a journey an older version marked as ended is listed and loads: nobody dies now")
	SaveManager.delete_journey(PROBE_JOURNEY)
	SaveManager.delete_journey(OTHER_JOURNEY)
	_expect(not SaveManager.journeys().has(PROBE_JOURNEY)
			and not SaveManager.journeys().has(OTHER_JOURNEY), "and both go when deleted")
	pass

# That the text a player reads goes through the string table: a translation laid in for a locale
# turns a journey's line on the save list into its words, and taking it out again gives the
# English back.
func _check_translation() -> void:
	var words: Translation = Translation.new()
	words.locale = "pt_BR"
	words.add_message("Level %d    %s", "Nível %d    %s")
	words.add_message("1 save", "1 jogo salvo")
	TranslationServer.add_translation(words)
	var was: String = TranslationServer.get_locale()
	var run: SaveData = GameState.new_run(true)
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
	_expect(spoken.begins_with("Nível 0") and spoken.contains("1 jogo salvo")
			and plain.begins_with("Level 0") and plain.contains("1 save"),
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
	_expect(Character.Gender.FEMALE == 0 and Character.Gender.MALE == 1,
			"the genders keep their stored numbers")
	_expect(Attributes.Kind.STRENGTH == 0 and Attributes.Kind.DEXTERITY == 1
			and Attributes.Kind.INTELLECT == 2 and Attributes.Kind.PSYCHE == 3,
			"the attributes keep their stored numbers")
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

# That a new journey starts with the three who set out, the rest to be met in the world, and
# that a journey with everyone can still be asked for.
func _check_new_roster() -> void:
	var fresh: SaveData = GameState.new_run()
	var run: SaveData = GameState.new_run(true)
	_expect(fresh.roster.size() == SaveData.PARTY_SIZE and fresh.party().size()
			== SaveData.PARTY_SIZE and run.roster.size() == 21 and GameState.cast().size() == 21
			and run.party().size() == SaveData.PARTY_SIZE,
			"a new journey starts with the three who set out, all marching; the others are "
			+ "met out in the world (asked for, a journey has all twenty-one)")
	var fourth: Character = run.roster[SaveData.PARTY_SIZE]
	fourth.in_party = true
	var before: int = run.party().size()
	run.trim_party()
	_expect(before == SaveData.PARTY_SIZE + 1 and run.party().size() == SaveData.PARTY_SIZE
			and not fourth.in_party and run.roster[1].in_party,
			"a journey saved with four marching is taken up with its first three")
	pass

# A run flattened to one string, so two runs can be compared for equality.
func _sketch(run: SaveData) -> String:
	var bits: PackedStringArray = ["s%d" % run.inventory.currency, str(run.flags), str(run.quests)]
	for one: Character in run.roster:
		bits.append("%s/%s/%s/%d/%d/%s/%s" % [one.display_name, one.calling(),
				one.in_party, one.level, one.life_lost,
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
