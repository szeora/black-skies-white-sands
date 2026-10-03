extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal run_started(save_data: SaveData)
signal saved(entry: SaveEntry)

# -------------------------------------------------------------------------------------------------

const START: String = "res://core/library/start.tres"
const VOCATIONS: Array[String] = ["warrior", "rogue", "wizard", "cleric"]
const ARCHETYPES: Array[String] = ["barbarian", "gladiator", "knight", "paladin", "duelist",
		"pugilist", "thief", "reaver", "sentinel", "hunter", "assassin", "trickster", "mage",
		"arcanist", "alchemist", "warlock", "summoner", "enchanter", "theurge", "druid", "monk",
		"oracle", "bard", "exorcist"]
const RACES: Array[String] = ["human", "faerie", "daemon", "leshy", "drake", "colossus"]
const DREAMER: String = "res://characters/races/dreamer.tres"
const ROOMS: Array[String] = ["second", "third", "fourth"]
const TOWER_PLACE: String = "The Tower"
const AUTOSAVE_GAP: float = 30.0

# -------------------------------------------------------------------------------------------------

var save_data: SaveData = null
var battle_request: BattleRequest = null
var result: BattleResult = null
var doorway: StringName = &""

var _crossing: bool = false
var _last_autosave: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a run as the live one and clears any battle in flight.
func start_run(run: SaveData) -> void:
	save_data = run
	battle_request = null
	result = null
	run_started.emit(save_data)
	pass

# Records the encounter to fight, where on the map the party met it, and where everyone stood.
func start_battle(encounter: Encounter, key: StringName, at: Vector2,
		ally_spots: PackedVector3Array = PackedVector3Array(),
		foe_spots: PackedVector3Array = PackedVector3Array()) -> void:
	battle_request = BattleRequest.against(encounter, key, save_data.encounters_cleared.size())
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

# Whether the run may be saved now: one is live and still going, no fight is staged, no scene
# is loading, and the party stands somewhere a save can name.
func can_save() -> bool:
	return save_data != null and not save_data.is_over and battle_request == null \
			and not SceneManager.busy() and not place_name().is_empty()

# Writes the live run as a new save of its journey, of a kind, with a picture of the moment;
# the save, or null when there is no run or the write failed.
func save_game(kind: SaveEntry.Kind = SaveEntry.Kind.MANUAL,
		picture: Image = null) -> SaveEntry:
	if save_data == null:
		return null
	var entry: SaveEntry = SaveManager.save(save_data, kind, place_name(), picture)
	if entry != null:
		saved.emit(entry)
	return entry

# A quick save of the live run, with a picture of the screen, when it may be saved at all.
func quick_save() -> SaveEntry:
	return save_game(SaveEntry.Kind.QUICK, SaveManager.capture(get_viewport())) if can_save() \
			else null

# Saves the run on its own, as the game does on crossing into another area or resting: not
# twice inside the gap unless forced, and only when it may be saved at all.
func autosave(forced: bool = false) -> SaveEntry:
	if not can_save():
		return null
	var now: int = Time.get_ticks_msec()
	if not forced and _last_autosave >= 0 and now - _last_autosave < AUTOSAVE_GAP * 1000.0:
		return null
	_last_autosave = now
	return save_game(SaveEntry.Kind.AUTO, SaveManager.capture(get_viewport()))

# Reads a save and starts it, refusing one that will not read or whose journey has ended.
func load_save(path: String) -> bool:
	if not SaveManager.describe(path).playable():
		return false
	var found: SaveData = SaveManager.load_save(path)
	if found == null or found.is_over:
		return false
	start_run(found)
	return true

# Begins a new journey with a run, saving it at once so the journey is listed from the start.
func begin_journey(run: SaveData) -> void:
	run.journey = SaveManager.new_journey()
	start_run(run)
	save_game(SaveEntry.Kind.AUTO)
	pass

# Ends the live journey for good, its Dreamer fallen on Dusk: none of its saves loads again.
func end_journey() -> void:
	if save_data == null:
		return
	save_data.is_over = true
	SaveManager.end_journey(save_data.journey)
	pass

# Walks the party into another area (the tower, the world, a floor), saving on its own once they
# arrive there.
func cross_to(path: String) -> void:
	_crossing = true
	SceneManager.go_to(path)
	pass

# Where the party stands, the way a save names it: the scene's own word for it (`place()`), or the
# tower for a run not yet out in the world; empty where a save cannot be made.
func place_name() -> String:
	var scene: Node = get_tree().current_scene if is_inside_tree() else null
	if scene != null and scene.has_method(&"place"):
		return str(scene.call(&"place"))
	return tr(TOWER_PLACE) if save_data != null and not save_data.in_world else ""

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

# Rests everyone at the tower: every pool refilled, every wound mended, the party home.
func rest() -> void:
	save_data.rest_everyone()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeps counting play time under the pause menu too, and saves on arriving across an area.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	SceneManager.arrived.connect(_on_arrived)
	pass

# Counts the time played while the party stands somewhere a save can name (paused or not).
func _process(delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if save_data != null and not save_data.is_over and scene != null \
			and scene.has_method(&"place"):
		save_data.play_time += delta
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Saves on its own once a walk across into another area has arrived (cross_to()).
func _on_arrived(_path: String) -> void:
	if not _crossing:
		return
	_crossing = false
	autosave(true)
	pass

