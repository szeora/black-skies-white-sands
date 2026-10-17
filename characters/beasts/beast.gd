class_name Beast
extends Resource

# A creature that is not a person: a rider's mount, an owner's beast, a shifter's shape. It is
# the model, how long it stands from nose to tail, which of its clips is which, how fast its walk
# and its run carry it at their own speed (so its legs keep time with the ground), how deep its
# feet hang under the surface while it swims, where a rider sits on it, and the prints its feet
# leave in the sand (`print_size`, the half length and half width of one, and how deep). A
# `Creature` wears one. Every one in the game today is a placeholder: each Character is to have
# their own (SOURCE.md, Bodies and Stances), and what a gift's Passive names is only what stands
# in until they do.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var display_name: String = ""
@export var model: PackedScene = null
@export var length: float = 2.0
@export var turn: float = 0.0
@export var tint: Color = Color.WHITE
@export_range(0.0, 1.0) var opacity: float = 1.0
@export var glow: Color = Color.BLACK

# -------------------------------------------------------------------------------------------------

@export var walk_pace: float = 1.5
@export var run_pace: float = 8.0
@export var run_from: float = 3.5
@export var clips: Dictionary[StringName, String] = {
	&"idle": "Idle", &"walk": "Walk", &"run": "Gallop", &"jump": "Gallop_Jump",
	&"strike": "Attack", &"hurt": "Idle_HitReact_Left", &"fall": "Death", &"swim": "Walk",
}
@export var swim_sunk: float = 0.75
@export var print_size: Vector2 = Vector2(0.06, 0.05)
@export var print_depth: float = 1.0

# -------------------------------------------------------------------------------------------------

@export var seat_bone: StringName = &"Torso"
@export var seat_rise: float = 0.0
@export var seat_ahead: float = 0.0
