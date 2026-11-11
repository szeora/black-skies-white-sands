class_name MotionAttack
extends MotionState

# The Base Attack: one swing of an AttackMove, whichever the state it came out of opens (a lunge
# out of a dash, a jump attack out of the air, a running or a sliding one), or the next of the
# chain. Its moments are marks on its own clock: until the blow's window has closed the swing is
# committed and takes no press; after it, in recovery, a waiting attack chains the move's
# `follow_up` in place and a waiting dash cuts the recovery short. The walker's hit box is open
# between the marks, and is closed whatever ends the state.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var chain_time: float = 1.0
@export var settle: float = 4.0

# -------------------------------------------------------------------------------------------------

var move: AttackMove = null

var _clock: float = 0.0
var _fresh: bool = false
var _opened: bool = false
var _closed: bool = false
var _aloft: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Says which swing the attack about to begin is.
func begin(with: AttackMove) -> void:
	move = with
	pass

# An attack begun in the air is shown there until it lands.
func shown() -> Avatar.Motion:
	return Avatar.Motion.AIR if walker.airborne else Avatar.Motion.GROUND

# An attack begun in the air is in the air.
func aerial() -> bool:
	return _aloft

# Whether the blow's window has closed, so that the swing may be chained or cut short.
func recovering() -> bool:
	return _closed

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns its siblings, and holds time for a moment whenever its blow lands.
func init() -> void:
	super.init()
	walker.hit_box.struck.connect(_on_struck)
	pass

# Starts the swing.
func enter() -> void:
	_start()
	pass

# Closes the hit box whatever cut the swing short, and leaves the chain open a moment for the
# next press to go on from.
func exit() -> void:
	walker.hit_box.close()
	walker.keep_chain(move.follow_up, chain_time)
	pass

# Counts the swing: opens the hit box at its first mark and closes it at its second (a move that
# lasts until landing holds it open while it falls); carries the body forward through the blow
# and lets it settle after; in recovery, chains or is cut short by what was pressed; and ends
# on its feet or in its fall.
func physics(delta: float) -> State:
	if _fresh:
		_fresh = false
		walker.show_clip(move.clip, move.time)
	_clock += delta
	var falling_on: bool = move.until_landing and walker.airborne
	if falling_on:
		_clock = minf(_clock, move.active_until)
	if not _opened and _clock >= move.active_from:
		_opened = true
		walker.hit_box.open(move.damage, move.box, walker)
	elif _opened and not _closed and _clock >= move.active_until and not falling_on:
		_closed = true
		walker.hit_box.close()
	if _closed:
		var cut: State = _recover()
		if cut != null:
			return cut
	_step(delta)
	if _clock < move.time:
		return null
	return fall if walker.airborne or is_falling() else standing()

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Begins the move in hand from its start, turned the way steered.
func _start() -> void:
	_clock = 0.0
	_fresh = true
	_opened = false
	_closed = false
	_aloft = walker.airborne
	walker.hit_box.close()
	if input.want.length() > 0.01:
		walker.face(input.want)
	pass

# What a press waiting in recovery does: an attack chains the next swing in place, on its feet;
# a dash cuts the recovery short, for its charge, on the ground or once in the air.
func _recover() -> State:
	if not walker.airborne:
		if move.follow_up != null and input.buffer.consume(MotionInput.ATTACK):
			move = move.follow_up
			_start()
			return null
		if input.buffer.has(MotionInput.DASH) and _pays_for(dash):
			input.buffer.consume(MotionInput.DASH)
			return dash
		return null
	if input.buffer.has(MotionInput.DASH) and not walker.air_dashed and _pays_for(air_dash):
		input.buffer.consume(MotionInput.DASH)
		return air_dash
	return null

# One tick of the swing: on its feet, borne forward at the move's `carry` through the blow and
# easing to a stop after, keeping for a while whatever speed it came in with (which is what
# makes a lunge of an attack out of a dash); in the air, falling on along its way.
func _step(delta: float) -> void:
	if walker.airborne or not walker.is_on_floor():
		walker.velocity.y -= Walker.FALL * delta
		return
	var borne: Vector3 = walker.heading * move.carry if not _closed else Vector3.ZERO
	var glide: Vector3 = Walker.flat(walker.velocity).lerp(borne, minf(settle * delta, 1.0))
	walker.velocity = Vector3(glide.x, walker.drop_on_ground(delta), glide.z)
	pass

# The blow landed on something: time holds for a moment.
func _on_struck(_hurt: HurtBox) -> void:
	if machine.current_state == self:
		HitStop.hold(get_tree())
	pass
