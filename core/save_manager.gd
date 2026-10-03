extends Node

# Saves on disk, after Baldur's Gate 3: any number of them, kept in journeys, one folder for each
# journey begun from New Game (`user://saves/<journey>/`), each save a run written out as
# versioned JSON with a picture of the moment beside it. A save is made by hand, on the quick
# save key, or by the game itself (crossing into another area, resting); only the last few quick
# and automatic saves of a journey are kept, every one made by hand. Older versions are carried up
# the migration ladder a step at a time. Every write goes through AtomicFile, so a crash mid-save
# leaves the save as it was, and a file that will not parse is read from the backup its last
# write kept. A journey whose Dreamer fell for good (Dusk) is ended: its saves stay listed, but
# none of them loads.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal saved(entry: SaveEntry)
signal loaded(entry: SaveEntry)

# -------------------------------------------------------------------------------------------------

const FOLDER: String = "user://saves"
const VERSION: int = 10
const OLDEST: int = 2
const OLD_SLOTS: int = 3
const ENDED_FILE: String = "ended.json"
const QUICK_KEPT: int = 3
const AUTO_KEPT: int = 3
const PICTURE_WIDTH: int = 384
const PICTURE_QUALITY: float = 0.8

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

const RENAMED_IDS: Dictionary[String, String] = {
	"leonie": "eleonora", "owen": "illyas", "morgan": "morgana", "evan": "dante",
	"rya": "pandemonica", "olga": "lunarica", "wallace": "orin", "alpachol": "theron",
	"erina": "erinna",
}
const FINAL_NAMES: Dictionary[String, String] = {
	"adam": "aeron", "eleonora": "elinor", "trevelyan": "idris", "morgana": "illyana",
	"bellanor": "belanor", "dante": "danteros", "orin": "velyar", "mistra": "mora",
	"theron": "vedomar", "erinna": "jareva", "riven": "veyrath", "neve": "naeve",
	"maelor": "eldryn", "nuria": "nyrun",
}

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
	var path: String = _save_path(folder, kind, stamp)
	while AtomicFile.exists(path):
		stamp += 1
		path = _save_path(folder, kind, stamp)
	var packed: Dictionary = _pack(save_data)
	packed["place"] = place
	if not AtomicFile.write_text(path, JSON.stringify(packed, "\t")):
		return null
	if picture != null and not picture.is_empty():
		picture.save_jpg(path.get_basename() + ".jpg", PICTURE_QUALITY)
	_prune(save_data.journey, kind)
	var entry: SaveEntry = describe(path)
	saved.emit(entry)
	return entry

# Reads a save back into a run, migrating an older format on the way, from the save's backup when
# its own file will not parse; null when neither reads or its version is out of the ladder's
# reach. The run knows its journey by the save's folder.
func load_save(path: String) -> SaveData:
	var raw: Dictionary = AtomicFile.parse_dictionary(path)
	if raw.is_empty():
		raw = AtomicFile.read_dictionary(path)
		if not raw.is_empty():
			push_warning("%s could not be read; its backup was" % path)
	if raw.is_empty():
		return null
	var from: int = int(raw.get("version", 0))
	var made: SaveData = _unpack(raw)
	if made == null:
		return null
	made.journey = _journey_of(path)
	if from < VERSION:
		push_warning("%s was read from version %d and carried to %d" % [path, from, VERSION])
	loaded.emit(describe(path))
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

# Whether a save's version sits inside the range the ladder can carry.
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
# HOOKS
# =================================================================================================

# Carries any save from the days of three slots into a journey of its own as the game starts.
func _ready() -> void:
	_adopt_slots()
	pass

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

# Carries the saves of the three old slots (`user://saves/slotN.json`) into a journey each, as
# saves made by hand at the moment they were last written.
func _adopt_slots() -> void:
	for slot: int in range(1, OLD_SLOTS + 1):
		var old: String = FOLDER.path_join("slot%d.json" % slot)
		if not AtomicFile.exists(old):
			continue
		var on_disk: String = old if FileAccess.file_exists(old) else old + AtomicFile.BACKUP
		var folder: String = FOLDER.path_join(new_journey())
		DirAccess.make_dir_recursive_absolute(folder)
		var moved: String = _save_path(folder, SaveEntry.Kind.MANUAL,
				FileAccess.get_modified_time(on_disk) * 1000)
		for tail: String in ["", AtomicFile.BACKUP]:
			if FileAccess.file_exists(old + tail):
				DirAccess.rename_absolute(old + tail, moved + tail)
		AtomicFile.remove(old)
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
	}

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
			7:
				_from_seven(kept)
			8:
				_from_eight(kept)
			9:
				_from_nine(kept)
			_:
				return {}
		kept["version"] = step + 1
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

# Version 7 to 8: the companions take the names CHARACTERS.md settled on, and those who start
# wearing a ring put it on.
func _from_seven(kept: Dictionary) -> void:
	for entry: Variant in kept.get("roster", []):
		var one: Dictionary = entry as Dictionary
		if one == null:
			continue
		one["id"] = FINAL_NAMES.get(str(one.get("id", "")), str(one.get("id", "")))
		var template: Character = Character.template(StringName(str(one["id"])))
		if one.get("ring") == null and template != null and not template.rings.is_empty():
			one["ring"] = _pack_item(template.rings[0])
	pass

# Version 8 to 9: a Character wears up to five rings, so the one ring each wore becomes the first
# of their list.
func _from_eight(kept: Dictionary) -> void:
	for entry: Variant in kept.get("roster", []):
		var one: Dictionary = entry as Dictionary
		if one == null:
			continue
		var worn: Variant = one.get("ring")
		one["rings"] = [worn] if worn != null else []
		one.erase("ring")
	pass

# Version 9 to 10, the journeys: how long the journey has been played, and where the party stood,
# unknown for a save from before, which counts from nothing and names nowhere.
func _from_nine(kept: Dictionary) -> void:
	kept["play_time"] = float(kept.get("play_time", 0.0))
	kept["place"] = str(kept.get("place", ""))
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
