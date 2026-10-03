class_name PlayerBody
extends Walker

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal interacted()
signal jumped()
signal dashed(way: Vector3)
signal changed_way()

# -------------------------------------------------------------------------------------------------

enum Hold { BANTER, RESIDENT, NPC, PANEL, BATTLE, DOOR, MENU }

# -------------------------------------------------------------------------------------------------

@export var speed: float = 6.0
@export var grip: float = 12.0
@export var sight: float = 24.0

# -------------------------------------------------------------------------------------------------

const SLOT_BACK: float = 1.75
const SLOT_ASIDE: float = 1.75
const SLOT_TAIL: float = 3.5

# -------------------------------------------------------------------------------------------------

@onready var body: Avatar = %Body

var _holds: Array[Hold] = []
var _shelter: float = 0.0
var _menu_walk: bool = false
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

# Whether the player is walking under the pause overlay, where only walking answers.
func walks_under_menu() -> bool:
	return _menu_walk

# Dresses the body as the Character leading the party: their model, in their colour.
func dress(one: Character) -> void:
	body.dress(one)
	pass

# How fast the leader walks right now: its speed, half again while it runs, and faster on a mount
# or in a beast's shape.
func pace() -> float:
	return speed * (RUN_SCALE if running and not swimming else 1.0) * gait()

# Uses what the leader's archetypes give them to cross the world with, on the feature key: a
# Knight gets down from their mount or back on it, a Druid changes shape or back, and one who is
# both goes round the three. Says whether anything changed.
func change_way() -> bool:
	if mount_kept == null and shape_kept == null:
		return false
	if airborne or swimming or sliding:
		return false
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
	return PlayerBody.slot_behind(global_position, rotation.y, place)

# Where the follower at a place stands behind a leader who is at a point and turned so far: the
# party's diamond, one behind either shoulder and the third at the tail, and a second diamond
# behind that for whoever a Summoner called. Anything that stands the party as it marches (the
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

# Holds still while a page of the pause menu is open over the world, which runs on beneath it,
# and only walks while its overlay is up.
func _enter_tree() -> void:
	PauseMenu.shown.connect(_on_menu_shown)
	PauseMenu.walking.connect(_on_menu_walking)
	pass

# Lets go of the pause menu when leaving, so no hold outlives the scene.
func _exit_tree() -> void:
	PauseMenu.shown.disconnect(_on_menu_shown)
	PauseMenu.walking.disconnect(_on_menu_walking)
	pass

# Walks on screen-relative input, so up is up whichever way the camera faces. The jump button
# jumps; the dash button dashes the way the stick points (or the leader faces), in the air too,
# and dropping into a slide on a descent; held, it runs, and keeps a slide going; the feature
# button mounts, dismounts or changes shape. Under the pause overlay it only walks, on the
# walking keys and the left stick, since the arrows and the D-pad are the menu's then.
func _physics_process(delta: float) -> void:
	_shelter = maxf(_shelter - delta, 0.0)
	var steer: Vector2 = Vector2.ZERO
	var held: bool = false
	if _menu_walk and not is_frozen():
		steer = Settings.walk_vector()
	elif not is_frozen():
		steer = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
		held = _run_held(steer)
		if Input.is_action_just_pressed(&"jump") and jump():
			jumped.emit()
		if Input.is_action_just_pressed(&"dash") and dash(_screen(steer)):
			dashed.emit(_screen(steer))
		if Input.is_action_just_pressed(&"feature"):
			change_way()
	running = held
	if sliding and not held and slide_age() > SLIDE_HOLD:
		stop_sliding()
	move(_screen(steer) * pace(), grip, delta)
	pass

# Announces an interact press, for whatever the player is standing at, except under the pause
# overlay, whose choices the same key opens.
func _unhandled_input(event: InputEvent) -> void:
	if not is_frozen() and not _menu_walk and event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		interacted.emit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Whether the leader runs: while the dash button is held or, for a player who asked to keep
# running (Settings.keep_running), from a dash until they stop walking.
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
	changed_way.emit()
	return true

# Turns stick or key input into a world direction, read off the camera's facing.
func _screen(steer: Vector2) -> Vector3:
	var view: Camera3D = get_viewport().get_camera_3d()
	if view == null:
		return Vector3(steer.x, 0.0, steer.y)
	var right: Vector3 = Walker.flat(view.global_basis.x).normalized()
	var back: Vector3 = Walker.flat(view.global_basis.z).normalized()
	return right * steer.x + back * steer.y

# Freezes or thaws the player as the pause menu opens or closes.
func _on_menu_shown(open: bool) -> void:
	_menu_walk = false
	if open:
		freeze(Hold.MENU)
	else:
		thaw(Hold.MENU)
	pass

# Lets the player walk while the pause overlay is up, and holds them again when a page opens over
# it (PauseMenu.walking).
func _on_menu_walking(on: bool) -> void:
	_menu_walk = on
	if on:
		thaw(Hold.MENU)
	elif PauseMenu.active:
		freeze(Hold.MENU)
	pass
