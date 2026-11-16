class_name ActionCast
extends ActionState

# A spell cast on the move: the hand casts while the legs go on as they were (a cast holds
# nobody's legs). It turns the walker toward what they are locked on, plays the cast on the
# upper body, and at its `release` mark has the walker's SpellBook set the spell off; a blow
# that reels the walker before that mark loses the cast and spends no cooldown. Only a walker
# with a SpellBook casts.
#
# **A spell that is held** (a beam: SpellShape.held; Roberto, November 2026) roots its caster
# in a casting pose until it goes out: from the release on, for as long as any of it is held
# (SpellCasting.holding()), the legs keep no pace and take no press, the upper body holds the
# `hold_clip` looping, and the walker is turned toward where the camera looks by no more than
# what is held may turn a tick (`SpellCasting.turn_rate()`), so the player turns the beam
# either way slowly by turning the camera; a part that seeks leans the turn toward what it was
# cast at (`lean`, a share for every radian a second it seeks). A blow that reels the caster
# puts out what is held.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var clip: StringName = &"cast"
@export var hold_clip: StringName = &"channel"
@export var time: float = 0.45
@export var release: float = 0.15
@export var pace: float = 0.8
@export var lean: float = 0.08

# -------------------------------------------------------------------------------------------------

var slot: int = -1

var _clock: float = 0.0
var _fresh: bool = false
var _loosed: bool = false
var _stretch: float = 1.0
var _casting: SpellCasting = null

# =================================================================================================
# METHODS
# =================================================================================================

# Takes up the spell a press asks for, when the walker has a book and that slot is rested and
# the way they move lets them act; says whether it did.
func take_up(press: StringName) -> bool:
	var book: SpellBook = walker.spell_book
	var legs: MotionState = walker.legs()
	var which: int = MotionInput.SPELLS.find(press)
	if book == null or which < 0 or legs == null or not legs.armed or not book.rested(which):
		return false
	slot = which
	return true

# Whether the spell cast is held from the hand still, which roots the walker.
func holding() -> bool:
	return _casting != null and _casting.holding()

# A walker holding a spell takes no press.
func holds_legs() -> bool:
	return holding()

# A walker holding a spell is turned by it, toward where the camera looks.
func steers() -> bool:
	return holding()

# =================================================================================================
# HOOKS
# =================================================================================================

# Begins the cast, turned toward what the walker is locked on, and learns how much longer it
# takes out of the way the walker moves now.
func enter() -> void:
	_clock = 0.0
	_fresh = true
	_loosed = false
	_casting = null
	_stretch = walker.legs().cast_share_now() if walker.legs() != null else 1.0
	var toward: Vector3 = walker.quarry_way()
	if toward.length() > 0.01:
		walker.face(toward)
	pass

# Gives the legs their pace back and lets the upper body go; what is still held goes out,
# its caster no longer holding it (a blow reeled them).
func exit() -> void:
	if holding():
		_casting.put_out()
	_casting = null
	walker.pace_share = 1.0
	walker.stop_action()
	pass

# Counts the cast: the spell is set off at its mark, and the cast is over when its time is,
# both as much later as the way the walker moves has a cast take (riding); or, for a spell
# that is held, once nothing of it is held any longer, the walker rooted and turned meanwhile.
func physics(delta: float) -> State:
	if _fresh:
		_fresh = false
		walker.show_action(clip, time * _stretch)
	_clock += delta
	walker.pace_share = pace
	if not _loosed and _clock >= release * _stretch:
		_loosed = true
		var made: Array[SpellBody] = walker.spell_book.loose(slot, walker)
		_casting = made[0].casting if not made.is_empty() else null
		if holding():
			walker.show_action(hold_clip, 0.0, true)
	if holding():
		walker.pace_share = 0.0
		_steer(delta)
		return null
	return waiting if _clock >= time * _stretch else null

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Turns the walker holding a spell toward where the camera looks, by no more than what is held
# may turn this tick, the turn leaning toward what a seeking part was cast at.
func _steer(delta: float) -> void:
	var view: Camera3D = walker.get_viewport().get_camera_3d()
	if view == null:
		return
	var goal: Vector3 = Walker.flat(-view.global_basis.z)
	if goal.length() < 0.01:
		return
	goal = goal.normalized()
	var foe: Node3D = _casting.target()
	if foe != null and _casting.seeking() > 0.0:
		var toward: Vector3 = Walker.flat(foe.global_position - walker.global_position)
		if toward.length() > 0.01:
			goal = goal.slerp(toward.normalized(), clampf(_casting.seeking() * lean, 0.0, 1.0))
	walker.turn_toward(goal, deg_to_rad(_casting.turn_rate()) * delta)
	pass
