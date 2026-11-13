class_name PhaseFlight
extends SpellPhase

# The spell goes somewhere, striking what it meets: straight on the way it heads; `aimed` at
# the foe it was cast at; at the nearest foe it has not struck yet (`fresh`); turning toward
# what it goes for as it flies (`homing`, in radians a second); or back to its caster
# (`returns`). It may be turned into a wave as it sets off (`widen`, `pierce`) and may cut
# wind-ups short from here on (`breaks`). It is over when it strikes (unless it passes
# through, or is on its way back), when it has gone its `reach`, when something solid stops
# it, or, returning, when it is back; one sent at a fresh foe where there is none is over at
# once. Its hit box is opened anew, so a spell that comes back strikes again; one going for a
# fresh foe passes over those it has struck. A spell in flight has the form of a wave once it
# is widened and of a bolt otherwise (`WAVE`, `BOLT`); one that was either already stays what
# it was.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BACK: float = 1.0
const HOMING_BACK: float = 12.0
const BOLT: StringName = &"bolt"
const WAVE: StringName = &"wave"

# -------------------------------------------------------------------------------------------------

@export var reach: float = 28.0
@export var speed: float = 1.0
@export var aimed: bool = false
@export var fresh: bool = false
@export var fresh_reach: float = 18.0
@export var homing: float = 0.0
@export var returns: bool = false
@export var widen: float = 1.0
@export var pierce: bool = false
@export var breaks: bool = false

var _flown: float = 0.0
var _landed: bool = false
var _goal: Node3D = null
var _pace: float = 0.0
var _idle: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A flight carries the spell somewhere, but for one that only brings it back: a bolt nothing
# sent has nowhere to come back from, and is loosed first.
func travels() -> bool:
	return not returns

# =================================================================================================
# HOOKS
# =================================================================================================

# Chooses what it goes for, turns that way, and opens the hit box.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	_flown = 0.0
	_landed = false
	_goal = null
	_idle = false
	_pace = bolt.speed * speed
	if returns:
		_goal = bolt.caster
	elif fresh:
		_goal = bolt.fresh_foe(fresh_reach)
		_idle = _goal == null
	elif aimed or _seeking(bolt) > 0.0:
		_goal = bolt.target if is_instance_valid(bolt.target) else bolt.fresh_foe(fresh_reach)
	if is_instance_valid(_goal):
		bolt.aim_at(bolt.middle_of(_goal))
	elif bolt.way.length() > 0.01:
		bolt.head(Walker.flat(bolt.way))
	if widen != 1.0:
		bolt.box.x *= widen
		bolt.girth.x *= widen
	if widen != 1.0:
		bolt.take_form(WAVE)
	elif bolt.form != BOLT and bolt.form != WAVE:
		bolt.take_form(BOLT)
	bolt.pierces = bolt.pierces or pierce
	bolt.breaks = bolt.breaks or breaks
	bolt.arm(share)
	if fresh:
		for met: Node3D in bolt.struck:
			var foe: Foe = met as Foe
			if is_instance_valid(foe):
				bolt.hit_box.pass_over(foe.hurt_box)
	pass

# Flies a tick; over when it has struck, gone its reach, been stopped, or come back.
func tick(body: Node3D, delta: float) -> bool:
	var bolt: SpellBody = body as SpellBody
	if _idle or (_landed and not bolt.pierces and not returns):
		return true
	var going: bool = is_instance_valid(_goal)
	if going and (returns or _seeking(bolt) > 0.0):
		var toward: Vector3 = (bolt.middle_of(_goal) - bolt.global_position).normalized()
		var turn: float = HOMING_BACK if returns else _seeking(bolt)
		bolt.head(bolt.way.slerp(toward, minf(turn * delta, 1.0)) if bolt.way.dot(toward)
				> -0.99 else toward)
		if returns and bolt.global_position.distance_to(bolt.middle_of(_goal)) <= BACK:
			return true
	var kept: float = bolt.speed
	bolt.speed = _pace
	var free: bool = bolt.fly(delta, not going)
	bolt.speed = kept
	_flown += _pace * delta
	return not free or _flown >= reach

# It struck something: a flight that does not pass through lands there, and one that does
# lets go of what it was going for once that is struck, to fly on rather than turn back on it.
func on_hit(_body: Node3D, hurt: Area3D) -> void:
	_landed = true
	if not returns and is_instance_valid(_goal) and hurt.get_parent() == _goal:
		_goal = null
	pass

# Closes the hit box.
func end(body: Node3D) -> void:
	(body as SpellBody).disarm()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How hard the flight turns toward what it goes for: its own, or what the spell's plan has
# every flight seek with, whichever is more.
func _seeking(bolt: SpellBody) -> float:
	return maxf(homing, bolt.plan.homing)
