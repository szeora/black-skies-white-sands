extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PLAYER: PackedScene = preload("res://world/player_body.tscn")
const FRAMING: CameraFraming = preload("res://world/framing.tres")
const GALLOP: Vector3 = Vector3(0.0, 0.0, -20.0)

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _yard: Node3D = null
var _camera: WorldCamera = null
var _hero: PlayerBody = null
var _runner: CharacterBody3D = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Checks how the camera is steadied: speed felt by distance and a little by the lens, the
# point it trails leading a subject at speed, all of it still for a player who asked for less
# motion; a hard landing dipping the picture; a jump leaving the horizon where it was; and a
# foe locked on kept in the frame by height.
func _ready() -> void:
	await get_tree().process_frame
	_yard = Node3D.new()
	get_tree().root.add_child(_yard)
	_block(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0), PhysicsLayers.GROUND)
	_runner = CharacterBody3D.new()
	_yard.add_child(_runner)
	_runner.global_position = Vector3(40.0, 0.0, 0.0)
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_hero.dress(GameState.new_run().leader())
	_hero.global_position = Vector3(0.0, 0.1, 0.0)
	_camera = WorldCamera.new()
	_yard.add_child(_camera)
	_camera.make_current()
	await _frames(10)
	await _check_speed()
	await _check_dip()
	await _check_jump()
	await _check_quarry()
	print("CAMERA done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# At speed the camera stands back and opens its lens a little, and the point it trails leads
# the subject the way they go; at rest, and for a player who asked for less motion, none of it.
func _check_speed() -> void:
	_camera.follow(_runner)
	await _process_frames(30)
	var head: Vector3 = _runner.global_position + Vector3.UP * FRAMING.pivot
	var rest: float = _camera.full_reach()
	_expect(_camera.focus.distance_to(head) < 0.05 and is_equal_approx(_camera.fov, FRAMING.fov),
			"at rest the camera looks at its subject's head through the framing's lens: %.2f m "
			% _camera.focus.distance_to(head) + "off, %.1f degrees" % _camera.fov)
	_runner.velocity = GALLOP
	await _process_frames(120)
	var led: float = (_camera.focus - head).dot(GALLOP.normalized())
	_expect(led > 1.5 and _camera.full_reach() > rest * 1.1
			and _camera.fov > FRAMING.fov + 2.0 and _camera.fov < FRAMING.fov + 6.0,
			"at a gallop it leads the subject, stands back and opens the lens a little: "
			+ "%.2f m ahead, %.1f of %.1f m, %.1f degrees"
			% [led, _camera.full_reach(), rest, _camera.fov])
	Settings.set_switch(&"reduce_motion", true)
	await _process_frames(300)
	_expect(absf((_camera.focus - head).dot(GALLOP.normalized())) < 0.05
			and absf(_camera.full_reach() - rest) < 0.05
			and absf(_camera.fov - FRAMING.fov) < 0.1,
			"and does none of it for a player who asked for less motion: %.1f m, %.1f degrees"
			% [_camera.full_reach(), _camera.fov])
	Settings.set_switch(&"reduce_motion", false)
	_runner.velocity = Vector3.ZERO
	await _process_frames(60)
	pass

# A dip moves the picture down and lets it back, and not at all with screen shake off.
func _check_dip() -> void:
	_camera.dip(0.2)
	await _process_frames(2)
	var dipped: float = _camera.v_offset
	await _process_frames(40)
	var back: float = _camera.v_offset
	Settings.set_switch(&"screen_shake", false)
	_camera.dip(0.2)
	await _process_frames(2)
	_expect(dipped < -0.1 and absf(back) < 0.01 and absf(_camera.v_offset) < 0.01,
			"a hard landing dips the picture and lets it back, unless shake is off: %.2f then "
			% dipped + "%.2f, %.2f with it off" % [back, _camera.v_offset])
	Settings.set_switch(&"screen_shake", true)
	pass

# A jump leaves the horizon where it was: the camera follows the leader's height slowly while
# they are in the air, and is back on their head once they have landed.
func _check_jump() -> void:
	_camera.follow(_hero)
	await _frames(30)
	var ground: float = _hero.global_position.y
	var level: float = _camera.focus.y
	Input.action_press(MotionInput.JUMP)
	var rose: float = 0.0
	var followed: float = 0.0
	for tick: int in range(60):
		await get_tree().physics_frame
		rose = maxf(rose, _hero.global_position.y - ground)
		followed = maxf(followed, _camera.focus.y - level)
	Input.action_release(MotionInput.JUMP)
	await _frames(120)
	_expect(rose > 1.0 and followed < rose * 0.6
			and absf(_camera.focus.y - level) < 0.1,
			"a jump of %.2f m lifts what the camera looks at %.2f m, and it is back after"
			% [rose, followed])
	pass

# A foe locked on is kept in the frame by height: one high over the leader tilts the camera up
# after it, and one level with them leaves the tilt alone.
func _check_quarry() -> void:
	var foe: Node3D = Node3D.new()
	_yard.add_child(foe)
	foe.global_position = _hero.global_position + Vector3(0.0, 1.2, -8.0)
	_camera.face(0.0)
	_camera.pitch_to(FRAMING.angle)
	_camera.watch(foe)
	await _process_frames(90)
	var level: float = _camera.angle
	foe.global_position = _hero.global_position + Vector3(0.0, 12.0, -8.0)
	await _process_frames(120)
	var seen: Vector2 = _camera.unproject_position(foe.global_position)
	var tall: float = get_viewport().get_visible_rect().size.y
	_expect(absf(level - FRAMING.angle) < 2.0 and _camera.angle < level - 5.0
			and seen.y > 0.0 and seen.y < tall,
			"a foe level with the leader leaves the tilt alone, and one high over them tilts "
			+ "the camera up until it is in the frame: %.1f then %.1f degrees, at %.0f of %.0f"
			% [level, _camera.angle, seen.y, tall])
	_camera.watch(null)
	foe.queue_free()
	pass

# -------------------------------------------------------------------------------------------------

# Stands a solid box in the yard.
func _block(at: Vector3, size: Vector3, layer: int) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	var hull: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	hull.shape = box
	body.add_child(hull)
	body.collision_layer = layer
	body.collision_mask = 0
	_yard.add_child(body)
	body.global_position = at
	return body

# Lets the game run for a number of physics frames.
func _frames(count: int) -> void:
	for tick: int in range(count):
		await get_tree().physics_frame
	pass

# Lets the game run for a number of drawn frames, which is what the camera counts.
func _process_frames(count: int) -> void:
	for tick: int in range(count):
		await get_tree().process_frame
	pass

# Counts a check, and says whether it held.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
