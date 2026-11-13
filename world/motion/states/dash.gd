class_name MotionDash
extends MotionState

# A burst along a way. Four nodes are this one script: `Dash` on the ground and `AirDash` in the
# air (`aloft`), which hangs there while it lasts, keeps a share of the speed it had (`carry`)
# and is the one a walker has before it lands; and the two a skill of the tree opens in their
# places: `Charge`, a dash on the ground that strikes what it passes (`strikes`, a blow that
# sends a foe reeling), and `Blink`, one in the air that no blow reaches for as long as it
# lasts (`untouchable`). A rider's mount has two of its own, `RideDash` and `RideAirDash`, which
# go the way the mount faces whatever is asked (`straight`: a horse does not turn on the spot)
# and never end in a slide.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var speed: float = 16.0
@export var time: float = 0.25
@export var aloft: bool = false
@export var carry: float = 0.0
@export var jump_from: float = 0.5
@export var run_after: float = 1.5
@export var safe: float = 0.125
@export var slide_after: float = 0.4
@export var strikes: AttackMove = null
@export var untouchable: bool = false
@export var straight: bool = false

# -------------------------------------------------------------------------------------------------

var _left: float = 0.0
var _way: Vector3 = Vector3.FORWARD
var _carried: Vector3 = Vector3.ZERO

# =================================================================================================
# METHODS
# =================================================================================================

# A dash on the ground answers two presses: crouch drops it into a slide at the dash's speed,
# on any ground (and for a moment after it too, `slide_after`),
# and a jump once the dash is far enough along (`jump_from` of it) springs out of it keeping its
# speed, for a charge more. One in the air answers none.
func react() -> State:
	if aloft or not walker.is_on_floor():
		return null
	var sliding: MotionSlide = slide_now()
	if sliding != null and (input.held_crouch or input.buffer.has(MotionInput.CROUCH)) \
			and not walker.slide_spent and not walker.riding():
		input.buffer.consume(MotionInput.CROUCH)
		sliding.begin(_way, speed)
		return sliding
	if _left <= time * (1.0 - jump_from) and input.buffer.has(MotionInput.JUMP) \
			and _pays_for(dash_jump_now()):
		input.buffer.consume(MotionInput.JUMP)
		return dash_jump_now()
	return null

# A dash on the ground is shown as its burst; one in the air plays its own clip over the jump;
# a rider keeps their seat through either, shown flat out.
func shown() -> Avatar.Motion:
	if aloft:
		return Avatar.Motion.AIR
	return Avatar.Motion.SPRINT if walker.riding() else Avatar.Motion.DASH

# A dash is a burst.
func bursts() -> bool:
	return true

# A dash begun in the air is in the air.
func aerial() -> bool:
	return aloft

# =================================================================================================
# HOOKS
# =================================================================================================

# Bursts off along the way asked, or the way faced (always, for one that goes `straight`), out
# of reach of blows for its first moment (`safe`), so a dash timed to a blow goes through it.
func enter() -> void:
	_way = walker.heading if straight else asked_way()
	_left = time
	_carried = Vector3.ZERO
	if aloft:
		walker.air_dashed = true
		_carried = Walker.flat(walker.velocity) * carry
		walker.velocity.y = 0.0
	walker.face(_way)
	walker.safe_for(time if untouchable else safe)
	walker.show_clip(clip)
	walker.play_move_sound(&"dash")
	if strikes != null:
		walker.hit_box.open(strikes.damage, strikes.box, walker, true, false, self)
	pass

# Whatever ends the dash, the walker runs on a moment, and may drop into a slide for a moment;
# a dash that struck closes its blow.
func exit() -> void:
	walker.run_for(run_after)
	walker.slide_window = slide_after
	if strikes != null:
		walker.hit_box.close(self)
	pass

# Carries the walker along its way at the dash's speed for as long as the burst lasts, then
# hands it back to its feet or to its fall.
func physics(delta: float) -> State:
	var asked: State = answer()
	if asked != null:
		return asked
	_left -= delta
	var drop: float = 0.0 if aloft else walker.drop_on_ground(delta)
	walker.velocity = Vector3(_way.x * speed + _carried.x, drop, _way.z * speed + _carried.z)
	if _left > 0.0:
		return null
	return fall if aloft or not walker.is_on_floor() else standing()
