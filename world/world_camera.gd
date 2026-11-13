class_name WorldCamera
extends Camera3D

# The camera that walks with the party, framed the way Elden Ring frames its rider: behind and a
# little over the leader, looking past their head so they stand low on the screen with the world
# ahead of them, turned and tilted with the mouse or the right stick. Tilted down to look up, it
# swings under toward the leader's feet and shows the sky. It rides a spring arm, as that game's
# does, turning about the leader's head (the framing's `pivot`): a ball swept from their head out
# along the arm stops at the first solid thing in its way (the ground, rock, anything built:
# `ARM_MASK`) and the camera sits there, in front of it, drawn in at once and let back out slowly
# once the way is clear. As it comes in, what it looks at comes down from over their head to
# their head itself, so a camera hemmed in by a wall ends close in front of them, looking at them,
# never over their head. It never goes under the ground or under the water. Nothing solid is ever
# looked through or faded. Trees are the one thing the arm passes, their trunks standing on a
# layer of their own: a tree between the camera and the party is opened round them instead
# (sight.gdshaderinc, fed by the Overworld).
#
# It is steadied four ways (the `[Effects]` branch, November 2026; documents/EFFECTS.md §7).
# **A jump does not move the horizon**: while the leader is in the air the camera follows their
# height slowly, on a leash, and catches up as they land. **It leads a leader at speed**: what
# it trails is a point ahead of them, the way they go, further the faster, so a camera that
# eases after a gallop is not left looking at where they were. **Speed is felt by distance
# before the lens**: it stands back a little at a sprint, a dash or a gallop, and opens the
# lens less than it did. **What the leader is locked on is kept in the frame** by height as
# well as by bearing: a foe high over them or far under tilts the camera after it, and only
# then. A hard landing dips the picture and lets it back (`dip()`). The lead, the standing
# back and the lens stand still for a player who asked for less motion, and the dip with
# screen shake off.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EASE: float = 6.0
const EASE_ALOFT: float = 2.0
const LEASH: float = 1.5
const LEAD_FROM: float = 4.0
const LEAD_MOST: float = 2.5
const LEAD_EASE: float = 2.0
const SPEED_PULL: float = 0.15
const QUARRY_BAND: Vector2 = Vector2(0.15, 0.65)
const QUARRY_TILT: float = 40.0
const DIP_MOST: float = 0.3
const DIP_FALL: float = 1.5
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
const MOUNTED_REACH: float = 1.75
const ARM_MASK: int = PhysicsLayers.WORLD | PhysicsLayers.GROUND
const ARM_RADIUS: float = 0.2
const ARM_LEAST: float = 0.05
const ARM_EASE: float = 2.0
const NEAR_FADE: float = 0.2
const NEAR_LEAST: float = 0.25
const WATER_CLEARANCE: float = 0.25
const PLACED_FIRST: int = -8
const CARRIED: float = 0.5
const QUARRY_NEAR: float = 0.75
const SPEED_FROM: float = 9.0
const SPEED_FULL: float = 18.0
const SPEED_LENS: float = 4.0
const LENS_EASE: float = 5.0
const SHAKE_FALL: float = 1.2
const SHAKE_RATE: float = 30.0
const SHAKE_MOST: float = 0.15

# -------------------------------------------------------------------------------------------------

@export var turnable: bool = true

var angle: float = FRAMING.angle
var bearing: float = FRAMING.bearing
var distance: float = FRAMING.distance
var lift: float = FRAMING.lift
var pivot: float = FRAMING.pivot
var aside: float = FRAMING.aside

var target: Node3D = null
var focus: Vector3 = Vector3.ZERO
var quarry: Node3D = null

var _turn_to: float = FRAMING.bearing
var _tilt_to: float = FRAMING.angle
var _arm: float = FRAMING.distance
var _ball: SphereShape3D = SphereShape3D.new()
var _subject_alpha: float = 1.0
var _riding: float = 0.0
var _shake: float = 0.0
var _shake_clock: float = 0.0
var _lead: Vector3 = Vector3.ZERO
var _hurry: float = 0.0
var _dip: float = 0.0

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
	_lead = Vector3.ZERO
	var arm: Vector3 = _arm_vector()
	_arm = _free_arm(arm.normalized(), arm.length())
	_place()
	pass

# Keeps a point of the world ahead from now on (what the leader is locked on), or none: while
# it does, the camera comes round by itself to look past the leader at the point, and the mouse
# and the stick no longer turn it (they tilt it still, and a flick of them moves the lock).
func watch(point: Node3D) -> void:
	quarry = point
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
	return _arm_vector().length()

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

# Shakes the camera for a moment (a blow the leader takes), unless the player has turned shake
# off: it adds to what still shakes, up to `SHAKE_MOST`, and dies away by itself.
func jolt(power: float) -> void:
	if not Settings.screen_shake:
		return
	_shake = minf(_shake + power, SHAKE_MOST)
	pass

# Dips the picture for a moment (the leader landing hard), unless the player has turned shake
# off: it adds to what is still dipped, up to `DIP_MOST`, and comes back by itself.
func dip(power: float) -> void:
	if not Settings.screen_shake:
		return
	_dip = minf(_dip + power, DIP_MOST)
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
# the same distance at any frame rate; but not in height while something carries the subject
# (the Tower's lift), which it follows exactly, and more slowly in height while the subject is
# in the air, on a leash, so a jump leaves the horizon where it was. What it trails is a point
# a little ahead of a subject at a run (`_lead_ahead()`).
func _process(delta: float) -> void:
	if target != null and is_instance_valid(target):
		var aim: Vector3 = _aim() + _lead_ahead(delta)
		var height: float = focus.y
		focus = aim + (focus - aim) * exp(-EASE * delta)
		if _aloft():
			focus.y = clampf(aim.y + (height - aim.y) * exp(-EASE_ALOFT * delta),
					aim.y - LEASH, aim.y + LEASH)
		if _carried():
			focus.y = aim.y
		if _buried(focus):
			focus = aim
	var turning: bool = _may_turn()
	var kept: bool = _keep_quarry_ahead()
	if turning:
		var keen: float = Settings.camera_sensitivity
		if not kept:
			turn(Input.get_axis(&"turn_left", &"turn_right") * TURN_RATE * keen * delta
					* Settings.look_sign(false))
		tilt(Input.get_axis(&"tilt_up", &"tilt_down") * TILT_RATE * keen * delta
				* Settings.look_sign(true))
	_hold_mouse(turning)
	bearing = _turn_to + (bearing - _turn_to) * exp(-TURN_EASE * delta)
	angle = _tilt_to + (angle - _tilt_to) * exp(-TURN_EASE * delta)
	var seated: float = 1.0 if _seat_height() > 0.0 else 0.0
	_riding = seated + (_riding - seated) * exp(-EASE * delta)
	var arm: Vector3 = _arm_vector()
	var free: float = _free_arm(arm.normalized(), arm.length())
	_arm = free if free < _arm else free + (_arm - free) * exp(-ARM_EASE * delta)
	_place()
	_fade_subject()
	_widen_lens(delta)
	_run_shake(delta)
	pass

# Turns and tilts the camera with the mouse, whose pointer is hidden and held while it does, as
# fast as the player's camera sensitivity asks.
func _unhandled_input(event: InputEvent) -> void:
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if motion == null or not _may_turn() \
			or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if quarry == null:
		turn(motion.relative.x * MOUSE_TURN * Settings.camera_sensitivity
				* Settings.look_sign(false))
	tilt(motion.relative.y * MOUSE_TILT * Settings.camera_sensitivity * Settings.look_sign(true))
	pass

# Gives the mouse back whenever this camera stops being the one that looks.
func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Runs the shake and the dip down and moves the picture by what is left of them: the lens's own
# offsets, so where the camera stands, and everything that reads it, is never moved.
func _run_shake(delta: float) -> void:
	_shake = maxf(_shake - SHAKE_FALL * delta, 0.0)
	_dip = maxf(_dip - DIP_FALL * delta, 0.0)
	_shake_clock += delta * SHAKE_RATE
	h_offset = sin(_shake_clock * 1.7) * _shake
	v_offset = cos(_shake_clock * 2.3) * _shake - _dip
	pass

# Has speed felt as the subject goes faster than a run (a dash, a slide, a gallop, a jump out
# of any): the camera stands back a little (`_reach()` reads `_hurry`) and the lens opens a
# little, both eased in and back; not for a player who asked for less motion
# (Settings.reduce_motion).
func _widen_lens(delta: float) -> void:
	var body: CharacterBody3D = target as CharacterBody3D
	var speed: float = Walker.flat(body.velocity).length() if body != null \
			and is_instance_valid(body) else 0.0
	var wanted: float = 0.0 if Settings.reduce_motion \
			else smoothstep(SPEED_FROM, SPEED_FULL, speed)
	_hurry = wanted + (_hurry - wanted) * exp(-LENS_EASE * delta)
	fov = FRAMING.fov + SPEED_LENS * _hurry
	pass

# How far ahead of the subject the camera looks, the way they go: nothing at a stroll, up to
# `LEAD_MOST` at speed, eased so a turn swings it round; nothing while they are locked on a
# foe, which is what is looked at then, nor for a player who asked for less motion.
func _lead_ahead(delta: float) -> Vector3:
	var body: CharacterBody3D = target as CharacterBody3D
	var wanted: Vector3 = Vector3.ZERO
	if body != null and quarry == null and not Settings.reduce_motion:
		var going: Vector3 = Walker.flat(body.velocity)
		if going.length() > 0.01:
			wanted = going.normalized() * LEAD_MOST \
					* smoothstep(LEAD_FROM, SPEED_FULL, going.length())
	_lead = wanted + (_lead - wanted) * exp(-LEAD_EASE * delta)
	return _lead

# Whether the subject is in the air: a walker that has left the ground and is not carried.
func _aloft() -> bool:
	var walker: Walker = target as Walker
	return walker != null and walker.airborne and not walker.swimming

# Turns the bearing asked for toward the point kept ahead, the short way round, and tilts
# after it when it stands too high or too low on the screen to be seen well (`QUARRY_BAND`, as
# shares of the screen's height from its top: a foe high over the leader, or far under);
# whether there is one. A point all but over the leader's head turns nothing.
func _keep_quarry_ahead() -> bool:
	if quarry == null or not is_instance_valid(quarry):
		quarry = null
		return false
	var held: Vector3 = quarry.get_global_transform_interpolated().origin
	var toward: Vector3 = held - focus
	toward.y = 0.0
	if toward.length() > QUARRY_NEAR:
		var wanted: float = atan2(-toward.x, -toward.z)
		_turn_to = bearing + rad_to_deg(angle_difference(deg_to_rad(bearing), wanted))
	if is_inside_tree() and current and not is_position_behind(held):
		var tall: float = get_viewport().get_visible_rect().size.y
		var high: float = unproject_position(held).y / maxf(tall, 1.0)
		var off: float = clampf((QUARRY_BAND.x - high) * 4.0, 0.0, 1.0) \
				- clampf((high - QUARRY_BAND.y) * 4.0, 0.0, 1.0)
		tilt(-off * QUARRY_TILT * get_process_delta_time())
	return true

# The point the arm turns about: the subject's head where they are drawn this frame (higher on
# a mount). Walkers move on physics steps and are drawn between them, so following their
# physics position would judder at any frame rate that is not the physics rate.
func _aim() -> Vector3:
	return target.get_global_transform_interpolated().origin \
			+ Vector3.UP * (pivot + _seat_height())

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

# Whether a point lies inside something solid the arm stops at: an eased focus trailing a leader
# round the corner of a rock can cut into it, and an arm swept from inside a rock passes through
# it unseen, so a buried focus is put back on the leader's head at once.
func _buried(point: Vector3) -> bool:
	if not is_inside_tree():
		return false
	return SpaceQuery.inside(get_world_3d(), point, ARM_MASK)

# Whether the subject stands on something moving it, such as the Tower's lift: trailing its height
# by the easing then would sink the focus into the deck going up (and snap it back, over and over)
# and leave it hanging over the head going down.
func _carried() -> bool:
	var body: CharacterBody3D = target as CharacterBody3D
	return body != null and body.is_on_floor() \
			and body.get_platform_velocity().length() > CARRIED

# How much higher than on foot the leader's head is carried: a rider's seat on their mount.
func _seat_height() -> float:
	var leader: PlayerBody = target as PlayerBody
	if leader == null or not is_instance_valid(leader) or leader.body == null:
		return 0.0
	return leader.body.lift()

# Fades the leader the camera follows while its arm has come in so close it is all but inside
# their head (from `NEAR_FADE` in, down to `NEAR_LEAST` of them at the arm's least): only where
# nothing at all is left between their head and a wall; whole again once the arm is let out. It
# writes only when what it wants has changed, and only on a leader it follows.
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

# Puts the camera on its arm, as far out as it stands, looking where the framing looks: `lift`
# over the leader's feet at the arm's full reach, coming down to their head as the arm comes in,
# so the camera always looks the same way and a short arm looks at them, never past them.
func _place() -> void:
	var arm: Vector3 = _arm_vector()
	var share: float = clampf(_arm / maxf(arm.length(), 0.001), 0.0, 1.0)
	global_position = focus + arm * share
	var looked_at: Vector3 = focus + (Vector3.UP * (lift - pivot) + _right() * aside) * share
	if global_position.distance_to(looked_at) > 0.01:
		look_at(looked_at, Vector3.UP)
	pass

# The whole arm, from the leader's head to where the camera stands with nothing in its way: up
# to the height the framing looks from, aside over their shoulder, and out along the current
# angle and bearing. The camera looks along the arm's way from there and not at the leader
# (`_place()` moves what it looks at aside as far), so they stand to the left of the middle with
# the world ahead open beside them, the way Deadlock frames its hero; and since the shift is
# part of the arm, the sweep that stops the arm at a wall covers it.
func _arm_vector() -> Vector3:
	return Vector3.UP * (lift - pivot) + _right() * aside + _arm_way() * _reach()

# The camera's right on the level at the current bearing.
func _right() -> Vector3:
	return Vector3(cos(yaw()), 0.0, -sin(yaw()))

# The way out from the focus the arm runs, at the current angle and bearing.
func _arm_way() -> Vector3:
	var down: float = deg_to_rad(clampf(angle, ANGLE_LOW, ANGLE_HIGH))
	return Vector3(sin(yaw()) * cos(down), sin(down), cos(yaw()) * cos(down))

# How long the arm is at the current tilt: `distance` at the framing's own, drawing in to the
# framing's `near_distance` as it tilts down to look up, and a little longer looking down; and
# longer again while the leader rides, easing out as they mount and in as they get down, so the
# horse is seen whole as Elden Ring shows Torrent; and a little longer at speed (`_hurry`).
func _reach() -> float:
	var mounted: float = lerpf(1.0, MOUNTED_REACH, _riding) * (1.0 + SPEED_PULL * _hurry)
	if angle < FRAMING.angle:
		return lerpf(FRAMING.near_distance, distance, smoothstep(TILT_LEAST, FRAMING.angle,
				angle)) * mounted
	return distance * lerpf(1.0, HIGH_REACH, smoothstep(FRAMING.angle, TILT_MOST, angle)) \
			* mounted

# How far out along a way the arm may reach, up to a length, before something solid stops it: a
# ball as wide as the camera needs clear round it, swept out from the leader's head, so the
# camera never sits in the ground or a wall nor near enough to one to look through it; a thin ray
# along the arm as well, since a ball that already touches something where it starts (the leader
# with their back to a wall) passes through it unseen, the way Jolt sweeps a shape; and short of
# any water's surface, so it never looks up from under a pool or the sea. It never comes in past
# what stopped it, however close that is.
func _free_arm(way: Vector3, length: float) -> float:
	if not is_inside_tree():
		return length
	var world: World3D = get_world_3d()
	var free: float = length * SpaceQuery.sweep(world, _ball, Transform3D(Basis.IDENTITY, focus),
			way * length, ARM_MASK)
	var hit: PhysicsIntersectRayResult3D = SpaceQuery.ray(world, focus,
			focus + way * (length + ARM_RADIUS), ARM_MASK)
	if hit != null:
		free = minf(free, focus.distance_to(hit.get_position()) - ARM_RADIUS)
	free = minf(free, _above_water(way, free))
	return clampf(free, ARM_LEAST, length)

# How far out along a way the arm may reach before it would dip under the water lying under its
# end, by `WATER_CLEARANCE`: as far as asked where no water is, or where the leader's head is
# under the water already.
func _above_water(way: Vector3, length: float) -> float:
	if way.y >= 0.0 or not is_inside_tree():
		return length
	var end: Vector3 = focus + way * length
	var water: Vector2 = WaterBody.deepest_at(get_tree(), end.x, end.z)
	var floor_height: float = water.x + WATER_CLEARANCE
	if water.y <= 0.0 or end.y >= floor_height or focus.y <= floor_height:
		return length
	return (focus.y - floor_height) / -way.y
