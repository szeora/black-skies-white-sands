class_name PhaseDraw
extends SpellPhase

# The spell draws the foes within its `radius` toward itself for a `time`, at `pull` metres a
# second, and ends with a light blow on those it gathered (this phase's share, within
# `clasp`). It may first set itself a way in front of the caster (`ahead`), or on the foe it
# was cast at, when it is how the spell begins. It reaches as much further as the spell's plan
# has draws reach. While it draws the spell has the form of a vortex as wide as it reaches
# (`LOOK`), and its last blow is shown as a burst (`CLASP`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOK: StringName = &"vortex"
const CLASP: StringName = &"burst"

# -------------------------------------------------------------------------------------------------

@export var radius: float = 6.0
@export var time: float = 1.5
@export var pull: float = 7.0
@export var clasp: float = 2.0
@export var ahead: float = 0.0

var _clock: float = 0.0
var _reach: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Sets the point the foes are drawn to and takes the form that shows how far it reaches.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	_clock = 0.0
	if ahead > 0.0 and is_instance_valid(bolt.target):
		bolt.global_position = bolt.middle_of(bolt.target)
	elif ahead > 0.0 and is_instance_valid(bolt.caster):
		bolt.global_position = bolt.caster.global_position \
				+ bolt.caster.heading * ahead + Vector3.UP * SpellBody.HIGH
	_reach = radius * bolt.plan.draw_scale
	bolt.take_form(LOOK, _reach)
	pass

# Draws every foe in reach for the tick; over when its time is, with its blow.
func tick(body: Node3D, delta: float) -> bool:
	var bolt: SpellBody = body as SpellBody
	for foe: Foe in bolt.foes_near(bolt.global_position, _reach):
		foe.draw_toward(bolt.global_position, pull)
	_clock += delta
	if _clock < time:
		return false
	bolt.arm(share, SpellBody.round_box(clasp), true)
	bolt.take_form(&"")
	bolt.display(CLASP, clasp)
	return true
