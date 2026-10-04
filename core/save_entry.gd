class_name SaveEntry
extends RefCounted

# One save on disk as the lists show it, read from its name and its file's fields alone without
# rebuilding the run (SaveManager.describe()): the journey it belongs to, how and when it was made
# (both in its name, `<kind>-<unix ms>.json`), where the party stood, who led, and how long the
# journey had been played by then.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { MANUAL, QUICK, AUTO }

const PREFIXES: Array[String] = ["save", "quick", "auto"]
const NAMES: Array[String] = ["Save", "Quick save", "Autosave"]

# -------------------------------------------------------------------------------------------------

var path: String = ""
var journey: String = ""
var kind: Kind = Kind.MANUAL
var saved_at: int = 0
var play_time: float = 0.0
var place: String = ""
var leader: String = ""
var level: int = 1
var difficulty: int = SaveData.Difficulty.TWILIGHT
var ended: bool = false
var readable: bool = true

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this save can still be loaded: it reads, and its journey has not ended.
func playable() -> bool:
	return readable and not ended

# Where the picture taken as it was made sits, beside its file.
func picture_path() -> String:
	return path.get_basename() + ".jpg"
