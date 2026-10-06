extends Node

# Saves on disk, after Baldur's Gate 3: any number of them, kept in journeys, one folder for each
# journey begun from New Game (`user://saves/<journey>/`), each save a run written out as
# versioned JSON with a picture of the moment beside it. A save is made by hand, on the quick
# save key, or by the game itself (crossing into another area, resting); only the last few quick
# and automatic saves of a journey are kept, every one made by hand. A save of another version is
# refused until a step carries it (`_migrate()`). Every write goes through AtomicFile, so a crash
# mid-save leaves the save as it was, and a file that will not parse is read from the backup its
# last write kept. A journey whose Dreamer fell for good (Dusk) is ended: its saves stay listed,
# but none of them loads.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FOLDER: String = "user://saves"
const VERSION: int = 10
const OLDEST: int = 10
const ENDED_FILE: String = "ended.json"
const QUICK_KEPT: int = 3
const AUTO_KEPT: int = 3
const PICTURE_WIDTH: int = 384
const PICTURE_QUALITY: float = 0.8

# -------------------------------------------------------------------------------------------------

var _known: Dictionary[String, SaveEntry] = {}
var _known_times: Dictionary[String, int] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# A fresh journey's name: the moment it began, and a random tail so two begun at once differ.
func new_journey() -> String:
	return "%x%04x" % [int(Time.get_unix_time_from_system() * 1000.0), randi() % 0x10000]

# Writes a run as a new save of its journey (giving it one when it has none), with where the party
# stands and a picture of the moment, then lets go of the oldest quick or automatic saves past the
# few kept; the save as the lists show it, or null when the write failed (and nothing changed).
func save(save_data: SaveData, kind: SaveEntry.Kind, place: String,
		picture: Image = null) -> SaveEntry:
	if save_data.journey.is_empty():
		save_data.journey = new_journey()
	var folder: String = FOLDER.path_join(save_data.journey)
	DirAccess.make_dir_recursive_absolute(folder)
	var stamp: int = int(Time.get_unix_time_from_system() * 1000.0)
	while _stamp_taken(folder, stamp):
		stamp += 1
	var path: String = _save_path(folder, kind, stamp)
	var packed: Dictionary = _pack(save_data)
	packed["place"] = place
	if not AtomicFile.write_text(path, JSON.stringify(packed, "\t")):
		return null
	if picture != null and not picture.is_empty():
		picture.save_jpg(path.get_basename() + ".jpg", PICTURE_QUALITY)
	_prune(save_data.journey, kind)
	return describe(path)

# Reads a save back into a run, from the save's backup when its own file will not parse; null
# when neither reads or its version is not one the game reads. The run knows its journey by the
# save's folder.
func load_save(path: String) -> SaveData:
	var raw: Dictionary = AtomicFile.parse_dictionary(path)
	if raw.is_empty():
		raw = AtomicFile.read_dictionary(path)
		if not raw.is_empty():
			push_warning("%s could not be read; its backup was" % path)
	if raw.is_empty():
		return null
	var made: SaveData = _unpack(raw)
	if made == null:
		return null
	made.journey = _journey_of(path)
	return made

# -------------------------------------------------------------------------------------------------

# Every save of one journey, or of every journey when none is named, newest first. A save whose
# file is gone but whose backup is not (a write cut off at the rename) is listed by its backup.
func entries(journey: String = "") -> Array[SaveEntry]:
	var found: Array[SaveEntry] = []
	if not DirAccess.dir_exists_absolute(FOLDER):
		return found
	var names: PackedStringArray = PackedStringArray([journey]) if not journey.is_empty() \
			else DirAccess.get_directories_at(FOLDER)
	for one: String in names:
		var folder: String = FOLDER.path_join(one)
		if not DirAccess.dir_exists_absolute(folder):
			continue
		var ended: bool = FileAccess.file_exists(folder.path_join(ENDED_FILE))
		var seen: PackedStringArray = []
		for file: String in DirAccess.get_files_at(folder):
			var named: String = file.trim_suffix(AtomicFile.BACKUP)
			if not _is_save_name(named) or seen.has(named):
				continue
			seen.append(named)
			var entry: SaveEntry = describe(folder.path_join(named))
			entry.ended = entry.ended or ended
			found.append(entry)
	found.sort_custom(func(a: SaveEntry, b: SaveEntry) -> bool: return a.saved_at > b.saved_at)
	return found

# Every journey with a save in it, the one played most recently first.
func journeys() -> PackedStringArray:
	var found: PackedStringArray = []
	for entry: SaveEntry in entries():
		if not found.has(entry.journey):
			found.append(entry.journey)
	return found

# The newest save that can still be loaded, of one journey or of any, of one kind or of any (a
# negative kind); null when there is none.
func latest(journey: String = "", kind: int = -1) -> SaveEntry:
	for entry: SaveEntry in entries(journey):
		if entry.playable() and (kind < 0 or entry.kind == kind):
			return entry
	return null

# One save as the lists show it, from its name and its file's fields alone (its backup's, when its
# own file will not parse), loading none of the resources a run is rebuilt from; remembered until
# the file changes.
func describe(path: String) -> SaveEntry:
	var on_disk: String = path if FileAccess.file_exists(path) else path + AtomicFile.BACKUP
	var changed: int = _stamp_of(on_disk)
	if _known.has(path) and _known_times.get(path, -1) == changed:
		return _known[path]
	var entry: SaveEntry = SaveEntry.new()
	entry.path = path
	entry.journey = _journey_of(path)
	var parts: PackedStringArray = path.get_file().get_basename().split("-")
	entry.kind = maxi(SaveEntry.PREFIXES.find(parts[0]), 0) as SaveEntry.Kind
	entry.saved_at = int(parts[1]) if parts.size() > 1 and parts[1].is_valid_int() \
			else FileAccess.get_modified_time(on_disk) * 1000
	var raw: Dictionary = _migrate(AtomicFile.read_dictionary(path))
	entry.readable = not raw.is_empty()
	if entry.readable:
		entry.play_time = float(raw.get("play_time", 0.0))
		entry.place = str(raw.get("place", ""))
		entry.leader = _leader_name(raw)
		entry.level = _level_of(raw)
		entry.difficulty = clampi(int(raw.get("difficulty", SaveData.Difficulty.TWILIGHT)), 0,
				SaveData.MODES.size() - 1)
		entry.ended = bool(raw.get("over", false))
	entry.ended = entry.ended or is_ended(entry.journey)
	_known[path] = entry
	_known_times[path] = changed
	return entry

# Whether a save's version is one the game reads, from `OLDEST` to its own.
func readable(raw: Dictionary) -> bool:
	var found: int = int(raw.get("version", 0))
	return found >= OLDEST and found <= VERSION

# -------------------------------------------------------------------------------------------------

# Removes a save: its file, its backup, anything a write left behind and its picture; and its
# journey's folder once no save is left in it.
func delete(path: String) -> void:
	AtomicFile.remove(path)
	var picture: String = path.get_basename() + ".jpg"
	if FileAccess.file_exists(picture):
		DirAccess.remove_absolute(picture)
	_known.erase(path)
	_known_times.erase(path)
	_tidy(path.get_base_dir())
	pass

# Removes a whole journey: every save of it, and its folder.
func delete_journey(journey: String) -> void:
	if journey.is_empty():
		return
	for entry: SaveEntry in entries(journey):
		delete(entry.path)
	_tidy(FOLDER.path_join(journey))
	pass

# Ends a journey for good, its Dreamer fallen on Dusk: every save of it stays listed, and none of
# them loads again.
func end_journey(journey: String) -> void:
	if journey.is_empty():
		return
	var folder: String = FOLDER.path_join(journey)
	DirAccess.make_dir_recursive_absolute(folder)
	AtomicFile.write_text(folder.path_join(ENDED_FILE), JSON.stringify({"ended": true}))
	_known.clear()
	_known_times.clear()
	pass

# Whether a journey has ended.
func is_ended(journey: String) -> bool:
	return not journey.is_empty() \
			and FileAccess.file_exists(FOLDER.path_join(journey).path_join(ENDED_FILE))

# -------------------------------------------------------------------------------------------------

# A picture of what the viewport last drew, shrunk for a list row; null where nothing is drawn
# (a headless run). Taken before a menu shows, it is the world without it.
func capture(view: Viewport) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var shot: Image = view.get_texture().get_image()
	if shot == null or shot.is_empty():
		return null
	shot.resize(PICTURE_WIDTH, roundi(float(PICTURE_WIDTH) * shot.get_height()
			/ float(shot.get_width())), Image.INTERPOLATE_BILINEAR)
	return shot

# The picture a save was made with, or null when it has none.
func picture_of(entry: SaveEntry) -> Texture2D:
	var at: String = entry.picture_path()
	if not FileAccess.file_exists(at):
		return null
	var image: Image = Image.load_from_file(at)
	return ImageTexture.create_from_image(image) if image != null and not image.is_empty() \
			else null

# =================================================================================================
# OPERATIONS
# =================================================================================================

# What tells one version of a file from the next: when it last changed, to the second, and its
# length, since a file written twice inside a second keeps the same time; 0 for none.
func _stamp_of(path: String) -> int:
	if not FileAccess.file_exists(path):
		return 0
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	var length: int = file.get_length() if file != null else 0
	return FileAccess.get_modified_time(path) * 1000003 + length

# Whether a save of any kind in a journey's folder already carries a moment, which orders the
# list: two saves made in the same millisecond, say a quick one and an automatic one, must not
# share it.
func _stamp_taken(folder: String, stamp: int) -> bool:
	for kind: int in SaveEntry.Kind.values():
		if AtomicFile.exists(_save_path(folder, kind as SaveEntry.Kind, stamp)):
			return true
	return false

# The file a save of a kind made at a moment takes in a journey's folder.
func _save_path(folder: String, kind: SaveEntry.Kind, stamp: int) -> String:
	return folder.path_join("%s-%d.json" % [SaveEntry.PREFIXES[kind], stamp])

# Whether a file name is a save's: a kind, a moment, and JSON.
func _is_save_name(file: String) -> bool:
	if file.get_extension() != "json":
		return false
	var parts: PackedStringArray = file.get_basename().split("-")
	return parts.size() == 2 and SaveEntry.PREFIXES.has(parts[0]) and parts[1].is_valid_int()

# The journey a save belongs to: its folder's name.
func _journey_of(path: String) -> String:
	return path.get_base_dir().get_file()

# Lets go of a journey's oldest saves of a kind past the few kept; every save made by hand stays.
func _prune(journey: String, kind: SaveEntry.Kind) -> void:
	var kept: int = QUICK_KEPT if kind == SaveEntry.Kind.QUICK \
			else (AUTO_KEPT if kind == SaveEntry.Kind.AUTO else -1)
	if kept < 0:
		return
	var same: Array[SaveEntry] = entries(journey).filter(func(entry: SaveEntry) -> bool:
			return entry.kind == kind)
	for index: int in range(kept, same.size()):
		delete(same[index].path)
	pass

# Removes a journey's folder once no save is left in it, with whatever else it held.
func _tidy(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for file: String in DirAccess.get_files_at(folder):
		if _is_save_name(file.trim_suffix(AtomicFile.BACKUP)):
			return
	for file: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	pass

# The name of whoever leads a stored run: the Dreamer's own, or a companion template's.
func _leader_name(raw: Dictionary) -> String:
	var roll: Array = raw.get("roster", []) as Array
	if roll.is_empty() or roll[0] is not Dictionary:
		return tr("nobody")
	var first: Dictionary = roll[0] as Dictionary
	if first.has("name"):
		return str(first["name"])
	var template: Character = Character.template(StringName(str(first.get("id", ""))))
	return template.display_name if template != null else tr("nobody")

# The party level a stored run's experience buys.
func _level_of(raw: Dictionary) -> int:
	var probe: SaveData = SaveData.new()
	probe.experience = int(raw.get("experience", 0))
	return probe.party_level()

# -------------------------------------------------------------------------------------------------

# The whole run as a plain dictionary ready for JSON.
func _pack(save_data: SaveData) -> Dictionary:
	var roll: Array = []
	for one: Character in save_data.roster:
		roll.append(_pack_record(one))
	return {
		"version": VERSION,
		"play_time": snappedf(save_data.play_time, 0.01),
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
		"flags": _pack_counts(save_data.flags),
		"quests": _pack_counts(save_data.quests),
	}

# Numbers kept under keys as a plain dictionary of strings to numbers.
func _pack_counts(kept: Dictionary[StringName, int]) -> Dictionary:
	var packed: Dictionary = {}
	for key: StringName in kept:
		packed[String(key)] = kept[key]
	return packed

# Map pins as pairs of floats, since JSON has no Vector2.
func _pack_pins(stuck: Array[Vector2]) -> Array:
	var rolled: Array = []
	for pin: Vector2 in stuck:
		rolled.append([pin.x, pin.y])
	return rolled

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
		"strain": one.strain,
		"scars": marks,
		"archetypes": _paths(one.archetypes),
		"traits": _keys(one.traits),
		"points": _pack_points(one.points),
		"rings": _pack_items(one.rings),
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

# -------------------------------------------------------------------------------------------------

# A stored run brought to the game's own format, or nothing when its version is not one the game
# reads. No older format is carried today: when the format next changes, the step that carries
# version 10 forward goes here, raising a copy one version at a time until it reaches `VERSION`.
func _migrate(raw: Dictionary) -> Dictionary:
	if not readable(raw):
		return {}
	return raw.duplicate(true)

# -------------------------------------------------------------------------------------------------

# Rebuilds a run from a migrated dictionary, or null if it cannot be read.
func _unpack(given: Dictionary) -> SaveData:
	var raw: Dictionary = _migrate(given)
	if raw.is_empty():
		return null
	var made: SaveData = SaveData.new()
	made.experience = int(raw.get("experience", 0))
	made.play_time = maxf(float(raw.get("play_time", 0.0)), 0.0)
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
	made.flags = _unpack_counts(raw.get("flags", {}))
	made.quests = _unpack_counts(raw.get("quests", {}))
	var roll: Array[Character] = []
	for entry: Variant in raw.get("roster", []):
		var one: Character = _unpack_record(entry as Dictionary)
		if one != null:
			roll.append(one)
	made.roster = roll
	return made

# Numbers kept under keys, from a stored dictionary; anything else reads as none.
func _unpack_counts(raw: Variant) -> Dictionary[StringName, int]:
	var kept: Dictionary[StringName, int] = {}
	if raw is Dictionary:
		for key: Variant in raw as Dictionary:
			kept[StringName(str(key))] = int((raw as Dictionary)[key])
	return kept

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
	var worn: Array[Item] = []
	for entry: Variant in raw.get("rings", []) as Array:
		var item: Item = _unpack_item(entry)
		if item != null and worn.size() < Character.RING_SLOTS:
			worn.append(item)
	made.rings = worn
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

# Loads a resource by stored path, or null if nothing is there any more.
func _relink(path: Variant) -> Resource:
	var found: String = str(path)
	return load(found) if not found.is_empty() and ResourceLoader.exists(found) else null
