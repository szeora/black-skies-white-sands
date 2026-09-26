extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal saved(slot: int)
signal loaded(slot: int)

# -------------------------------------------------------------------------------------------------

const FOLDER: String = "user://saves"
const VERSION: int = 7
const OLDEST: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# Writes a run to a slot as JSON, creating the save folder if it is missing.
func save(slot: int, save_data: SaveData) -> bool:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var file: FileAccess = FileAccess.open(_path(slot), FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(_pack(save_data), "\t"))
	file.close()
	saved.emit(slot)
	return true

# Reads a slot back into a run, migrating an older format on the way.
func load_slot(slot: int) -> SaveData:
	if not FileAccess.file_exists(_path(slot)):
		return null
	var file: FileAccess = FileAccess.open(_path(slot), FileAccess.READ)
	if file == null:
		return null
	var raw: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(raw) != TYPE_DICTIONARY:
		return null
	var made: SaveData = _unpack(raw as Dictionary)
	if made != null:
		loaded.emit(slot)
	return made

# -------------------------------------------------------------------------------------------------

# Removes a slot's file.
func delete(slot: int) -> void:
	if FileAccess.file_exists(_path(slot)):
		DirAccess.remove_absolute(_path(slot))
	pass

# Whether a slot has a file at all.
func has_save(slot: int) -> bool:
	return FileAccess.file_exists(_path(slot))

# Whether a slot holds a run that can still be continued.
func is_playable(slot: int) -> bool:
	if not has_save(slot):
		return false
	var run: SaveData = load_slot(slot)
	return run != null and not run.is_over

# Whether a save's version sits inside the range the ladder can carry.
func readable(raw: Dictionary) -> bool:
	var found: int = int(raw.get("version", 0))
	return found >= OLDEST and found <= VERSION

# The one-line summary a save slot shows: who leads, the day and the difficulty.
func describe(slot: int) -> String:
	if not has_save(slot):
		return "empty"
	var run: SaveData = load_slot(slot)
	if run == null:
		return "unreadable"
	var led: String = run.roster[0].display_name if not run.roster.is_empty() else "nobody"
	if run.is_over:
		return "%s fell on day %d, the journey is over" % [led, run.day]
	return "%s, day %d, %s" % [led, run.day, SaveData.MODES[run.difficulty]]

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Map pins as pairs of floats, since JSON has no Vector2.
func _pack_pins(stuck: Array[Vector2]) -> Array:
	var rolled: Array = []
	for pin: Vector2 in stuck:
		rolled.append([pin.x, pin.y])
	return rolled

# The file path of a slot.
func _path(slot: int) -> String:
	return "%s/slot%d.json" % [FOLDER, slot]

# -------------------------------------------------------------------------------------------------

# The whole run as a plain dictionary ready for JSON.
func _pack(save_data: SaveData) -> Dictionary:
	var roll: Array = []
	for one: Character in save_data.roster:
		roll.append(_pack_record(one))
	return {
		"version": VERSION,
		"day": save_data.day,
		"experience": save_data.experience,
		"sora": save_data.inventory.currency,
		"tower": save_data.tower_level,
		"difficulty": save_data.difficulty,
		"over": save_data.is_over,
		"found": Array(save_data.relics_found),
		"cleared": Array(save_data.encounters_cleared),
		"abroad": save_data.in_world,
		"spot": [save_data.world_position.x, save_data.world_position.y],
		"pins": _pack_pins(save_data.map_pins),
		"inventory": _pack_items(save_data.inventory.items),
		"roster": roll,
	}

# A bag of items as plain dictionaries.
func _pack_items(roll: Array[Item]) -> Array:
	var packed: Array = []
	for one: Item in roll:
		packed.append(_pack_item(one))
	return packed

# One item as its article path, tier and count.
func _pack_item(one: Item) -> Variant:
	if one == null:
		return null
	return {"path": one.article.resource_path, "tier": one.tier, "count": one.count}

# Rebuilds a bag of items, dropping any whose article no longer exists.
func _unpack_items(raw: Variant) -> Array[Item]:
	var roll: Array[Item] = []
	for entry: Variant in raw as Array:
		var one: Item = _unpack_item(entry)
		if one != null:
			roll.append(one)
	return roll

# Rebuilds one item from its stored article path, tier and count.
func _unpack_item(raw: Variant) -> Item:
	if not raw is Dictionary:
		return null
	var entry: Dictionary = raw as Dictionary
	var what: Article = _relink(entry.get("path", "")) as Article
	if what == null:
		return null
	return Item.of(what, int(entry.get("tier", 1)), int(entry.get("count", 1)))

# One Character as a dictionary; the Dreamer also stores what no template can supply.
func _pack_record(one: Character) -> Dictionary:
	var marks: Array = []
	for scar: Scar in one.scars:
		marks.append({"name": scar.display_name, "attribute": int(scar.attribute)})
	var packed: Dictionary = {
		"id": String(one.id),
		"party": one.in_party,
		"level": one.level,
		"hurt": one.hurt,
		"spent": one.spent,
		"strain": one.strain,
		"scars": marks,
		"archetypes": _paths(one.archetypes),
		"traits": _keys(one.traits),
		"points": _pack_points(one.points),
		"ring": _pack_item(one.ring),
		"vocation": one.vocation.resource_path if one.vocation != null else "",
	}
	if one.immortal():
		packed["name"] = one.display_name
		packed["face"] = one.portrait.resource_path if one.portrait != null else ""
		packed["gender"] = one.gender
		packed["race"] = one.race.resource_path
	return packed

# The attribute points a Character has put in as they levelled, as four numbers.
func _pack_points(points: Attributes) -> Array:
	if points == null:
		return [0, 0, 0, 0]
	return [points.strength, points.dexterity, points.intellect, points.psyche]

# Trait keys as strings.
func _keys(roll: Array[Trait]) -> Array:
	var found: Array = []
	for one: Trait in roll:
		found.append(String(one.key))
	return found

# Resource paths as strings.
func _paths(roll: Array) -> Array:
	var found: Array = []
	for one: Resource in roll:
		found.append(one.resource_path)
	return found

# Loads a resource by stored path, or null if nothing is there any more.
func _relink(path: Variant) -> Resource:
	var found: String = str(path)
	return load(found) if not found.is_empty() and ResourceLoader.exists(found) else null

# -------------------------------------------------------------------------------------------------

# Carries a save up the version ladder a step at a time, refusing what it cannot reach.
func _migrate(raw: Dictionary) -> Dictionary:
	if not readable(raw):
		return {}
	var kept: Dictionary = raw.duplicate(true)
	while int(kept.get("version", 0)) < VERSION:
		var step: int = int(kept.get("version", 0))
		match step:
			2:
				_from_two(kept)
			3:
				_from_three(kept)
			4:
				_from_four(kept)
			5:
				_from_five(kept)
			6:
				_from_six(kept)
			_:
				return {}
		kept["version"] = step + 1
		push_warning("Save read from version %d, carried to %d" % [step, step + 1])
	return kept

# Version 2 to 3: fragments became Sora, and the satchel became the inventory.
func _from_two(kept: Dictionary) -> void:
	kept["sora"] = int(kept.get("sora", kept.get("fragments", 0)))
	kept["inventory"] = kept.get("inventory", kept.get("satchel", []))
	kept["experience"] = int(kept.get("experience", 0))
	for entry: Variant in kept.get("roster", []):
		var one: Dictionary = entry as Dictionary
		if one == null:
			continue
		one["archetypes"] = one.get("archetypes", [])
		one["traits"] = one.get("traits", [])
	pass

const MOVED_FOLDERS: Dictionary[String, String] = {
	"res://units/tactics/": "res://battle/tactics/",
	"res://units/nightmares/": "res://characters/nightmares/",
	"res://units/archetypes/": "res://characters/archetypes/",
	"res://units/conditions/": "res://characters/conditions/",
	"res://units/passives/": "res://characters/passives/",
	"res://units/races/": "res://characters/races/",
	"res://units/roster/": "res://characters/roster/",
	"res://units/traits/": "res://characters/traits/",
	"res://units/vocations/": "res://characters/vocations/",
	"res://units/": "res://characters/",
	"res://articles/": "res://items/",
	"res://art/portraits/": "res://assets/textures/portraits/",
	"res://art/placeholder/": "res://assets/textures/placeholder/",
}

# Version 4 to 5: rewrites every stored resource path to where the regroup moved it.
func _from_four(kept: Dictionary) -> void:
	kept["inventory"] = _moved_items(kept.get("inventory", []))
	for entry: Variant in kept.get("roster", []):
		var one: Dictionary = entry as Dictionary
		if one == null:
			continue
		for key: String in ["face", "race", "vocation"]:
			if one.has(key):
				one[key] = _moved(str(one[key]))
		if one.has("archetypes"):
			var paths: Array = []
			for path: Variant in one["archetypes"]:
				paths.append(_moved(str(path)))
			one["archetypes"] = paths
		if one.has("armaments"):
			one["armaments"] = _moved_items(one["armaments"])
		for key: String in ["armor", "amulet"]:
			if one.get(key) is Dictionary:
				one[key] = _moved_item(one[key] as Dictionary)
	pass

# Version 5 to 6: the Dreamer's gender, which until then only the face picked at the start stood
# for.
func _from_five(kept: Dictionary) -> void:
	for entry: Variant in kept.get("roster", []):
		var one: Dictionary = entry as Dictionary
		if one != null and one.has("race"):
			one["gender"] = Character.Gender.FEMALE if str(one.get("face", "")).contains("female") \
					else Character.Gender.MALE
	pass

const RENAMED_IDS: Dictionary[String, String] = {
	"leonie": "eleonora", "owen": "illyas", "morgan": "morgana", "evan": "dante",
	"rya": "pandemonica", "olga": "lunarica", "wallace": "orin", "alpachol": "theron",
	"erina": "erinna",
}

# Version 6 to 7, the rework: the companions renamed, armaments, armor and amulets gone (armament
# and armor come with a Character now, and a ring is the only thing worn), and every level taken
# again, since a level is now a point put into an attribute rather than a trait from the old tree.
func _from_six(kept: Dictionary) -> void:
	for entry: Variant in kept.get("roster", []):
		var one: Dictionary = entry as Dictionary
		if one == null:
			continue
		one["id"] = RENAMED_IDS.get(str(one.get("id", "")), str(one.get("id", "")))
		for key: String in ["armaments", "armor", "amulet"]:
			one.erase(key)
		one["level"] = 1
		one["traits"] = []
		one["points"] = [0, 0, 0, 0]
		one["ring"] = null
	pass

# Rewrites the stored article paths of a bag of items.
func _moved_items(raw: Variant) -> Array:
	var roll: Array = []
	for entry: Variant in raw as Array:
		roll.append(_moved_item(entry as Dictionary) if entry is Dictionary else entry)
	return roll

# Rewrites one item's stored article path.
func _moved_item(one: Dictionary) -> Dictionary:
	if one.has("path"):
		one["path"] = _moved(str(one["path"]))
	return one

# The path a file moved to, or the path unchanged if no folder matched.
func _moved(path: String) -> String:
	for old: String in MOVED_FOLDERS:
		if path.begins_with(old):
			return MOVED_FOLDERS[old] + path.substr(old.length())
	return path

# Version 3 to 4: map pins, and where the party stood in the world.
func _from_three(kept: Dictionary) -> void:
	kept["pins"] = kept.get("pins", [])
	kept["abroad"] = bool(kept.get("abroad", false))
	kept["spot"] = kept.get("spot", [0.0, 0.0])
	for entry: Variant in kept.get("roster", []):
		var one: Dictionary = entry as Dictionary
		if one == null:
			continue
		one["hurt"] = int(one.get("hurt", 0))
		one["spent"] = int(one.get("spent", 0))
		one["strain"] = int(one.get("strain", 0))
	pass

# Rebuilds a run from a migrated dictionary, or null if it cannot be read.
func _unpack(given: Dictionary) -> SaveData:
	var raw: Dictionary = _migrate(given)
	if raw.is_empty():
		return null
	var made: SaveData = SaveData.new()
	made.day = int(raw.get("day", 1))
	made.experience = int(raw.get("experience", 0))
	made.inventory = Inventory.new()
	made.inventory.currency = int(raw.get("sora", 0))
	made.inventory.items = _unpack_items(raw.get("inventory", []))
	made.tower_level = int(raw.get("tower", 1))
	made.difficulty = clampi(int(raw.get("difficulty", SaveData.Difficulty.TWILIGHT)), 0,
			SaveData.MODES.size() - 1) as SaveData.Difficulty
	made.is_over = bool(raw.get("over", false))
	made.in_world = bool(raw.get("abroad", false))
	var at: Array = raw.get("spot", [0.0, 0.0]) as Array
	made.world_position = Vector2(float(at[0]), float(at[1])) if at.size() == 2 else Vector2.ZERO
	var stuck: Array[Vector2] = []
	for pin: Variant in raw.get("pins", []):
		var pair: Array = pin as Array
		if pair != null and pair.size() == 2:
			stuck.append(Vector2(float(pair[0]), float(pair[1])))
	made.map_pins = stuck
	var kept_found: Array[StringName] = []
	for key: Variant in raw.get("found", []):
		kept_found.append(StringName(str(key)))
	made.relics_found = kept_found
	var kept_clear: Array[StringName] = []
	for key: Variant in raw.get("cleared", []):
		kept_clear.append(StringName(str(key)))
	made.encounters_cleared = kept_clear
	var roll: Array[Character] = []
	for entry: Variant in raw.get("roster", []):
		var one: Character = _unpack_record(entry as Dictionary)
		if one != null:
			roll.append(one)
	made.roster = roll
	return made

# Rebuilds one Character, from its template unless it is the Dreamer.
func _unpack_record(raw: Dictionary) -> Character:
	var id: StringName = StringName(str(raw.get("id", "")))
	var made: Character = null
	if raw.has("race"):
		made = Character.new()
		made.id = id
		made.display_name = str(raw.get("name", ""))
		made.cognomen = Character.DREAMER_COGNOMEN
		made.portrait = _relink(raw.get("face", "")) as Texture2D
		made.gender = clampi(int(raw.get("gender", Character.Gender.FEMALE)), 0,
				Character.Gender.size() - 1) as Character.Gender
		made.race = _relink(raw.get("race", "")) as Race
		made.tree = load(Character.DREAMER_TREE) as TraitTree
	else:
		var template: Character = Character.template(id)
		if template == null:
			return null
		made = template.copied()
	made.in_party = bool(raw.get("party", false))
	made.level = int(raw.get("level", 1))
	made.hurt = int(raw.get("hurt", 0))
	made.spent = int(raw.get("spent", 0))
	made.strain = int(raw.get("strain", 0))
	var paths: Array[Archetype] = []
	for path: Variant in raw.get("archetypes", []):
		var one: Archetype = _relink(path) as Archetype
		if one != null:
			paths.append(one)
	made.archetypes = paths
	var picks: Array[Trait] = []
	for key: Variant in raw.get("traits", []):
		var one: Trait = made.tree.find(StringName(str(key))) if made.tree != null else null
		if one != null:
			picks.append(one)
	made.traits = picks
	var kind: Vocation = _relink(raw.get("vocation", "")) as Vocation
	if kind != null:
		made.vocation = kind
	made.ring = _unpack_item(raw.get("ring"))
	var spent: Array = raw.get("points", [0, 0, 0, 0]) as Array
	if spent != null and spent.size() == 4:
		made.points = Attributes.rolled(int(spent[0]), int(spent[1]), int(spent[2]),
				int(spent[3]))
	var marks: Array[Scar] = []
	for entry: Variant in raw.get("scars", []):
		var mark: Dictionary = entry as Dictionary
		marks.append(Scar.taken(str(mark.get("name", "Wound")),
				int(mark.get("attribute", 0)) as Attributes.Kind))
	made.scars = marks
	return made
