class_name PhaseBurst
extends SpellPhase

# A blow that breaks out round the spell where it is, all at once, reaching `radius` on every
# side: everything there takes this phase's share, or, `even`, that share is one blow divided
# evenly among all it reaches. It may stand a way in front of the caster instead (`ahead`),
# and may give the caster back a part of what it takes (`drain`). It lasts as long as its
# ring is shown.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var radius: float = 4.0
@export var hold: float = 0.25
@export var even: bool = false
@export var ahead: float = 0.0
@export var drain: float = 0.0

var _clock: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Breaks out: the hit box looks once round the spell, and the ring shows how far.
func begin(body: Node3D) -> void:
	var bolt: SpellBody = body as SpellBody
	_clock = 0.0
	if ahead > 0.0 and is_instance_valid(bolt.caster):
		bolt.global_position = bolt.caster.global_position \
				+ bolt.caster.heading * ahead + Vector3.UP * SpellBody.HIGH
	var each: float = share
	if even:
		each = share / float(maxi(bolt.foes_near(bolt.global_position, radius).size(), 1))
	bolt.arm(each, SpellBody.round_box(radius), true)
	bolt.show_ring(radius, hold)
	pass

# Over once its ring has been shown.
func tick(_body: Node3D, delta: float) -> bool:
	_clock += delta
	return _clock >= hold

# What it takes gives the caster Life back, for a burst that drains.
func on_hit(body: Node3D, _hurt: Area3D) -> void:
	var bolt: SpellBody = body as SpellBody
	if drain > 0.0:
		bolt.mend_caster(maxi(roundi(float(bolt.hit_box.damage) * drain), 1))
	pass
