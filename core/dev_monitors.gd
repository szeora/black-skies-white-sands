class_name DevMonitors
extends RefCounted

# The game's own graphs in the editor's Debugger > Monitors (under Game), beside the engine's:
# a system hands over a name and a Callable that returns a number, and takes it back when it
# leaves, so no monitor outlives what it reads. Registered in a debug build only, and never in the
# editor itself, where the tool scripts run.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CATEGORY: String = "game/"

# =================================================================================================
# METHODS
# =================================================================================================

# Adds a monitor under the game's category, replacing one of the same name.
static func watch(called: String, source: Callable) -> void:
	if not OS.is_debug_build() or Engine.is_editor_hint():
		return
	var id: StringName = StringName(CATEGORY + called)
	if Performance.has_custom_monitor(id):
		Performance.remove_custom_monitor(id)
	Performance.add_custom_monitor(id, source)
	pass

# Takes a monitor back.
static func unwatch(called: String) -> void:
	var id: StringName = StringName(CATEGORY + called)
	if Performance.has_custom_monitor(id):
		Performance.remove_custom_monitor(id)
	pass
