class_name Npc
extends Node3D

# Someone standing in the world who talks (GAME.md, NPCs). Every one carries a full Character
# sheet, as GAME.md's Sheet asks of everyone. A recruit joins the roster once spoken to (GAME.md,
# Characters: the Dreamer starts alone and meets the others out here); a healer mends wounds,
# a smith raises a ring's tier, and a merchant sells what it stocks, each after the talk; and
# one who gives a quest (QUEST, its `quest`) says the words of the quest's stage, and the talk
# moves it on (QuestWatch).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal approached(npc: Npc)
signal departed(npc: Npc)

# -------------------------------------------------------------------------------------------------

enum Role { NONE, RECRUIT, HEALER, SMITH, MERCHANT, QUEST }

const MIST_TIME: float = 1.0
const AWAKE: float = 64.0

const ROLE_NAMES: Array[String] = ["", "", "Healer", "Smith", "Merchant", ""]
const TURN_RATE: float = 8.0

# -------------------------------------------------------------------------------------------------

@export var record: Character = null
@export var role: Role = Role.NONE
@export var stock: Array[Article] = []
@export var quest: Quest = null

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var near: Area3D = %Near
@onready var tag: Label3D = %Tag

var _awake: bool = true

# =================================================================================================
# METHODS
# =================================================================================================

# The prompt shown when the party stands close enough to talk.
func cue() -> String:
	return tr("Talk to %s") % title()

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

# Leaves for the Tower in mist: nobody can talk to them any more, their body fades while a
# puff rises where they stood, and they are gone.
func leave_in_mist() -> void:
	near.set_deferred(&"monitoring", false)
	tag.hide()
	body.vanish(MIST_TIME)
	var leaving: Tween = create_tween()
	leaving.tween_interval(MIST_TIME)
	leaving.tween_callback(queue_free)
	pass

# Where a glance at them falls: about their eyes.
func gaze_point() -> Vector3:
	return body.gaze_point()

# =================================================================================================
# HOOKS
# =================================================================================================

# Dresses the body as its Character, names it, wires the area that offers a talk, and draws the
# party's glances.
func _ready() -> void:
	add_to_group(Avatar.INTERESTS)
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

# Keeps the body still while whoever looks at the world is too far to tell (`AWAKE`), as a
# pack sleeps far from the party: a body costs a good deal every frame, and many stand about
# the world waiting to be met.
func _process(_delta: float) -> void:
	var view: Camera3D = get_viewport().get_camera_3d()
	var seen: bool = view == null \
			or view.global_position.distance_to(global_position) <= AWAKE
	if seen == _awake:
		return
	_awake = seen
	body.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
	pass
