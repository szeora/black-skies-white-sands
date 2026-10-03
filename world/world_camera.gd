class_name WorldCamera
extends Camera3D

# The camera that walks with the party, framed the way Elden Ring frames its rider: behind and a
# little over the leader, looking past their head so they stand low on the screen with the world
# ahead of them, turned and tilted with the mouse or the right stick. Tilted down to look up, it
# swings under toward the leader's feet and shows the sky; its arm never goes into the ground
# (`ground_mask`), pulled in at once where the ground rises behind the party and let out again
# slowly. Whatever covers the leader on screen, leaves included, is cut through by the dressing's
# and the ground's shaders themselves (sight.gdshaderinc, fed by the Overworld). The rays this
# casts only decide the rest: once most of the leader's body is hidden (`CLOUDED_FROM` of them),
# `clouded` rises, which thins the crowns between them and the camera and fades any plain mesh in
# the way (a tower's walls).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EASE: float = 6.0
const ANGLE_LOW: float = -30.0
const ANGLE_HIGH: float = 85.0
const VEIL_MOST: float = 0.8
const VEIL_RATE: float = 5.0
const VEIL_DEPTH: int = 3
const VEIL_LINGER: float = 0.75
const VEIL_SPOTS: Array[Vector2] = [Vector2(-0.5, 0.3), Vector2(0.0, 0.3), Vector2(0.5, 0.3),
		Vector2(-0.5, 1.1), Vector2(0.0, 1.1), Vector2(0.5, 1.1), Vector2(-0.5, 1.8),
		Vector2(0.0, 1.8), Vector2(0.5, 1.8)]
const CLOUDED_FROM: float = 0.6
const CLOUD_RATE: float = 3.0
const FRAMING: CameraFraming = preload("res://world/framing.tres")
const TURN_RATE: float = 120.0
const TILT_RATE: float = 45.0
const MOUSE_TURN: float = 0.15
const MOUSE_TILT: float = 0.1
const TURN_EASE: float = 12.0
const TILT_LEAST: float = -25.0
const TILT_MOST: float = 60.0
const HIGH_REACH: float = 1.25
const ARM_MARGIN: float = 0.4
const ARM_LEAST: float = 1.5
const ARM_EASE: float = 2.0
const CLEARANCE: float = 0.35
const PLACED_FIRST: int = -8

# -------------------------------------------------------------------------------------------------

@export var bounds: Rect2 = Rect2()
@export var veil_mask: int = 1
@export var ground_mask: int = PhysicsLayers.GROUND
@export var turnable: bool = true

var angle: float = FRAMING.angle
var bearing: float = FRAMING.bearing
var distance: float = FRAMING.distance
var lift: float = FRAMING.lift
var clouded: float = 0.0

var target: Node3D = null
var focus: Vector3 = Vector3.ZERO

var _veiled: Dictionary[GeometryInstance3D, float] = {}
var _turn_to: float = FRAMING.bearing
var _tilt_to: float = FRAMING.angle
var _arm: float = FRAMING.distance
var _cloud_linger: float = 0.0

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
	_arm = _free_arm(_arm_way(), _reach())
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

# Tilts the camera by a number of degrees (positive looks further down on the party, negative
# swings it under to look up at the sky), easing there, held between `TILT_LEAST` and `TILT_MOST`.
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
# drawn position, so interpolating it again would only make it lag. It is placed before anything
# else runs its frame (`process_priority`), so whatever reads where it looks from (the
# see-through, the corner map) reads this frame's seat, never the last one's. Its lens is the
# shared framing's, so every place is seen alike.
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	process_priority = PLACED_FIRST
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
		var keen: float = Settings.camera_sensitivity
		turn(Input.get_axis(&"turn_left", &"turn_right") * TURN_RATE * keen * delta
				* Settings.look_sign(false))
		tilt(Input.get_axis(&"tilt_up", &"tilt_down") * TILT_RATE * keen * delta
				* Settings.look_sign(true))
	_hold_mouse(turning)
	bearing = _turn_to + (bearing - _turn_to) * exp(-TURN_EASE * delta)
	angle = _tilt_to + (angle - _tilt_to) * exp(-TURN_EASE * delta)
	var free: float = _free_arm(_arm_way(), _reach())
	_arm = free if free < _arm else free + (_arm - free) * exp(-ARM_EASE * delta)
	_place()
	_cloak(delta)
	pass

# Turns and tilts the camera with the mouse, whose pointer is hidden and held while it does, as
# fast as the player's camera sensitivity asks.
func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null or not _may_turn() \
			or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	turn(motion.relative.x * MOUSE_TURN * Settings.camera_sensitivity * Settings.look_sign(false))
	tilt(motion.relative.y * MOUSE_TILT * Settings.camera_sensitivity * Settings.look_sign(true))
	pass

# Gives the mouse back whenever this camera stops being the one that looks.
func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Works out how clouded the view of the subject is, the share of rays to its body that something
# solid stops, and eases `clouded` open once most are stopped and shut again once the view has
# stayed clear for a moment (`VEIL_LINGER`): walking along a tower's edge would otherwise open and
# shut it at every step. While it is open, the plain meshes in the way fade out (held in `_veiled`
# as the time left); dressing is left to its own see-through hole.
func _cloak(delta: float) -> void:
	var wanted: Dictionary[GeometryInstance3D, bool] = {}
	var hidden: int = 0
	if target != null and is_instance_valid(target):
		var across: Vector3 = global_basis.x
		for spot: Vector2 in VEIL_SPOTS:
			var to: Vector3 = target.global_position + Vector3.UP * spot.y + across * spot.x
			var bodies: Array[CollisionObject3D] = _blocking_along(to)
			if not bodies.is_empty():
				hidden += 1
			for body: CollisionObject3D in bodies:
				for child: Node in body.get_children():
					var mesh: GeometryInstance3D = child as GeometryInstance3D
					if mesh != null and not mesh.material_override is ShaderMaterial:
						wanted[mesh] = true
	_cloud_linger = VEIL_LINGER if float(hidden) >= CLOUDED_FROM * float(VEIL_SPOTS.size()) \
			else _cloud_linger - delta
	clouded = move_toward(clouded, 1.0 if _cloud_linger > 0.0 else 0.0, CLOUD_RATE * delta)
	if hidden > 0 and _cloud_linger > 0.0:
		for one: GeometryInstance3D in wanted:
			_veiled[one] = VEIL_LINGER
	var glide: float = minf(VEIL_RATE * delta, 1.0)
	for one: GeometryInstance3D in _veiled.keys():
		if not is_instance_valid(one):
			_veiled.erase(one)
			continue
		if not wanted.has(one) or _cloud_linger <= 0.0:
			_veiled[one] -= delta
		var goal: float = VEIL_MOST if _veiled[one] > 0.0 else 0.0
		one.transparency = lerpf(one.transparency, goal, glide)
		if goal == 0.0 and one.transparency < 0.01:
			one.transparency = 0.0
			_veiled.erase(one)
	pass

# The solid bodies one ray from the camera to a spot passes through, up to three deep.
func _blocking_along(to: Vector3) -> Array[CollisionObject3D]:
	var found: Array[CollisionObject3D] = []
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
		found.append(body)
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
# party it follows is not held (a talk, a panel, a fight) nor walking under the pause overlay,
# whose menu has the pointer and the right stick then.
func _may_turn() -> bool:
	if not turnable or not current:
		return false
	var body: PlayerBody = target as PlayerBody
	return body == null or (not body.is_frozen() and not body.walks_under_menu())

# Puts the camera on its orbit arm at the current angle and bearing, as long as the ground lets
# the arm reach, and never lower over the ground than `CLEARANCE`.
func _place() -> void:
	global_position = focus + _arm_way() * _arm
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if is_inside_tree() \
			else null
	if space != null:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 2.0)
		query.collision_mask = ground_mask
		var hit: Dictionary = space.intersect_ray(query)
		if not hit.is_empty():
			global_position.y = maxf(global_position.y,
					(hit.get("position") as Vector3).y + CLEARANCE)
	look_at(focus, Vector3.UP)
	pass

# The way out from the focus the arm runs, at the current angle and bearing.
func _arm_way() -> Vector3:
	var down: float = deg_to_rad(clampf(angle, ANGLE_LOW, ANGLE_HIGH))
	return Vector3(sin(yaw()) * cos(down), sin(down), cos(yaw()) * cos(down))

# How long the arm is at the current tilt: `distance` at the framing's own, drawing in to the
# framing's `near_distance` as it tilts down to look up, and a little longer looking down.
func _reach() -> float:
	if angle < FRAMING.angle:
		return lerpf(FRAMING.near_distance, distance, smoothstep(TILT_LEAST, FRAMING.angle,
				angle))
	return distance * lerpf(1.0, HIGH_REACH, smoothstep(FRAMING.angle, TILT_MOST, angle))

# How far out along a way the arm may reach, up to a length, before the ground stops it.
func _free_arm(way: Vector3, length: float) -> float:
	if not is_inside_tree():
		return length
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(focus,
			focus + way * (length + ARM_MARGIN))
	query.collision_mask = ground_mask
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return length
	return clampf(focus.distance_to(hit.get("position") as Vector3) - ARM_MARGIN, ARM_LEAST,
			length)
