class_name WorldCamera
extends Camera3D

# The camera that walks with the party, framed the way Elden Ring frames its rider: behind and a
# little over the leader, looking past their head so they stand low on the screen with the world
# ahead of them, turned and tilted with the mouse or the right stick. Tilted down to look up, it
# swings under toward the leader's feet and shows the sky. It rides a spring arm, as that game's
# does: a ball swept from the leader out along the arm stops at the first solid thing in its way
# (the ground, rock, anything built: `ARM_MASK`) and the camera sits there, in front of it, drawn
# in at once and let back out slowly once the way is clear. Nothing solid is ever looked through
# or faded. Trees are the one thing the arm passes, their trunks standing on a layer of their
# own: a tree between the camera and the party is opened round them instead (sight.gdshaderinc,
# fed by the Overworld).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EASE: float = 6.0
const ANGLE_LOW: float = -30.0
const ANGLE_HIGH: float = 85.0
const FRAMING: CameraFraming = preload("res://world/framing.tres")
const TURN_RATE: float = 120.0
const TILT_RATE: float = 45.0
const MOUSE_TURN: float = 0.15
const MOUSE_TILT: float = 0.1
const TURN_EASE: float = 12.0
const TILT_LEAST: float = -25.0
const TILT_MOST: float = 60.0
const HIGH_REACH: float = 1.25
const ARM_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.GROUND
const ARM_RADIUS: float = 0.4
const ARM_LEAST: float = 0.5
const ARM_EASE: float = 2.0
const NEAR_FADE: float = 1.5
const NEAR_LEAST: float = 0.25
const PLACED_FIRST: int = -8

# -------------------------------------------------------------------------------------------------

@export var bounds: Rect2 = Rect2()
@export var turnable: bool = true

var angle: float = FRAMING.angle
var bearing: float = FRAMING.bearing
var distance: float = FRAMING.distance
var lift: float = FRAMING.lift

var target: Node3D = null
var focus: Vector3 = Vector3.ZERO

var _turn_to: float = FRAMING.bearing
var _tilt_to: float = FRAMING.angle
var _arm: float = FRAMING.distance
var _ball: SphereShape3D = SphereShape3D.new()
var _subject_alpha: float = 1.0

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

# How long the arm stands now: its full reach at this tilt, or less while something solid holds
# it in.
func arm_length() -> float:
	return _arm

# How long the arm would stand at this tilt with nothing in its way.
func full_reach() -> float:
	return _reach()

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
	_ball.radius = ARM_RADIUS
	pass

# Eases toward the subject and round to the bearing asked for, and places the camera at the end
# of its arm: drawn in at once to whatever solid thing stands in the arm's way, and let back out
# slowly once it is clear. The easing is an exponential decay, so the camera trails the subject by
# the same distance at any frame rate.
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
	_fade_subject()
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
	return body == null or not body.is_frozen()

# Fades the leader the camera follows while its arm is drawn in close behind their head (from
# `NEAR_FADE` in, down to `NEAR_LEAST` of them at the arm's least), so a wall at their back never
# fills the screen with the inside of their body; whole again once the arm is let out. It writes
# only when what it wants has changed, and only on a leader it follows.
func _fade_subject() -> void:
	var leader: PlayerBody = target as PlayerBody
	if leader == null or not is_instance_valid(leader) or leader.body == null:
		return
	var wanted: float = lerpf(NEAR_LEAST, 1.0, smoothstep(ARM_LEAST, NEAR_FADE, _arm))
	if wanted > 0.99:
		wanted = 1.0
	if is_equal_approx(wanted, _subject_alpha) or (absf(wanted - _subject_alpha) < 0.02
			and wanted < 1.0):
		return
	_subject_alpha = wanted
	leader.body.set_alpha(wanted)
	pass

# Puts the camera at the end of its arm, at the current angle and bearing, looking at the focus.
func _place() -> void:
	global_position = focus + _arm_way() * _arm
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

# How far out along a way the arm may reach, up to a length, before something solid stops it: a
# ball as wide as the camera needs clear round it, swept out from the focus, so the camera never
# sits in the ground or a wall nor near enough to one to look through it; and a thin ray along
# the arm as well, since a ball that already touches something where it starts (the leader with
# their back to a wall) passes through it unseen, the way Jolt sweeps a shape.
func _free_arm(way: Vector3, length: float) -> float:
	if not is_inside_tree():
		return length
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = _ball
	query.transform = Transform3D(Basis.IDENTITY, focus)
	query.motion = way * length
	query.collision_mask = ARM_MASK
	var free: float = length * space.cast_motion(query)[0]
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(focus,
			focus + way * (length + ARM_RADIUS))
	ray.collision_mask = ARM_MASK
	var hit: Dictionary = space.intersect_ray(ray)
	if not hit.is_empty():
		free = minf(free, focus.distance_to(hit.get("position") as Vector3) - ARM_RADIUS)
	return clampf(free, ARM_LEAST, length)
