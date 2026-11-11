class_name InputBuffer
extends RefCounted

# Presses kept for a short while, so one made during a move that cannot take it yet (a dash under
# way, an attack's swing, the last of a fall) fires the moment a state can. It counts physics
# ticks, not milliseconds: time slowed for a blow slows the ticks with it, so the window is never
# shortened, and a run at a fixed frame rate replays the same.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WINDOW: int = 24

# -------------------------------------------------------------------------------------------------

var _presses: Dictionary[StringName, int] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Remembers a press of an action for so many physics ticks.
func record(action: StringName, window: int = WINDOW) -> void:
	_presses[action] = Engine.get_physics_frames() + window
	pass

# Whether an action was pressed within its window, leaving the press where it is.
func has(action: StringName) -> bool:
	if not _presses.has(action):
		return false
	if Engine.get_physics_frames() > _presses[action]:
		_presses.erase(action)
		return false
	return true

# Takes a press of an action out of the buffer; whether there was one to take.
func consume(action: StringName) -> bool:
	if not has(action):
		return false
	_presses.erase(action)
	return true

# Forgets a press of one action, or every press when none is named.
func clear(action: StringName = &"") -> void:
	if action.is_empty():
		_presses.clear()
	else:
		_presses.erase(action)
	pass
