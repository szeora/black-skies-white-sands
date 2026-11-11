class_name AttackMove
extends Resource

# One swing of the Base Attack: its clip, how long it lasts, when in it the blow can land (the
# marks `active_from` and `active_until`, counted on the Attack state's own clock, never read
# off the clip), what it does and where, and the swing a press during its recovery chains into.
# Every motion state names the move it opens (`MotionState.opener`), so the attack is a different
# one out of a dash, a jump, a run or a slide. Every number is a placeholder of Roberto's to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var clip: StringName = &""
@export var time: float = 0.75
@export var active_from: float = 0.25
@export var active_until: float = 0.5
@export var damage: int = 4
@export var box: Vector3 = Vector3(2.0, 2.0, 2.0)
@export var carry: float = 0.0
@export var until_landing: bool = false
@export var follow_up: AttackMove = null
