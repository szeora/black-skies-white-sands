class_name PlayerBody
extends Walker

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal interacted()
signal jumped()
signal dashed(way: Vector3)
signal mount_requested()
signal locked(point: Node3D)

# -------------------------------------------------------------------------------------------------

enum Hold { BANTER, RESIDENT, NPC, PANEL, DEFEAT, DOOR, MENU, LIFT, MOUNT }

# -------------------------------------------------------------------------------------------------

@export var speed: float = 6.0
@export var grip: float = 12.0
@export var sight: float = 24.0

# -------------------------------------------------------------------------------------------------

const PRESSES: Array[StringName] = [MotionInput.JUMP, MotionInput.DASH, MotionInput.CROUCH,
		MotionInput.ATTACK]
const SLOT_BACK: float = 3.5
const SLOT_ASIDE: float = 2.0
const SLOT_TAIL: float = 3.5

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body
@onready var lock: LockOn = %Lock

var _holds: Array[Hold] = []
var _shelter: float = 0.0
var _kept_running: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Stops the player dead and refuses their input for a reason (a talk, a panel, a fight) until
# that same reason thaws them. Holds stack, so one system letting go never frees the player from
# another's.
func freeze(reason: Hold) -> void:
	if not _holds.has(reason):
		_holds.append(reason)
	velocity = Vector3.ZERO
	pass

# Lets go of the hold one reason put on the player.
func thaw(reason: Hold) -> void:
	_holds.erase(reason)
	pass

# Whether anything holds the player still.
func is_frozen() -> bool:
	return not _holds.is_empty()

# The reasons holding the player, in the order they took hold.
func holds() -> Array[Hold]:
	return _holds.duplicate()

# Grants a few seconds where no pack can start a fight with the player, used after a fight.
func shelter(time: float) -> void:
	_shelter = time
	pass

# Whether a pack may start a fight with the player right now.
func touchable() -> bool:
	return not is_frozen() and _shelter <= 0.0

# Dresses the body as the Character leading the party: their model, in their colour, with
# their charges of stamina.
func dress(one: Character) -> void:
	record = one
	body.dress(one)
	equip()
	pass

# Takes up what the leader's Character has now: the weapon they wield, in the hand, the
# charges of stamina their rings and the tree leave them, and the skills of the tree they
# know. Asked again whenever their kit changes.
func equip() -> void:
	if record == null:
		return
	arm(record.armed())
	stamina.set_charges(record.vitals().energy)
	learn(record.skills(), record.sword_skill())
	pass

# How fast the leader walks right now: its speed, half again while it runs (held, or for the
# moment after a dash or a slide), and faster on a mount or in a beast's shape.
func pace() -> float:
	return speed * (RUN_SCALE if running and not swimming else 1.0) * gait()

# Uses what the leader's skills and their own give them to cross the world with, on the feature
# key: a rider gets down from their mount or back on it, one with a shape changes into it or back,
# and one who is both goes round the three; indoors, where mounts wait outside, only the shape.
# Says whether anything changed.
func change_way() -> bool:
	if travel_mode:
		if riding() or shape_kept == null or airborne or swimming or sliding:
			return false
		take_shape(null if shaped() else shape_kept)
		return _told_way()
	if mount_kept == null and shape_kept == null:
		return false
	if airborne or swimming or sliding:
		return false
	if indoors:
		if shape_kept == null:
			return false
		take_shape(null if shaped() else shape_kept)
		return _told_way()
	if riding():
		saddle(null)
		take_shape(shape_kept)
	elif shaped():
		take_shape(null)
	elif mount_kept != null:
		saddle(mount_kept)
	else:
		take_shape(shape_kept)
	return _told_way()

# Where the follower at that place in the trail should stand, relative to the leader.
func slot_for(place: int) -> Vector3:
	var spot: Vector3 = PlayerBody.slot_behind(global_position, rotation.y, place)
	return global_position + (spot - global_position) * (1.5 if riding() else 1.0)

# Where the follower at a place stands behind a leader who is at a point and turned so far: the
# party's diamond, one behind either shoulder and the third at the tail, and a second diamond
# behind that for whatever creature was called. Anything that stands the party as it marches (the
# title's overlook) asks this, so there is one formation.
static func slot_behind(leader: Vector3, turn: float, place: int) -> Vector3:
	var back: Vector3 = Vector3(sin(turn), 0.0, cos(turn))
	var aside: Vector3 = back.cross(Vector3.UP).normalized()
	@warning_ignore("integer_division")
	var deeper: Vector3 = back * SLOT_TAIL * float(maxi(place - 1, 0) / 3)
	match posmod(place, 3):
		1:
			return leader + deeper + back * SLOT_BACK - aside * SLOT_ASIDE
		2:
			return leader + deeper + back * SLOT_BACK + aside * SLOT_ASIDE
	return leader + deeper + back * SLOT_TAIL

# =================================================================================================
# HOOKS
# =================================================================================================

# Holds still while the pause menu is open over the world, which runs on beneath it.
func _enter_tree() -> void:
	PauseMenu.shown.connect(_on_menu_shown)
	pass

# Lets go of the pause menu when leaving, so no hold outlives the scene.
func _exit_tree() -> void:
	PauseMenu.shown.disconnect(_on_menu_shown)
	pass

# Sets the machine up as every walker does, and listens to it for the moves the party follows.
func _ready() -> void:
	super._ready()
	machine.changed.connect(_on_motion_changed)
	lock.changed.connect(locked.emit)
	pass

# Hands the player's keys and stick to the machine, screen-relative, so up is up whichever way the
# camera faces: the way steered, the buttons held, and every fresh press of jump, dash, crouch and
# attack into the buffer, where the state under way takes it as soon as it can. Jump jumps, off a
# wall beside them in the air, or once more for a charge; dash dashes the way steered or faced for
# a charge, on the ground or in the air, and held it runs; crouch slides, at speed or downhill;
# attack swings the Base Attack, a different swing out of each way of moving; the four spell
# presses cast the spell in their slot (SpellBook), on the move; lock takes or lets go of a foe
# (LockOn). The feature button changes shape; the mount button asks for the party's
# horses. Held by anything, the player hands over nothing and what they pressed is forgotten.
func _physics_process(delta: float) -> void:
	_shelter = maxf(_shelter - delta, 0.0)
	var steer: Vector2 = Vector2.ZERO
	var held: bool = false
	input.held_jump = false
	input.held_crouch = false
	input.held_attack = false
	if is_frozen() or down:
		input.buffer.clear()
	else:
		steer = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		held = _run_held(steer)
		input.held_jump = Input.is_action_pressed(MotionInput.JUMP)
		input.held_crouch = Input.is_action_pressed(MotionInput.CROUCH)
		input.held_attack = Input.is_action_pressed(MotionInput.ATTACK)
		for action: StringName in PRESSES + MotionInput.SPELLS:
			if Input.is_action_just_pressed(action):
				press(action, _screen(steer))
		if Input.is_action_just_pressed(&"lock"):
			lock.toggle()
		if travel_mode and Input.is_action_just_pressed(&"mount"):
			mount_requested.emit()
			if is_frozen():
				steer = Vector2.ZERO
				held = false
		elif Input.is_action_just_pressed(&"feature"):
			change_way()
	running = held or run_left > 0.0
	move(_screen(steer) * pace(), grip, delta)
	pass

# Announces an interact press, for whatever the player is standing at.
func _unhandled_input(event: InputEvent) -> void:
	if not is_frozen() and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		interacted.emit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Whether the leader is asked to run: while the dash button is held or, for a player who asked
# to keep running (Settings.keep_running), from a dash until they stop walking.
func _run_held(steer: Vector2) -> bool:
	if not Settings.keep_running:
		_kept_running = false
		return Input.is_action_pressed(&"dash")
	if Input.is_action_just_pressed(&"dash"):
		_kept_running = true
	elif steer == Vector2.ZERO:
		_kept_running = false
	return _kept_running or Input.is_action_pressed(&"dash")

# Announces that the leader changed how they cross the world, with its sound.
func _told_way() -> bool:
	AudioManager.play_press(&"equip" if riding() or shaped() else &"unequip")
	return true

# Turns stick or key input into a world direction, read off the camera's facing.
func _screen(steer: Vector2) -> Vector3:
	var view: Camera3D = get_viewport().get_camera_3d()
	if view == null:
		return Vector3(steer.x, 0.0, steer.y)
	var right: Vector3 = Walker.flat(view.global_basis.x).normalized()
	var back: Vector3 = Walker.flat(view.global_basis.z).normalized()
	return right * steer.x + back * steer.y

# Announces the leader's jumps and dashes as the machine takes them, for the party to follow.
func _on_motion_changed(state: State) -> void:
	if state is MotionJump or state is MotionWallKick:
		jumped.emit()
	elif state is MotionDash:
		dashed.emit((state as MotionDash).asked_way())
	pass

# Freezes or thaws the player as the pause menu opens or closes.
func _on_menu_shown(open: bool) -> void:
	if open:
		freeze(Hold.MENU)
	else:
		thaw(Hold.MENU)
	pass
