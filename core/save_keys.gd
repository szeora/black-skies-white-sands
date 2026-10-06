class_name SaveKeys
extends RefCounted

# The keys a save names the game's authored resources by, rather than their paths, so a save never
# holds where a file lies: a resource's key is its file's name without the extension (the names
# the rest of the game already uses for the archetypes, the classes and the races), looked up in
# the folder its kind lives in (FOLDERS, one a Kind). Moving a kind's folder is one line here, and
# every save still loads; renaming a file renames its key, and a save naming a key no longer found
# drops what it named, as a missing path did.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { ARCHETYPE, VOCATION, RACE, ARTICLE, PORTRAIT }

# -------------------------------------------------------------------------------------------------

const FOLDERS: Array[String] = [
	"res://characters/archetypes",
	"res://characters/vocations",
	"res://characters/races",
	"res://items/library",
	"res://assets/textures/portraits",
]
const KEPT: PackedStringArray = ["tres", "res", "png", "jpg", "webp"]

# -------------------------------------------------------------------------------------------------

static var _paths: Array[Dictionary] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The key a resource is saved under: its file's name without the extension; empty for none.
static func key_of(resource: Resource) -> String:
	if resource == null or resource.resource_path.is_empty():
		return ""
	return key_of_path(resource.resource_path)

# The key a resource at a path is saved under, which is how an older save's paths are carried
# forward.
static func key_of_path(path: String) -> String:
	return path.get_file().get_basename()

# The resource of a kind saved under a key, or null when none is found.
static func find(kind: Kind, key: String) -> Resource:
	var path: String = path_of(kind, key)
	return load(path) if not path.is_empty() else null

# Where the resource of a kind saved under a key lies, or empty when none is found.
static func path_of(kind: Kind, key: String) -> String:
	_index()
	return str(_paths[kind].get(key, ""))

# Every key of a kind, for a probe to check each one is found.
static func keys(kind: Kind) -> PackedStringArray:
	_index()
	return PackedStringArray(_paths[kind].keys())

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lists every kind's folder once, each file under its key.
static func _index() -> void:
	if not _paths.is_empty():
		return
	for folder: String in FOLDERS:
		var found: Dictionary = {}
		for file: String in ResourceLoader.list_directory(folder):
			if KEPT.has(file.get_extension()):
				found[file.get_basename()] = folder.path_join(file)
		_paths.append(found)
	pass
