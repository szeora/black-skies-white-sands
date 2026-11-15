class_name ActionCast
extends ActionState

# A spell cast on the move: the hand casts while the legs go on as they were (a cast holds
# nobody's legs). It turns the walker toward what they are locked on, plays the cast on the
# upper body, and at its `release` mark has the walker's SpellBook set the spell off; a blow
# that reels the walker before that mark loses the cast and spends no cooldown. Only a walker
# with a SpellBook casts.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var clip: StringName = &"cast"
@export var time: float = 0.45
@export var release: float = 0.15
@export var pace: float = 0.8

# -------------------------------------------------------------------------------------------------

var slot: int = -1

var _clock: float = 0.0
var _fresh: bool = false
var _loosed: bool = false
var _stretch: float = 1.0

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

# =================================================================================================
# HOOKS
# =================================================================================================

# Begins the cast, turned toward what the walker is locked on, and learns how much longer it
# takes out of the way the walker moves now.
func enter() -> void:
	_clock = 0.0
	_fresh = true
	_loosed = false
	_stretch = walker.legs().cast_share_now() if walker.legs() != null else 1.0
	var toward: Vector3 = walker.quarry_way()
	if toward.length() > 0.01:
		walker.face(toward)
	pass

# Gives the legs their pace back and lets the upper body go.
func exit() -> void:
	walker.pace_share = 1.0
	walker.stop_action()
	pass

# Counts the cast: the spell is set off at its mark, and the cast is over when its time is,
# both as much later as the way the walker moves has a cast take (riding).
func physics(delta: float) -> State:
	if _fresh:
		_fresh = false
		walker.show_action(clip, time * _stretch)
	_clock += delta
	walker.pace_share = pace
	if not _loosed and _clock >= release * _stretch:
		_loosed = true
		walker.spell_book.loose(slot, walker)
	return waiting if _clock >= time * _stretch else null
