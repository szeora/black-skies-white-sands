class_name MotionInput
extends RefCounted

# What a walker is asked to do this physics tick, whoever asks: the player's keys and stick, or a
# companion's steering after its leader. The motion states read this and never the keyboard, which
# is what lets one machine move the leader and the party alike.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const JUMP: StringName = &"jump"
const DASH: StringName = &"dash"
const CROUCH: StringName = &"crouch"
const ATTACK: StringName = &"attack"
const SPELLS: Array[StringName] = [&"spell_down", &"spell_up", &"spell_right", &"spell_left"]

# -------------------------------------------------------------------------------------------------

var want: Vector3 = Vector3.ZERO
var grip: float = 12.0
var way: Vector3 = Vector3.ZERO
var held_jump: bool = true
var held_jump_for: float = 0.0
var held_crouch: bool = false
var held_attack: bool = false
var buffer: InputBuffer = InputBuffer.new()
