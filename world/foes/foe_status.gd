class_name FoeStatus
extends RefCounted

# What a foe bears for a while because of what struck it (after the status set of Roberto's
# prototype): it burns or is poisoned, losing Life on a beat; it is slowed or rooted; it is
# cursed, and takes more from every blow. A status is a key, the seconds left of it, and, for
# one that wears Life away, its beat and what a beat takes. Bearing one again keeps the longer
# time and the harder beat, never two of the same. What each kind does is `TRAITS`: a share
# of the foe's pace (`speed`) and of what a blow takes from it (`taken`); a kind with a beat
# needs no line there. The foe asks this what it bears as it steps and as it is struck, and
# is handed what its beats took each tick. Every kind and number is a placeholder of mine.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SPEED: StringName = &"speed"
const TAKEN: StringName = &"taken"
const TRAITS: Dictionary[StringName, Dictionary] = {
	&"slowed": {SPEED: 0.5},
	&"rooted": {SPEED: 0.0},
	&"cursed": {TAKEN: 1.25},
}

# -------------------------------------------------------------------------------------------------

var _left: Dictionary[StringName, float] = {}
var _beat: Dictionary[StringName, float] = {}
var _clock: Dictionary[StringName, float] = {}
var _takes: Dictionary[StringName, int] = {}
var _tints: Dictionary[StringName, Color] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Has the foe bear a status for so many seconds, shown in a colour; one that wears Life away
# takes so much every `beat` seconds. Borne already, it keeps the longer time and the more a
# beat takes.
func afflict(kind: StringName, seconds: float, beat: float = 0.0, takes: int = 0,
		tint: Color = Color.WHITE) -> void:
	if kind.is_empty() or seconds <= 0.0:
		return
	_left[kind] = maxf(_left.get(kind, 0.0), seconds)
	_beat[kind] = beat if beat > 0.0 else _beat.get(kind, 0.0)
	_takes[kind] = maxi(_takes.get(kind, 0), takes)
	_clock[kind] = _clock.get(kind, _beat[kind])
	_tints[kind] = tint
	pass

# Whether the foe bears a status.
func bears(kind: StringName) -> bool:
	return _left.has(kind)

# The statuses the foe bears, in the order they were first borne.
func kinds() -> Array[StringName]:
	var found: Array[StringName] = []
	found.assign(_left.keys())
	return found

# The colour a status borne is shown in.
func tint_of(kind: StringName) -> Color:
	return _tints.get(kind, Color.WHITE)

# How many seconds of a status are left.
func left_of(kind: StringName) -> float:
	return _left.get(kind, 0.0)

# The share of its pace the foe keeps under what it bears: the least any of them leaves.
func speed_scale() -> float:
	var share: float = 1.0
	for kind: StringName in _left:
		share = minf(share, float(TRAITS.get(kind, {}).get(SPEED, 1.0)))
	return share

# How many times over a blow takes from the foe under what it bears: the most any of them has.
func taken_scale() -> float:
	var share: float = 1.0
	for kind: StringName in _left:
		share = maxf(share, float(TRAITS.get(kind, {}).get(TAKEN, 1.0)))
	return share

# Runs every status on a tick, lets go of those whose time is up, and gives the Life their
# beats took in it.
func advance(delta: float) -> int:
	var took: int = 0
	for kind: StringName in _left.keys():
		_left[kind] -= delta
		if _beat[kind] > 0.0:
			_clock[kind] -= delta
			if _clock[kind] <= 0.0:
				_clock[kind] += _beat[kind]
				took += _takes[kind]
		if _left[kind] <= 0.0:
			_shed(kind)
	return took

# Lets go of everything the foe bears.
func clear() -> void:
	for kind: StringName in _left.keys():
		_shed(kind)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Lets go of one status.
func _shed(kind: StringName) -> void:
	_left.erase(kind)
	_beat.erase(kind)
	_clock.erase(kind)
	_takes.erase(kind)
	_tints.erase(kind)
	pass
