extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const START: String = "res://core/library/start.tres"
const START_WEAPON: String = "res://items/library/iron_sword.tres"
const START_SPELLS: Array[Array] = [
	[&"bolt", &"revocation"], [&"circle", &"calamity"],
	[&"wave", &"divergence"], [&"glyph", &"convergence", &"perpetuity"],
]
const RACES: Array[String] = ["human", "faerie", "daemon", "leshy", "dragon", "colossus",
		"revenant", "wyrm", "triton", "celestial"]
const DREAMER: String = "res://characters/races/dreamer.tres"
const ROOMS: Array[String] = ["second", "third", "fourth"]
const TOWER_PLACE: String = "The Tower"
const AUTOSAVE_GAP: float = 30.0

# -------------------------------------------------------------------------------------------------

var save_data: SaveData = null

var _last_autosave: int = -1

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a run as the live one, its party no larger than a party is, its equipment the
# leader's alone and everyone at the leader's level.
func start_run(run: SaveData) -> void:
	save_data = run
	save_data.trim_party()
	save_data.strip_companions()
	save_data.match_levels()
	pass

# A fresh run from the starting template, with the roster copied so edits stay local: the
# Dreamer and the two who set out with them (Aeron and Gwendolyn, for now), all three
# marching. Everyone else is met out in the world (Roberto, November 2026), unless the whole
# roster is asked for (`everyone`, for what must be tried with all of them). The leader starts
# with the placeholder sword and, for this developmental phase, four placeholder spells
# (`START_SPELLS`: each its shape, then its steps) written in the Grimoire and set in its
# four slots.
func new_run(everyone: bool = false) -> SaveData:
	var run: SaveData = load(START) as SaveData
	if run == null:
		return SaveData.new()
	var made: SaveData = run.duplicate(true) as SaveData
	var roll: Array[Character] = []
	for one: Character in run.roster:
		if roll.size() >= SaveData.PARTY_SIZE and not everyone:
			break
		var joined: Character = one.copied()
		joined.in_party = roll.size() < SaveData.PARTY_SIZE
		roll.append(joined)
	made.roster = roll
	if not roll.is_empty():
		roll[0].weapon = Item.of(load(START_WEAPON) as Article)
	for written: Array in START_SPELLS:
		var steps: Array[StringName] = []
		steps.assign(written.slice(1))
		var page: int = made.write_spell(Spell.of(Spell.Nature.OFFENSIVE, steps,
				written[0] as StringName))
		made.equip_spell(page, page)
	return made

# -------------------------------------------------------------------------------------------------

# Everyone there is to meet, the Dreamer first: the starting template's whole roster, as
# they are written, whether a journey has met them or not.
func cast() -> Array[Character]:
	var run: SaveData = load(START) as SaveData
	var found: Array[Character] = []
	if run != null:
		found.assign(run.roster)
	return found

# Whether the run may be saved now: one is live, no scene is loading, and the
# party stands somewhere a save can name.
func can_save() -> bool:
	return save_data != null and not SceneManager.busy() \
			and not place_name().is_empty()

# Writes the live run as a new save of its journey, of a kind, with a picture of the moment;
# the save, or null when there is no run or the write failed.
func save_game(kind: SaveEntry.Kind = SaveEntry.Kind.MANUAL,
		picture: Image = null) -> SaveEntry:
	if save_data == null:
		return null
	return SaveManager.save(save_data, kind, place_name(), picture)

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

# Reads a save and starts it, refusing one that will not read.
func load_save(path: String) -> bool:
	if not SaveManager.describe(path).playable():
		return false
	var found: SaveData = SaveManager.load_save(path)
	if found == null:
		return false
	start_run(found)
	return true

# Begins a new journey with a run, saving it at once so the journey is listed from the start.
func begin_journey(run: SaveData) -> void:
	run.journey = SaveManager.new_journey()
	start_run(run)
	save_game(SaveEntry.Kind.AUTO)
	pass

# Where the party stands, the way a save names it: the scene's own word for it (`place()`), or the
# tower for a run not yet out in the world; empty where a save cannot be made.
func place_name() -> String:
	var area: ExplorationArea = get_tree().current_scene as ExplorationArea \
			if is_inside_tree() else null
	if area != null:
		return area.place()
	return tr(TOWER_PLACE) if save_data != null and not save_data.in_world else ""

# Every authored tower floor.
func facilities() -> Array[TowerFloor]:
	var found: Array[TowerFloor] = []
	for key: String in ROOMS:
		var one: TowerFloor = load("res://world/tower/library/%s.tres" % key) as TowerFloor
		if one != null:
			found.append(one)
	return found

# The races the companions come from, in SOURCE.md's order.
func races() -> Array[Race]:
	var found: Array[Race] = []
	for key: String in RACES:
		var one: Race = load("res://characters/races/%s.tres" % key) as Race
		if one != null:
			found.append(one)
	return found

# A roll of Characters in rows of one race each, in SOURCE.md's order, each in the roll's own
# order; a race the list does not name gets a row after them, and anyone without a race is left
# out.
func by_race(roll: Array[Character]) -> Array[Array]:
	var order: Array[Race] = races()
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
		found.append(kin)
	return found

# The Dreamer's race resource.
func dreamer() -> Race:
	return load(DREAMER) as Race

# -------------------------------------------------------------------------------------------------

# Rests everyone at the tower: Life whole again, the party home.
func rest() -> void:
	save_data.rest_everyone()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeps counting play time under the pause menu too.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	pass

# Counts the time played while the party stands somewhere a save can name (paused or not).
func _process(delta: float) -> void:
	var scene: Node = get_tree().current_scene
	if save_data != null and scene != null \
			and scene.has_method(&"place"):
		save_data.play_time += delta
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================


