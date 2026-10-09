class_name UserData
extends RefCounted

# Where the player's own files are kept: under `user://`, or under the folder a test run names
# in its place (the `BSWS_USER_ROOT` environment variable, which tests/run.sh and tests/look.sh
# set to a scratch folder of their own; read in a debug build only). A probe or a look therefore
# never reads, writes or puts back the player's saves and settings: it cannot leave a journey
# of its own on their title, and a save the player makes while one runs is never undone.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ROOT_VARIABLE: String = "BSWS_USER_ROOT"
const PLAYER_ROOT: String = "user://"

# =================================================================================================
# METHODS
# =================================================================================================

# The path of one of the player's files or folders, by its name under the root.
static func path(file: String) -> String:
	return root().path_join(file)

# The folder the player's files are kept under: a test run's own when it names one.
static func root() -> String:
	var asked: String = OS.get_environment(ROOT_VARIABLE) if OS.is_debug_build() else ""
	return PLAYER_ROOT if asked.is_empty() else asked

# Whether the files are a test run's own and not the player's.
static func sandboxed() -> bool:
	return root() != PLAYER_ROOT
