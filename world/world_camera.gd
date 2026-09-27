class_name WorldCamera
extends Camera3D

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EASE: float = 6.0
const ANGLE_LOW: float = 5.0
const ANGLE_HIGH: float = 85.0
const VEIL_MOST: float = 0.8
const VEIL_RATE: float = 5.0
const VEIL_DEPTH: int = 3
const VEIL_LINGER: float = 0.75
const VEIL_REACH: float = 0.6
const VEIL_SPOTS: Array[Vector2] = [Vector2(0.0, 0.2), Vector2(0.0, 1.2), Vector2(0.0, 1.9),
		Vector2(-1.0, 1.2), Vector2(1.0, 1.2)]
const FRAMING: CameraFraming = preload("res://world/framing.tres")
const TURN_RATE: float = 120.0
const TILT_RATE: float = 45.0
const MOUSE_TURN: float = 0.15
const MOUSE_TILT: float = 0.1
const TURN_EASE: float = 12.0
const TILT_LEAST: float = 10.0
const TILT_MOST: float = 55.0

# -------------------------------------------------------------------------------------------------

@export var bounds: Rect2 = Rect2()
@export var veil_mask: int = 1
@export var turnable: bool = true

var angle: float = FRAMING.angle
var bearing: float = FRAMING.bearing
var distance: float = FRAMING.distance
var lift: float = FRAMING.lift

var target: Node3D = null
var focus: Vector3 = Vector3.ZERO

var _veiled: Dictionary[GeometryInstance3D, float] = {}
var _turn_to: float = FRAMING.bearing
var _tilt_to: float = FRAMING.angle

# =================================================================================================
# METHODS
# =================================================================================================

# Takes a node as the camera's subject and cuts to it.
func follow(one: Node3D) -> void:
	target = one
	jump_to_target()
	pass

# Puts the camera where it belongs at once, with no easing.
func jump_to_target() -> void:
	if target != null:
		focus = _aim()
	_place()
	pass

# The camera's bearing in radians.
func yaw() -> float:
	return deg_to_rad(bearing)

# Turns the camera round its subject by a number of degrees (positive turns the view to the
# right), easing there.
func turn(degrees: float) -> void:
	_turn_to -= degrees
	pass

# Tilts the camera by a number of degrees (positive looks further down on the party), easing
# there, held between `TILT_LEAST` and `TILT_MOST`.
func tilt(degrees: float) -> void:
	_tilt_to = clampf(_tilt_to + degrees, TILT_LEAST, TILT_MOST)
	pass

# Sets the camera's bearing in degrees at once, with no easing.
func face(degrees: float) -> void:
	_turn_to = degrees
	bearing = degrees
	_place()
	pass

# Sets the camera's tilt in degrees at once, with no easing.
func pitch_to(degrees: float) -> void:
	_tilt_to = clampf(degrees, TILT_LEAST, TILT_MOST)
	angle = _tilt_to
	_place()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes the camera out of physics interpolation: it is placed every frame, after the subject's
# drawn position, so interpolating it again would only make it lag. Its lens is the shared
# framing's, so every place is seen alike.
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	fov = FRAMING.fov
	pass

# Eases toward the subject and round to the bearing asked for, places the camera and fades
# whatever blocks the view. The easing is an exponential decay, so the camera trails the subject
# by the same distance at any frame rate.
func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		var aim: Vector3 = _aim()
		focus = aim + (focus - aim) * exp(-EASE * delta)
	var turning: bool = _may_turn()
	if turning:
		turn(Input.get_axis(&"turn_left", &"turn_right") * TURN_RATE * delta)
		tilt(Input.get_axis(&"tilt_up", &"tilt_down") * TILT_RATE * delta)
	_hold_mouse(turning)
	bearing = _turn_to + (bearing - _turn_to) * exp(-TURN_EASE * delta)
	angle = _tilt_to + (angle - _tilt_to) * exp(-TURN_EASE * delta)
	_place()
	_cloak(delta)
	pass

# Turns and tilts the camera with the mouse, whose pointer is hidden and held while it does.
func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null or not _may_turn() \
			or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	turn(motion.relative.x * MOUSE_TURN)
	tilt(motion.relative.y * MOUSE_TILT)
	pass

# Gives the mouse back whenever this camera stops being the one that looks.
func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Fades out the meshes between camera and subject, and fades back anything that has stayed clear
# of the view for a moment (`VEIL_LINGER`, held in `_veiled` as the time left): walking along a
# tower's edge would otherwise fade it in and out at every step, flashing the ground behind it.
func _cloak(delta: float) -> void:
	var wanted: Dictionary[GeometryInstance3D, bool] = {}
	if target != null and is_instance_valid(target):
		for one: GeometryInstance3D in _blocking():
			wanted[one] = true
	for one: GeometryInstance3D in wanted:
		_veiled[one] = VEIL_LINGER
	var glide: float = minf(VEIL_RATE * delta, 1.0)
	for one: GeometryInstance3D in _veiled.keys():
		if not is_instance_valid(one):
			_veiled.erase(one)
			continue
		if not wanted.has(one):
			_veiled[one] -= delta
		var goal: float = VEIL_MOST if _veiled[one] > 0.0 else 0.0
		one.transparency = lerpf(one.transparency, goal, glide)
		if goal == 0.0 and one.transparency < 0.01:
			one.transparency = 0.0
			_veiled.erase(one)
	pass

# The meshes the view of the subject passes through, up to three deep along each of a handful of
# rays: to its feet, chest and head, and a little to either side of it (along the screen), so a
# body half behind something counts as behind it.
func _blocking() -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	var across: Vector3 = global_basis.x
	for spot: Vector2 in VEIL_SPOTS:
		var to: Vector3 = target.global_position + Vector3.UP * spot.y \
				+ across * spot.x * VEIL_REACH
		for mesh: GeometryInstance3D in _blocking_along(to):
			if not found.has(mesh):
				found.append(mesh)
	return found

# The meshes one ray from the camera to a spot passes through, up to three deep.
func _blocking_along(to: Vector3) -> Array[GeometryInstance3D]:
	var found: Array[GeometryInstance3D] = []
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var skip: Array[RID] = []
	for step: int in range(VEIL_DEPTH):
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				global_position, to)
		query.collision_mask = veil_mask
		query.exclude = skip
		var hit: Dictionary = space.intersect_ray(query)
		var body: CollisionObject3D = hit.get("collider", null) as CollisionObject3D
		if body == null:
			break
		skip.append(body.get_rid())
		for child: Node in body.get_children():
			var mesh: GeometryInstance3D = child as GeometryInstance3D
			if mesh != null:
				found.append(mesh)
	return found

# The point the camera looks at: where the subject is drawn this frame, lifted, held inside the
# bounds. Walkers move on physics steps and are drawn between them, so following their physics
# position would judder at any frame rate that is not the physics rate.
func _aim() -> Vector3:
	var at: Vector3 = target.get_global_transform_interpolated().origin + Vector3.UP * lift
	if bounds.has_area():
		at.x = clampf(at.x, bounds.position.x, bounds.end.x)
		at.z = clampf(at.z, bounds.position.y, bounds.end.y)
	return at

# Hides and holds the mouse pointer while the camera is turned by it, and shows it again the moment
# anything else wants it (a talk, a panel, a fight, the pause menu).
func _hold_mouse(turning: bool) -> void:
	var wanted: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if turning \
			else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != wanted:
		Input.mouse_mode = wanted
	pass

# Whether the player may turn the camera now: it is the one drawn, it turns in this place, and the
# party it follows is not held (a talk, a panel, a fight).
func _may_turn() -> bool:
	if not turnable or not current:
		return false
	var body: PlayerBody = target as PlayerBody
	return body == null or not body.frozen

# Puts the camera on its orbit arm at the current angle, bearing and distance.
func _place() -> void:
	var down: float = deg_to_rad(clampf(angle, ANGLE_LOW, ANGLE_HIGH))
	var arm: Vector3 = Vector3(sin(yaw()) * cos(down), sin(down), cos(yaw()) * cos(down))
	global_position = focus + arm * distance
	look_at(focus, Vector3.UP)
	pass
