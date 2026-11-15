class_name AttackMove
extends Resource

# One swing of the Base Attack: its clip, how long it lasts, when in it the blow can land (the
# marks `active_from` and `active_until`, counted on the Attack action's own clock, never read off
# the clip), what it does and where, how much of their pace the legs keep until the blow has landed
# (`pace`), and how fast a walker standing or walking steps into it (`carry`). The three swings of
# the combo are the Attack action's; every other is the one a way of moving opens with
# (`MotionState.opener`). A foe's blows are these too (`FoeTemper.blows`), and read what a walker's
# swing does not: the range its prey must stand in for it to be chosen (`least` to `reach`), how
# long it rests before it may be chosen again (`cooldown`), how likely it is among those that fit
# (`weight`), and whether it is a `heavy` one, which no blow cuts short. A walker's swing also
# says how its arc is drawn (`slash_roll`, degrees it is tipped over from the level, and
# `slash_flip`, for one that sweeps the other way), which is to follow the clip once the clip
# is his. A swing made beside the walker and not before it says how far to their right its
# box stands (`aside`, in metres; to their left when it is less than nothing: a rider's sweep),
# and one that does not turn the walker toward what they are locked on says so (`turns`: a
# mount is not wheeled round by its rider's arm). Every number is a placeholder of Roberto's
# to set.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var clip: StringName = &""
@export var bare_clip: StringName = &""
@export var time: float = 0.75
@export var active_from: float = 0.25
@export var active_until: float = 0.5
@export var damage: int = 4
@export var box: Vector3 = Vector3(2.0, 2.0, 2.0)
@export var pace: float = 0.25
@export var carry: float = 0.0
@export var until_landing: bool = false
@export var reach: float = 2.0
@export var least: float = 0.0
@export var cooldown: float = 2.0
@export var weight: float = 1.0
@export var heavy: bool = false
@export var slash_roll: float = 0.0
@export var slash_flip: bool = false
@export var aside: float = 0.0
@export var turns: bool = true
