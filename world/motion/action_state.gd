class_name ActionState
extends State

# What a walker's upper body is doing, apart from how it moves. A walker has two machines: its
# `Machine`, whose MotionState decides its velocity (the legs), and its `Actions`, whose
# ActionState decides what it does meanwhile (the torso): nothing, a swing of the Base Attack,
# a spell cast (a mage's alone), a reel from a blow. The two run side by side, the action
# first each tick, so a walker swings while it walks, dashes, slides or falls. An action
# never writes the walker's velocity: it may slow the pace the legs keep
# (`Walker.pace_share`) and, while it `holds_legs()`, the legs take no press (a jump, a dash,
# a slide wait in the buffer), which is how a swing is committed. One that `steers()` turns
# the walker itself (a beam held from the hand), and the walker then turns no other way.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var walker: Walker = null
var input: MotionInput = null
var waiting: ActionState = null
var attack: ActionAttack = null
var cast: ActionCast = null

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the legs must take no press while this action lasts.
func holds_legs() -> bool:
	return false

# Whether this action turns the walker itself, so that the walker turns no other way.
func steers() -> bool:
	return false

# =================================================================================================
# HOOKS
# =================================================================================================

# Learns the walker it acts for, what the walker is asked, and its sibling actions.
func init() -> void:
	walker = actor as Walker
	input = walker.input
	waiting = machine.find(&"Ready") as ActionState
	attack = machine.find(&"Attack") as ActionAttack
	cast = machine.find(&"Cast") as ActionCast
	pass
