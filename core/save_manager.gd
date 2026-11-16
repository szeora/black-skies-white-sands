extends Node

# Saves on disk, after Baldur's Gate 3: any number of them, kept in journeys, one folder for each
# journey begun from New Game (`user://saves/<journey>/`; a test run keeps its own elsewhere,
# UserData), each save a run written out as versioned JSON with a picture of the moment beside it,
# naming the game's resources by their keys (SaveKeys) and each Character by what the run changed
# on them (CharacterProgress). A save is made by hand, on the quick save key, or by the game itself
# (crossing into another area, resting); only the last few quick and automatic saves of a journey
# are kept, every one made by hand. A save of another version is refused until a step carries it
# (`_migrate()`). Every write goes through AtomicFile, so a crash mid-save leaves the save as it
# was, and a file that will not parse is read from the backup its last write kept.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const VERSION: int = 18
const OLDEST: int = 10
const QUICK_KEPT: int = 3
const AUTO_KEPT: int = 3
const PICTURE_WIDTH: int = 384
const PICTURE_QUALITY: float = 0.8

# -------------------------------------------------------------------------------------------------

var saves_root: String = UserData.path("saves")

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
	var folder: String = saves_root.path_join(save_data.journey)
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
	if not DirAccess.dir_exists_absolute(saves_root):
		return found
	var names: PackedStringArray = PackedStringArray([journey]) if not journey.is_empty() \
			else DirAccess.get_directories_at(saves_root)
	for one: String in names:
		var folder: String = saves_root.path_join(one)
		if not DirAccess.dir_exists_absolute(folder):
			continue
		var seen: PackedStringArray = []
		for file: String in DirAccess.get_files_at(folder):
			var named: String = file.trim_suffix(AtomicFile.BACKUP)
			if not _is_save_name(named) or seen.has(named):
				continue
			seen.append(named)
			found.append(describe(folder.path_join(named)))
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
	_tidy(saves_root.path_join(journey))
	pass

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

# The level a stored run's leader stands at.
func _level_of(raw: Dictionary) -> int:
	var roll: Array = raw.get("roster", []) as Array
	if roll == null or roll.is_empty() or roll[0] is not Dictionary:
		return 0
	return maxi(int((roll[0] as Dictionary).get("level", 0)), 0)

# -------------------------------------------------------------------------------------------------

# The whole run as a plain dictionary ready for JSON.
func _pack(save_data: SaveData) -> Dictionary:
	var roll: Array = []
	for one: Character in save_data.roster:
		roll.append(CharacterProgress.pack(one))
	return {
		"version": VERSION,
		"play_time": snappedf(save_data.play_time, 0.01),
		"sora": save_data.inventory.currency,
		"tower": save_data.tower_level,
		"found": Array(save_data.relics_found),
		"cleared": Array(save_data.encounters_cleared),
		"bosses": Array(save_data.bosses_beaten),
		"sites": Array(save_data.sites_found),
		"rested": [String(save_data.last_site), save_data.last_site_at.x,
				save_data.last_site_at.y],
		"abroad": save_data.in_world,
		"spot": [save_data.world_position.x, save_data.world_position.y],
		"heading": save_data.world_heading,
		"riding": save_data.world_riding,
		"pins": _pack_pins(save_data.map_pins),
		"inventory": _pack_items(save_data.inventory.items),
		"roster": roll,
		"flags": _pack_counts(save_data.flags),
		"quests": _pack_counts(save_data.quests),
		"spells": _pack_spells(save_data.spells),
		"casts": save_data.casts.duplicate(),
		"steps_open": save_data.steps_open,
		"step_grants": Array(save_data.step_grants),
		"dropped": [save_data.dropped_sora, save_data.dropped_at.x, save_data.dropped_at.y,
				save_data.dropped_at.z],
	}

# The Grimoire's pages as plain entries (Spell.packed()).
func _pack_spells(written: Array[Spell]) -> Array:
	var packed: Array = []
	for spell: Spell in written:
		packed.append(spell.packed())
	return packed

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
		if one != null:
			packed.append(one.packed())
		else:
			packed.append(null)
	return packed

# -------------------------------------------------------------------------------------------------

# A stored run brought to the game's own format, or nothing when its version is not one the game
# reads: a copy raised one version at a time until it reaches `VERSION`. Version 10 named the
# game's resources by their paths; 11 names them by their keys; 12 keeps Identities and the web of
# principia instead of classes and archetypes, and all four pools; 13 adds the leader's weapon (a
# save of 12 has none, and nobody but the leader keeps their rings: GameState); 14 adds the
# Grimoire's spells and the four slots they are cast from (a save of 13 has none); 15 is the action
# game's (Roberto, November 2026): the Sora a fall left behind and where, and nothing of the fight
# of turns, the difficulty, scars, experience or a journey ended for good. What 15 adds reads as
# its default where a save lacks it, and what it dropped is not read, so a save of 14 is carried by
# its number alone. 16 gives a spell its base (Roberto, November 2026): a name, a Shape and
# an element. A spell of 15 has none of them and is read as the shape its first Principium
# made then (`Spell.unpacked()`), so a save of 15 too is carried by its number alone. 17 keeps
# the sites found to rest at, the last rested at and the bosses beaten for good; a save of 16
# has none, reads as having rested at the Tower, and has a boss it beat kept when the world
# meets the band again (`Overworld._adopt()`), so it too is carried by its number alone. 18
# puts the start's sword in the hand of a leader who holds none and has none in the bag
# (`_arm_leader()`): a journey begun from New Game before it had lost the sword.
func _migrate(raw: Dictionary) -> Dictionary:
	if not readable(raw):
		return {}
	var carried: Dictionary = raw.duplicate(true)
	if int(carried.get("version", 0)) == 10:
		var roll: Array = []
		for entry: Variant in carried.get("roster", []):
			roll.append(CharacterProgress.carried_forward(entry as Dictionary)
					if entry is Dictionary else entry)
		carried["roster"] = roll
		carried["inventory"] = CharacterProgress.carried_items(carried.get("inventory", []))
		carried["version"] = 11
	if int(carried.get("version", 0)) == 11:
		var roll: Array = []
		for entry: Variant in carried.get("roster", []):
			roll.append(CharacterProgress.carried_to_identities(entry as Dictionary)
					if entry is Dictionary else entry)
		carried["roster"] = roll
		carried["version"] = 12
	if int(carried.get("version", 0)) == 12:
		carried["version"] = 13
	if int(carried.get("version", 0)) == 13:
		carried["spells"] = []
		carried["casts"] = []
		carried["version"] = 14
	if int(carried.get("version", 0)) == 14:
		carried["version"] = 15
	if int(carried.get("version", 0)) == 15:
		carried["version"] = 16
	if int(carried.get("version", 0)) == 16:
		carried["version"] = 17
	if int(carried.get("version", 0)) == 17:
		_arm_leader(carried)
		carried["version"] = 18
	return carried

# Puts the start's sword in the hand of a stored run's leader who holds no weapon and whose bag
# holds none either (Roberto, November 2026: the player starts with the sword); New Game's
# Dreamer took the leader's place without it until version 18.
func _arm_leader(raw: Dictionary) -> void:
	var roll: Array = raw.get("roster", []) as Array
	if roll.is_empty() or not roll[0] is Dictionary:
		return
	var chief: Dictionary = roll[0] as Dictionary
	if Item.unpacked(chief.get("weapon", null)) != null:
		return
	for entry: Variant in raw.get("inventory", []) as Array:
		var held: Item = Item.unpacked(entry)
		if held != null and held.article is Weapon:
			return
	chief["weapon"] = Item.of(load(GameState.START_WEAPON) as Article).packed()
	pass

# -------------------------------------------------------------------------------------------------

# Rebuilds a run from a migrated dictionary, or null if it cannot be read.
func _unpack(given: Dictionary) -> SaveData:
	var raw: Dictionary = _migrate(given)
	if raw.is_empty():
		return null
	var made: SaveData = SaveData.new()
	made.play_time = maxf(float(raw.get("play_time", 0.0)), 0.0)
	made.inventory = Inventory.new()
	made.inventory.currency = int(raw.get("sora", 0))
	made.inventory.items = _unpack_items(raw.get("inventory", []))
	made.tower_level = int(raw.get("tower", 1))
	made.in_world = bool(raw.get("abroad", false))
	var at: Array = raw.get("spot", [0.0, 0.0]) as Array
	made.world_position = Vector2(float(at[0]), float(at[1])) if at.size() == 2 else Vector2.ZERO
	made.world_heading = float(raw.get("heading", 0.0))
	made.world_riding = bool(raw.get("riding", false))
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
	made.bosses_beaten = _unpack_keys(raw.get("bosses", []))
	made.sites_found = _unpack_keys(raw.get("sites", []))
	var rested: Array = raw.get("rested", []) as Array
	if rested != null and rested.size() == 3 and not str(rested[0]).is_empty():
		made.last_site = StringName(str(rested[0]))
		made.last_site_at = Vector2(float(rested[1]), float(rested[2]))
	made.flags = _unpack_counts(raw.get("flags", {}))
	made.quests = _unpack_counts(raw.get("quests", {}))
	var roll: Array[Character] = []
	for entry: Variant in raw.get("roster", []):
		var one: Character = CharacterProgress.unpack(entry as Dictionary)
		if one != null:
			roll.append(one)
	made.roster = roll
	var written: Array[Spell] = []
	var pages: Dictionary[int, int] = {}
	var read: Array = raw.get("spells", []) as Array
	for index: int in range(read.size() if read != null else 0):
		var spell: Spell = Spell.unpacked(read[index])
		if spell != null:
			pages[index] = written.size()
			written.append(spell)
	made.spells = written
	var slots: Array = raw.get("casts", []) as Array
	for slot: int in range(SaveData.SPELL_SLOTS):
		var page: int = int(slots[slot]) if slots != null and slot < slots.size() \
				else SaveData.NO_SPELL
		made.casts[slot] = pages.get(page, SaveData.NO_SPELL)
	made.steps_open = clampi(int(raw.get("steps_open", Spell.STEPS_FIRST)), Spell.STEPS_FIRST,
			Spell.STEPS_MOST)
	for spell: Spell in written:
		made.steps_open = maxi(made.steps_open, spell.steps.size())
	var granted: Array[StringName] = []
	for grant: Variant in raw.get("step_grants", []):
		granted.append(StringName(str(grant)))
	made.step_grants = granted
	var left: Array = raw.get("dropped", []) as Array
	if left != null and left.size() == 4:
		made.dropped_sora = maxi(int(left[0]), 0)
		made.dropped_at = Vector3(float(left[1]), float(left[2]), float(left[3]))
	return made

# Keys kept as a list, from a stored array; anything else reads as none.
func _unpack_keys(raw: Variant) -> Array[StringName]:
	var kept: Array[StringName] = []
	if raw is Array:
		for key: Variant in raw as Array:
			kept.append(StringName(str(key)))
	return kept

# Numbers kept under keys, from a stored dictionary; anything else reads as none.
func _unpack_counts(raw: Variant) -> Dictionary[StringName, int]:
	var kept: Dictionary[StringName, int] = {}
	if raw is Dictionary:
		for key: Variant in raw as Dictionary:
			kept[StringName(str(key))] = int((raw as Dictionary)[key])
	return kept

# Rebuilds a bag of items, dropping any whose article no longer exists.
func _unpack_items(raw: Variant) -> Array[Item]:
	var roll: Array[Item] = []
	for entry: Variant in raw as Array:
		var one: Item = Item.unpacked(entry)
		if one != null:
			roll.append(one)
	return roll
