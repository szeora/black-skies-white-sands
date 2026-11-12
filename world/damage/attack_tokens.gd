class_name AttackTokens
extends RefCounted

# How many foes may be striking at the party at once: a few tokens, taken by a foe as it winds
# up and given back as its blow is over, so a pack takes turns at the party as Elden Ring's
# crowds do (and the developer's soulslike-rpg), and is not a wall of blows.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const MOST: int = 2

# -------------------------------------------------------------------------------------------------

static var _held: Array[int] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a token for whoever asks, by its instance id; false when they are all out.
static func take(holder: Object) -> bool:
	for index: int in range(_held.size() - 1, -1, -1):
		if not is_instance_id_valid(_held[index]):
			_held.remove_at(index)
	var id: int = holder.get_instance_id()
	if _held.has(id):
		return true
	if _held.size() >= MOST:
		return false
	_held.append(id)
	return true

# Gives a holder's token back.
static func give(holder: Object) -> void:
	_held.erase(holder.get_instance_id())
	pass

# How many tokens are out.
static func out() -> int:
	return _held.size()
