class_name FoeStrike
extends FoeState

# A foe's blow, an AttackMove counted on its own clock like a walker's swing: it winds up in
# plain sight (the body flashes and the one it is aimed at is told how long they have), its
# hit box is open between the move's marks, and then it recovers. It holds one of the few
# tokens for as long as it lasts.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const WARNING: Color = Color(1.0, 0.3, 0.2)

# -------------------------------------------------------------------------------------------------

var _clock: float = 0.0
var _opened: bool = false
var _closed: bool = false

# =================================================================================================
# HOOKS
# =================================================================================================

# Winds up, showing it and telling whoever it is aimed at.
func enter() -> void:
	_clock = 0.0
	_opened = false
	_closed = false
	foe.show_strike(WARNING)
	if is_instance_valid(foe.target):
		foe.target.sense_blow(foe.figure(), foe.blow.active_from)
	pass

# Shuts the hit box whatever cut the blow short, gives the token back and rests.
func exit() -> void:
	foe.hit_box.close()
	foe.rest()
	AttackTokens.give(foe)
	pass

# Counts the blow: turning with its prey while it winds up, open between its marks, over at
# its time.
func physics(delta: float) -> State:
	_clock += delta
	if not _opened and is_instance_valid(foe.target):
		foe.face(foe.target.global_position, delta)
	if not _opened and _clock >= foe.blow.active_from:
		_opened = true
		foe.hit_box.open(foe.blow.damage, foe.blow.box, foe.figure())
	elif _opened and not _closed and _clock >= foe.blow.active_until:
		_closed = true
		foe.hit_box.close()
	return chase if _clock >= foe.blow.time else null
