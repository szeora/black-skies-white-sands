class_name HitStop
extends RefCounted

# The moment time all but stops as a blow lands, out in the world as in a fight. Holds on top of
# one another run on to the end of the last, and only the last lets time go again. Counted in
# real time, so the slowing does not stretch itself; nothing with the player's hit stop turned
# off (`Settings.hit_stop`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TIME: float = 0.06
const SCALE: float = 0.05

# -------------------------------------------------------------------------------------------------

static var _holds: int = 0

# =================================================================================================
# METHODS
# =================================================================================================

# All but stops time for a moment, for a tree's worth of game.
static func hold(tree: SceneTree, time: float = TIME) -> void:
	if tree == null or not Settings.hit_stop:
		return
	_holds += 1
	Engine.time_scale = SCALE
	tree.create_timer(time, true, false, true).timeout.connect(HitStop._let_go)
	pass

# Whether time is held right now.
static func holding() -> bool:
	return _holds > 0

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One hold ends, and time runs again once it was the last.
static func _let_go() -> void:
	_holds = maxi(_holds - 1, 0)
	if _holds == 0:
		Engine.time_scale = 1.0
	pass
