class_name FoeStrike
extends FoeState

# A foe's blow, an AttackMove counted on its own clock like a walker's swing: it winds up in
# plain sight (the body flashes and the one it is aimed at is told how long they have), a blow
# with a `carry` bearing the foe at its prey as it does; its hit box is open between the move's
# marks, and then it recovers. It holds one of the few tokens for as long as it lasts.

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
		foe.target.sense_blow(foe, foe.blow.active_from)
	pass

# Shuts the hit box whatever cut the blow short, gives the token back and rests the blow.
func exit() -> void:
	foe.hit_box.close()
	foe.rest_blow()
	AttackTokens.give(foe)
	pass

# Counts the blow: turning with its prey and borne at them while it winds up, open between its
# marks, standing through its recovery, over at its time.
func physics(delta: float) -> State:
	_clock += delta
	var want: Vector3 = Vector3.ZERO
	if not _opened and is_instance_valid(foe.target):
		foe.face(foe.target.global_position, delta)
		if foe.blow.carry > 0.0 and foe.gap_to(foe.target) > 1.5:
			want = Vector3(-sin(foe.rotation.y), 0.0, -cos(foe.rotation.y)) * foe.blow.carry
	if not _opened and _clock >= foe.blow.active_from:
		_opened = true
		foe.hit_box.open(foe.blow.damage, foe.blow.box, foe)
	elif _opened and not _closed and _clock >= foe.blow.active_until:
		_closed = true
		foe.hit_box.close()
	foe.step(want, delta)
	return chase if _clock >= foe.blow.time else null
