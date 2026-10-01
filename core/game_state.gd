extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal run_started(save_data: SaveData)
signal day_advanced(day: int)

# -------------------------------------------------------------------------------------------------

const START: String = "res://core/library/start.tres"
const VOCATIONS: Array[String] = ["warrior", "rogue", "wizard", "cleric"]
const ARCHETYPES: Array[String] = ["barbarian", "gladiator", "knight", "paladin", "duelist",
		"pugilist", "thief", "reaver", "sentinel", "hunter", "assassin", "trickster", "mage",
		"arcanist", "alchemist", "warlock", "summoner", "enchanter", "theurge", "druid", "monk",
		"oracle", "bard", "exorcist"]
const RACES: Array[String] = ["human", "faerie", "daemon", "leshy", "drake", "colossus"]
const DREAMER: String = "res://characters/races/dreamer.tres"
const OMENS: Array[String] = ["quiet", "stranger", "windfall"]
const ROOMS: Array[String] = ["second", "third", "fourth"]
const SEED: int = 20260916

# -------------------------------------------------------------------------------------------------

var save_data: SaveData = null
var battle_request: BattleRequest = null
var result: BattleResult = null
var slot: int = 1
var doorway: StringName = &""

var rolls: RandomNumberGenerator = RandomNumberGenerator.new()

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a run as the live one, clears any battle in flight and seeds the day's RNG.
func start_run(run: SaveData) -> void:
	save_data = run
	battle_request = null
	result = null
	rolls.seed = SEED + save_data.day
	run_started.emit(save_data)
	pass

# Records the encounter to fight, where on the map the party met it, and where everyone stood.
func start_battle(encounter: Encounter, key: StringName, at: Vector2,
		ally_spots: PackedVector3Array = PackedVector3Array(),
		foe_spots: PackedVector3Array = PackedVector3Array()) -> void:
	battle_request = BattleRequest.against(encounter, key, save_data.day)
	battle_request.ally_spots = ally_spots
	battle_request.foe_spots = foe_spots
	save_data.world_position = at
	save_data.in_world = true
	pass

# Folds a finished battle's result into the run and clears the request.
func finish_battle(tale: BattleResult) -> void:
	result = tale
	if battle_request != null and save_data != null:
		save_data.apply_result(tale, battle_request)
	battle_request = null
	pass

# A fresh run from the starting template, with the roster copied so edits stay local; the first
# four of its roster march (the Dreamer and three Humans: Aeron, Elinor, Idris), the rest wait
# at the tower.
func new_run() -> SaveData:
	var run: SaveData = load(START) as SaveData
	if run == null:
		return SaveData.new()
	var made: SaveData = run.duplicate(true) as SaveData
	var roll: Array[Character] = []
	for one: Character in run.roster:
		var joined: Character = one.copied()
		joined.in_party = roll.size() < SaveData.PARTY_SIZE
		roll.append(joined)
	made.roster = roll
	return made

# -------------------------------------------------------------------------------------------------

# Writes the live run to a slot, defaulting to the one last used.
func save(into: int = 0) -> bool:
	if into > 0:
		slot = into
	return SaveManager.save(slot, save_data) if save_data != null else false

# Reads a slot and starts it, refusing a run that is already over.
func load_slot(from: int = 1) -> bool:
	var found: SaveData = SaveManager.load_slot(from)
	if found == null or found.is_over:
		return false
	slot = from
	start_run(found)
	return true

# Every authored daily event.
func omens() -> Array[DailyEvent]:
	var found: Array[DailyEvent] = []
	for key: String in OMENS:
		var one: DailyEvent = load("res://world/tower/omens/%s.tres" % key) as DailyEvent
		if one != null:
			found.append(one)
	return found

# Every authored tower floor.
func facilities() -> Array[TowerFloor]:
	var found: Array[TowerFloor] = []
	for key: String in ROOMS:
		var one: TowerFloor = load("res://world/tower/library/%s.tres" % key) as TowerFloor
		if one != null:
			found.append(one)
	return found

# Every authored vocation.
func vocations() -> Array[Vocation]:
	var found: Array[Vocation] = []
	for key: String in VOCATIONS:
		var one: Vocation = load("res://characters/vocations/%s.tres" % key) as Vocation
		if one != null:
			found.append(one)
	return found

# Every authored archetype, narrowed to one vocation when given.
func archetypes(of: Vocation) -> Array[Archetype]:
	var found: Array[Archetype] = []
	for key: String in ARCHETYPES:
		var one: Archetype = load("res://characters/archetypes/%s.tres" % key) as Archetype
		if one != null and (of == null or one.vocation == of):
			found.append(one)
	return found

# The races the companions come from, in CHARACTERS.md's order.
func races() -> Array[Race]:
	var found: Array[Race] = []
	for key: String in RACES:
		var one: Race = load("res://characters/races/%s.tres" % key) as Race
		if one != null:
			found.append(one)
	return found

# A roll of Characters in rows of one race each, in CHARACTERS.md's order and each by class; a
# race the list does not name gets a row after them, and anyone without a race is left out.
func by_race(roll: Array[Character]) -> Array[Array]:
	var order: Array[Race] = races()
	var classes: Array[Vocation] = vocations()
	var grouped: Dictionary[Race, Array] = {}
	for one: Character in roll:
		if one.race == null:
			continue
		if not order.has(one.race):
			order.append(one.race)
		grouped.get_or_add(one.race, []).append(one)
	var found: Array[Array] = []
	for race: Race in order:
		if not grouped.has(race):
			continue
		var kin: Array[Character] = []
		kin.assign(grouped[race])
		kin.sort_custom(func(a: Character, b: Character) -> bool:
				return classes.find(a.vocation) < classes.find(b.vocation))
		found.append(kin)
	return found

# The Dreamer's race resource.
func dreamer() -> Race:
	return load(DREAMER) as Race

# -------------------------------------------------------------------------------------------------

# Turns the day over and returns the drawn omen's line, or an empty string.
func advance_day() -> String:
	var omen: DailyEvent = save_data.advance_day(rolls, omens())
	var line: String = ""
	if omen != null:
		line = "%s — %s" % [tr(omen.display_name), omen.befall(save_data, rolls)]
	day_advanced.emit(save_data.day)
	return line
