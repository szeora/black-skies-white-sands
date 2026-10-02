class_name AtomicFile
extends RefCounted

# Writes a file so that a crash, a full disk or a pulled plug mid-write never leaves it
# half-written: the text goes to a temporary file first, the file it replaces is kept as a backup,
# and only then does the temporary file take the real name. Reading falls back to that backup
# when the file itself is missing or does not parse. Saves and settings both go through here.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TEMPORARY: String = ".tmp"
const BACKUP: String = ".bak"

# =================================================================================================
# METHODS
# =================================================================================================

# Writes text to a path by way of a temporary file, keeping what was there as the backup, and
# says whether it landed. A failure leaves the file that was there untouched.
static func write_text(path: String, text: String) -> bool:
	var temporary: String = path + TEMPORARY
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		push_error("AtomicFile could not open %s: %s" % [temporary,
				error_string(FileAccess.get_open_error())])
		return false
	var stored: bool = file.store_string(text)
	file.close()
	if not stored:
		push_error("AtomicFile could not write %s" % temporary)
		DirAccess.remove_absolute(temporary)
		return false
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + BACKUP):
			DirAccess.remove_absolute(path + BACKUP)
		var kept: Error = DirAccess.rename_absolute(path, path + BACKUP)
		if kept != OK:
			push_error("AtomicFile could not keep %s as its backup: %s" % [path,
					error_string(kept)])
			DirAccess.remove_absolute(temporary)
			return false
	var placed: Error = DirAccess.rename_absolute(temporary, path)
	if placed != OK:
		push_error("AtomicFile could not move %s into place: %s" % [temporary,
				error_string(placed)])
		return false
	return true

# The JSON dictionary at a path, or its backup's when the file is missing or does not parse, or
# an empty dictionary when neither reads.
static func read_dictionary(path: String) -> Dictionary:
	for candidate: String in [path, path + BACKUP]:
		var found: Dictionary = AtomicFile.parse_dictionary(candidate)
		if not found.is_empty():
			return found
	return {}

# The JSON dictionary in one file, or an empty dictionary when it is missing or does not parse.
static func parse_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return raw as Dictionary if raw is Dictionary else {}

# Whether a path or its backup is on disk.
static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + BACKUP)

# Removes a file with its backup and any temporary file left from a write that never finished.
static func remove(path: String) -> void:
	for candidate: String in [path, path + BACKUP, path + TEMPORARY]:
		if FileAccess.file_exists(candidate):
			DirAccess.remove_absolute(candidate)
	pass
