class_name PhaseField
extends SpellPhase

# The spell stays where it is for a `time` and strikes on: every `beat` everything within its
# `radius` takes this phase's share, the first beat at once. It lasts as much longer as the
# spell's plan has fields last. The spell has the form of a field as wide as it reaches
# (`LOOK`), and shows every beat (`BEAT`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LOOK: StringName = &"field"
const BEAT: StringName = &"beat"

# -------------------------------------------------------------------------------------------------

@export var radius: float = 3.0
@export var time: float = 4.0
@export var beat: float = 0.8

var _clock: float = 0.0
var _next: float = 0.0
var _lasts: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands the field where the spell is.
func begin(body: Node3D) -> void:
	_clock = 0.0
	_next = 0.0
	_lasts = time * (body as SpellBody).plan.field_scale
	(body as SpellBody).take_form(LOOK, radius)
	pass

# Strikes on every beat; over when its time is.
func tick(body: Node3D, delta: float) -> bool:
	if _clock >= _next:
		_next += beat
		(body as SpellBody).arm(share, SpellBody.round_box(radius), true)
		(body as SpellBody).display(BEAT, radius)
	_clock += delta
	return _clock >= _lasts
