class_name Npc
extends Node3D

# Someone standing in the world who talks (GAME.md, NPCs). Every one carries a full Character
# sheet, as GAME.md's Sheet asks of everyone. A recruit joins the roster once spoken to (GAME.md,
# Characters: the Dreamer starts alone and meets the others out here); a healer takes scars away,
# a smith raises a ring's tier, and a merchant sells what it stocks, each after the talk.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal approached(npc: Npc)
signal departed(npc: Npc)

# -------------------------------------------------------------------------------------------------

enum Role { NONE, RECRUIT, HEALER, SMITH, MERCHANT }

const ROLE_NAMES: Array[String] = ["", "", "Healer", "Smith", "Merchant"]
const TURN_RATE: float = 8.0

# -------------------------------------------------------------------------------------------------

@export var record: Character = null
@export var role: Role = Role.NONE
@export var stock: Array[Article] = []

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var near: Area3D = %Near
@onready var tag: Label3D = %Tag

# =================================================================================================
# METHODS
# =================================================================================================

# The prompt shown when the party stands close enough to talk.
func cue() -> String:
	return tr("E    Talk to %s") % title()

# The name over the head: the Character's own, with the role it serves in.
func title() -> String:
	var called: String = record.display_name if record != null else tr("Someone")
	return called if ROLE_NAMES[role].is_empty() else "%s, %s" % [called, ROLE_NAMES[role]]

# Holds still and turns to face something, for a conversation.
func face(toward: Vector3) -> void:
	var way: Vector3 = Walker.flat(toward - global_position)
	if way.length() > 0.01:
		rotation.y = atan2(-way.x, -way.z)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Dresses the body as its Character, names it, and wires the area that offers a talk.
func _ready() -> void:
	if record != null:
		body.dress(record)
	tag.text = title()
	near.body_entered.connect(func(one: Node3D) -> void:
			if one is PlayerBody:
				approached.emit(self))
	near.body_exited.connect(func(one: Node3D) -> void:
			if one is PlayerBody:
				departed.emit(self))
	pass
