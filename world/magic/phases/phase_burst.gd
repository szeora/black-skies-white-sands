class_name PhaseBurst
extends SpellPhase

# A blow that breaks out round the spell where it is, all at once, reaching `radius` on every
# side: everything there takes this phase's share, or, `even`, that share is one blow divided
# evenly among all it reaches. It may stand a way in front of the caster instead (`ahead`),
# and may give the caster back a part of what it takes (`drain`). It holds a moment (`hold`),
# and breaks out again after it as often as the spell's plan has bursts repeat, at the share
# the plan gives a repeat. Whatever form the spell had is spent in the burst, which is shown as
# wide as it reaches (`LOOK`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOK: StringName = &"burst"

# -------------------------------------------------------------------------------------------------

@export var radius: float = 4.0
@export var hold: float = 0.25
@export var even: bool = false
@export var ahead: float = 0.0
@export var drain: float = 0.0

var _clock: float = 0.0
var _again: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Breaks out: the hit box looks once round the spell, and the burst shows how far.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	_clock = 0.0
	_again = bolt.plan.burst_repeats
	if ahead > 0.0 and is_instance_valid(bolt.caster):
		bolt.global_position = bolt.caster.global_position \
				+ bolt.caster.heading * ahead + Vector3.UP * SpellBody.HIGH
	_break_out(bolt, 1.0)
	pass

# Over once it has held its moment, and every repeat of it after.
func tick(body: Node3D, delta: float) -> bool:
	_clock += delta
	if _clock < hold:
		return false
	if _again <= 0:
		return true
	_again -= 1
	_clock = 0.0
	_break_out(body as SpellBody, (body as SpellBody).plan.burst_repeat_share)
	return false

# What it takes gives the caster Life back, for a burst that drains.
func on_hit(body: Node3D, _hurt: Area3D) -> void:
	var bolt: SpellBody = body as SpellBody
	if drain > 0.0:
		bolt.mend_caster(maxi(roundi(float(bolt.hit_box.damage) * drain), 1))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The burst itself: the hit box looks once round the spell at a share of this phase's own, the
# spell's form is spent and the burst is shown as wide as it reaches.
func _break_out(bolt: SpellBody, part: float) -> void:
	var each: float = share * part
	if even:
		each /= float(maxi(bolt.foes_near(bolt.global_position, radius).size(), 1))
	bolt.arm(each, SpellBody.round_box(radius), true)
	bolt.take_form(&"")
	bolt.display(LOOK, radius)
	pass
