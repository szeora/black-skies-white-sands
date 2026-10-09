extends Node

# The door a test run comes in by. tests/run.sh and tests/look.sh name the script to run beside
# the game (a probe, a look) in the `BSWS_TEST_SCRIPT` environment variable, and this autoload,
# the last of them, adds it as its child once every other autoload is ready: where a probe
# registered as an autoload of its own used to stand. The project file is never edited for a
# run, so the game started from the editor while a run is under way is the plain game, and a
# run cut short leaves nothing behind in it. A run that names a window size (`SHOT_SIZE`, as
# 1600x900) is given that window first, the settings having just set the project's own. With
# nothing asked for, or outside a debug build, it does nothing.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SCRIPT_VARIABLE: String = "BSWS_TEST_SCRIPT"
const SIZE_VARIABLE: String = "SHOT_SIZE"

# =================================================================================================
# HOOKS
# =================================================================================================

# Adds the script a test run asked for, if any, named after its file.
func _ready() -> void:
	var asked: String = OS.get_environment(SCRIPT_VARIABLE)
	if asked.is_empty() or not OS.is_debug_build():
		return
	var made: GDScript = load(asked) as GDScript
	if made == null or not UserData.sandboxed():
		push_error("TestHook will not run %s: no such script, or no scratch folder named for "
				% asked + "the run's saves (%s)" % UserData.ROOT_VARIABLE)
		get_tree().quit(1)
		return
	var sized: PackedStringArray = OS.get_environment(SIZE_VARIABLE).split("x", false)
	if sized.size() == 2:
		get_window().size = Vector2i(int(sized[0]), int(sized[1]))
	var run: Node = made.new() as Node
	run.name = asked.get_file().get_basename().to_pascal_case()
	add_child(run)
	pass
