extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PLAYER: PackedScene = preload("res://world/player_body.tscn")
const FOLLOWER: PackedScene = preload("res://world/follower.tscn")
const HORSE: Beast = preload("res://characters/beasts/spectral_horse.tres")
const SLOPE: float = 20.0
const HOME: Vector3 = Vector3(0.0, 0.1, 40.0)
const BY_WALL: Vector3 = Vector3(0.0, 0.1, -18.7)
const ON_RAMP: Vector3 = Vector3(40.0, 9.2, -13.9)
const ON_STAIR: Vector3 = Vector3(-40.0, 9.2, -13.9)
const ON_LEDGE: Vector3 = Vector3(80.0, 4.1, -2.0)

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _yard: Node3D = null
var _hero: PlayerBody = null
var _mate: Follower = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Moves a leader and a companion about a yard built for it (level ground, a wall, a ramp, a
# stair, a ledge), through every way a walker moves and what each costs.
func _ready() -> void:
	await get_tree().process_frame
	_build_yard()
	await _frames(30)
	await _check_stamina()
	await _check_jumps()
	await _check_air_moves()
	await _check_dash_jump()
	await _check_run()
	await _check_slides()
	await _check_wall_kick()
	await _check_ledge()
	await _check_follower()
	await _check_holds()
	print("MOTION done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Three charges, each paying for one dash; a fourth dash is refused; a charge comes back in its
# time, half of it in half the time.
func _check_stamina() -> void:
	var stamina: Stamina = _hero.stamina
	_expect(stamina.charges == 3 and is_equal_approx(stamina.level, 3.0),
			"a walker starts with its three charges whole")
	var dashes: int = 0
	for turn: int in range(4):
		await _tap(MotionInput.DASH)
		dashes += 1 if _hero.dashing() else 0
		await _frames(30)
	_expect(dashes == 3 and stamina.level < 1.0,
			"three dashes spend the three charges, and a fourth is refused: %d dashed" % dashes)
	stamina.fill()
	await _tap(MotionInput.DASH)
	await _frames(roundi(stamina.charge_time * 30.0))
	var half: float = stamina.level
	await _frames(roundi(stamina.charge_time * 30.0) + 4)
	print("stamina: %.2f half way, %.2f after a charge's time" % [half, stamina.level])
	_expect(absf(half - 2.5) < 0.05 and is_equal_approx(stamina.level, 3.0),
			"a spent charge refills in its time: %.2f half way" % half)
	pass

# A jump is free and rises about 1.7 m held, and less when the button is let go at once.
func _check_jumps() -> void:
	await _place(HOME)
	var held: float = await _jump_peak(40)
	var tapped: float = await _jump_peak(1)
	print("jump: %.2f m held, %.2f m tapped" % [held, tapped])
	_expect(held > 1.5 and held < 2.0 and is_equal_approx(_hero.stamina.level, 3.0),
			"a jump costs nothing and rises about 1.7 m: %.2f m" % held)
	_expect(tapped < held * 0.75, "let go at once, it is cut short: %.2f m" % tapped)
	pass

# In the air a walker has one more jump and one dash, each for a charge, until it lands.
func _check_air_moves() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	Input.action_press(MotionInput.JUMP)
	await _frames(12)
	Input.action_release(MotionInput.JUMP)
	await _frames(1)
	var low: float = _hero.global_position.y
	Input.action_press(MotionInput.JUMP)
	await _frames(2)
	var again: bool = _state() == &"AirJump"
	await _frames(14)
	var high: float = _hero.global_position.y
	Input.action_release(MotionInput.JUMP)
	_expect(again and high > low + 0.75 and _charges(2.0),
			"a second jump in the air costs a charge and rises again: %.2f m more" % (high - low))
	var before: float = _hero.stamina.level
	await _tap(MotionInput.JUMP)
	_expect(_hero.stamina.level >= before, "and there is no third before landing")
	var spent: float = _hero.stamina.level
	var from: Vector3 = _hero.global_position
	await _tap(MotionInput.DASH)
	var bursting: bool = _state() == &"AirDash" and _hero.airborne
	await _frames(14)
	var burst: float = Walker.flat(_hero.global_position - from).length()
	_expect(bursting and burst > 2.5 and _charges(spent - 1.0),
			"a dash in the air costs a charge and bursts %.1f m" % burst)
	_hero.stamina.fill()
	await _tap(MotionInput.DASH)
	_expect(_state() != &"AirDash" and is_equal_approx(_hero.stamina.level, 3.0),
			"and only once before landing, whatever stamina is left")
	await _land()
	pass

# A jump pressed during a dash springs out of it keeping its speed, for a charge more, and
# carries much further than a jump from a walk.
func _check_dash_jump() -> void:
	await _place(HOME)
	_hold(Vector2.UP)
	await _frames(30)
	var plain: float = await _jump_reach(false)
	await _place(HOME)
	_hero.stamina.fill()
	_hold(Vector2.UP)
	await _frames(30)
	var sprung: float = await _jump_reach(true)
	_hold(Vector2.ZERO)
	print("dash-jump: %.1f m against %.1f m from a walk" % [sprung, plain])
	_expect(sprung > plain * 1.4 and is_equal_approx(floorf(_hero.stamina.level), 1.0),
			"a dash-jump costs two charges in all and outdistances a jump: %.1f against %.1f m"
			% [sprung, plain])
	pass

# Out of a dash the leader runs on a moment, half again as fast, then walks.
func _check_run() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	_hold(Vector2.UP)
	await _frames(40)
	var walking: float = Walker.flat(_hero.velocity).length()
	await _tap(MotionInput.DASH)
	await _frames(40)
	var running: float = Walker.flat(_hero.velocity).length()
	var shown: StringName = _state()
	await _frames(90)
	var after: float = Walker.flat(_hero.velocity).length()
	_hold(Vector2.ZERO)
	print("run: %.1f m/s walking, %.1f after a dash (%s), %.1f later" % [walking, running, shown,
			after])
	_expect(shown == &"Run" and running > walking * 1.4,
			"a dash leaves the leader running a moment: %.1f against %.1f m/s"
			% [running, walking])
	_expect(_state() == &"Walk" and absf(after - walking) < 0.5,
			"and then walking again: %.1f m/s" % after)
	pass

# Crouch slides for nothing: at a run on the level, and down a ramp or a stair from a walk,
# where it gathers speed; never from a walk on the level, nor standing; and a jump out of a
# slide keeps its speed.
func _check_slides() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	await _tap(MotionInput.CROUCH)
	var standing: bool = _hero.sliding
	_hold(Vector2.UP)
	await _frames(40)
	Input.action_press(MotionInput.CROUCH)
	await _frames(6)
	var walking: bool = _hero.sliding
	Input.action_release(MotionInput.CROUCH)
	_expect(not standing and not walking,
			"crouch does not slide a walker standing, nor one walking on the level")
	await _tap(MotionInput.DASH)
	await _frames(20)
	Input.action_press(MotionInput.CROUCH)
	await _frames(6)
	var at_run: bool = _hero.sliding and _hero.body.motion == Avatar.Motion.SLIDE
	var charges: float = _hero.stamina.level
	Input.action_press(MotionInput.JUMP)
	await _frames(12)
	var carried: float = Walker.flat(_hero.velocity).length()
	Input.action_release(MotionInput.JUMP)
	Input.action_release(MotionInput.CROUCH)
	_expect(at_run and charges > 1.9,
			"at a run it slides, for no charge: %.2f left after the dash's one" % charges)
	_expect(not _hero.sliding and carried > 7.0,
			"and a jump out of the slide keeps its speed: %.1f m/s in the air" % carried)
	await _land()
	_hold(Vector2.ZERO)
	for where: Vector3 in [ON_RAMP, ON_STAIR]:
		await _place(where)
		_hold(Vector2.DOWN)
		await _frames(20)
		var walked: float = Walker.flat(_hero.velocity).length()
		Input.action_press(MotionInput.CROUCH)
		await _frames(45)
		var slid: float = Walker.flat(_hero.velocity).length()
		var sliding: bool = _hero.sliding
		var stairs: bool = _hero.on_stairs()
		Input.action_release(MotionInput.CROUCH)
		_hold(Vector2.ZERO)
		await _frames(40)
		print("slide: %.1f m/s walking down, %.1f sliding, stairs %s" % [walked, slid, stairs])
		_expect(sliding and slid > walked * 1.2 and stairs == (where == ON_STAIR),
				"down %s it slides from a walk and gathers speed: %.1f against %.1f m/s" % [
				"a stair" if where == ON_STAIR else "a ramp", slid, walked])
		_expect(not _hero.sliding, "and letting go of crouch stands them up again")
	pass

# A jump pressed in the air beside a wall kicks off it, away and up, for nothing; and each kick
# before landing rises less.
func _check_wall_kick() -> void:
	await _place(BY_WALL)
	_hero.stamina.fill()
	Input.action_press(MotionInput.JUMP)
	await _frames(10)
	Input.action_release(MotionInput.JUMP)
	await _frames(1)
	await _tap(MotionInput.JUMP)
	var kicked: bool = _state() == &"WallKick"
	var away: float = _hero.velocity.z
	_expect(kicked and away > 4.0 and is_equal_approx(_hero.stamina.level, 3.0),
			"a jump in the air by a wall kicks off it for no charge: %.1f m/s away" % away)
	var kick: MotionWallKick = _hero.machine.find(&"WallKick") as MotionWallKick
	kick.begin(Vector3.BACK)
	_hero.machine.change_state(_hero.machine.find(&"Fall"), true)
	_hero.machine.change_state(kick, true)
	var second: float = _hero.velocity.y
	_expect(is_equal_approx(second, kick.rise * kick.fade),
			"a second kick before landing rises less: %.1f of %.1f m/s" % [second, kick.rise])
	await _land()
	_expect(_hero.wall_kicks == 0, "and landing gives the kick its strength back")
	pass

# Walking off a ledge leaves a moment in which a jump is still a jump from the ground, free.
func _check_ledge() -> void:
	await _place(ON_LEDGE)
	_hero.stamina.fill()
	_hold(Vector2.UP)
	var waited: int = 0
	while _hero.is_on_floor() and waited < 120:
		await _frames(1)
		waited += 1
	while _state() != &"Fall" and waited < 240:
		await _frames(1)
		waited += 1
	await _tap(MotionInput.JUMP)
	var sprang: bool = _state() == &"Jump"
	_hold(Vector2.ZERO)
	_expect(sprang and is_equal_approx(_hero.stamina.level, 3.0),
			"just off a ledge a jump is still a jump from the ground, for no charge")
	await _land()
	pass

# The companion moves by the same machine on stamina of its own: it jumps and dashes a beat
# after the leader, paying its own charge.
func _check_follower() -> void:
	await _place(HOME)
	_mate.rejoin()
	_hero.stamina.fill()
	_mate.stamina.fill()
	await _frames(30)
	var same: bool = _mate.machine.find(&"Dash") != null and _mate.machine != _hero.machine \
			and _mate.machine.states.size() == _hero.machine.states.size()
	var ground: float = _mate.global_position.y
	Input.action_press(MotionInput.JUMP)
	var rose: float = 0.0
	for tick: int in range(70):
		await _frames(1)
		rose = maxf(rose, _mate.global_position.y - ground)
	Input.action_release(MotionInput.JUMP)
	_expect(same and rose > 0.7,
			"the companion has the same machine, and jumps after the leader: %.2f m" % rose)
	await _tap(MotionInput.DASH)
	var dashed: bool = false
	for tick: int in range(30):
		await _frames(1)
		dashed = dashed or _mate.dashing()
	_expect(dashed and _mate.stamina.level < 2.5 and _hero.stamina.level < 2.5,
			"and dashes after them on a charge of its own: %.2f left" % _mate.stamina.level)
	pass

# A held leader takes no move, and a rider's mount jumps but never dashes.
func _check_holds() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	_hero.freeze(PlayerBody.Hold.PANEL)
	await _tap(MotionInput.DASH)
	await _tap(MotionInput.JUMP)
	_expect(_state() == &"Idle" and is_equal_approx(_hero.stamina.level, 3.0),
			"a held leader neither dashes nor jumps, and spends nothing")
	_hero.thaw(PlayerBody.Hold.PANEL)
	await _frames(30)
	_expect(_state() == &"Idle", "and what was pressed while held is forgotten")
	_hero.saddle(HORSE)
	await _frames(4)
	var riding: bool = _state() == &"Ride"
	await _tap(MotionInput.DASH)
	var dashed: bool = _hero.dashing()
	await _tap(MotionInput.JUMP)
	var jumped: bool = _state() == &"Jump"
	await _tap(MotionInput.JUMP)
	_expect(riding and not dashed and jumped and is_equal_approx(_hero.stamina.level, 3.0),
			"a rider's mount jumps, never dashes or jumps again in the air, and spends nothing")
	await _land()
	_expect(_state() == &"Ride", "and it lands back in its gait")
	_hero.saddle(null)
	await _frames(4)
	pass

# -------------------------------------------------------------------------------------------------

# Builds the yard: level ground, a wall, a ramp, a stair of built stone, a ledge, the leader and
# one companion behind them.
func _build_yard() -> void:
	_yard = Node3D.new()
	_yard.name = "Yard"
	get_tree().root.add_child(_yard)
	_block(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0), 0.0, PhysicsLayers.GROUND)
	_block(Vector3(0.0, 6.0, -20.0), Vector3(12.0, 12.0, 1.0), 0.0, PhysicsLayers.WORLD)
	_block(Vector3(40.0, 3.0, 0.0), Vector3(12.0, 1.0, 40.0), SLOPE, PhysicsLayers.GROUND)
	_block(Vector3(-40.0, 3.0, 0.0), Vector3(12.0, 1.0, 40.0), SLOPE, PhysicsLayers.WORLD) \
			.add_to_group(TowerBuilding.STONE)
	_block(Vector3(80.0, 2.0, 0.0), Vector3(8.0, 4.0, 8.0), 0.0, PhysicsLayers.WORLD)
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_hero.global_position = HOME
	_hero.reset_physics_interpolation()
	var run: SaveData = GameState.new_run()
	_mate = FOLLOWER.instantiate() as Follower
	_yard.add_child(_mate)
	_mate.setup(run.party()[1], _hero, 1)
	pass

# Stands a box of solid ground or stone in the yard, tilted down toward +Z by so many degrees.
func _block(at: Vector3, size: Vector3, tilt: float, layer: int) -> StaticBody3D:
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
	body.rotation.x = deg_to_rad(tilt)
	return body

# Puts the leader at a spot, still, on its feet, and lets it settle there.
func _place(at: Vector3) -> void:
	_hold(Vector2.ZERO)
	_hero.global_position = at
	_hero.velocity = Vector3.ZERO
	_hero.rotation.y = 0.0
	_hero.heading = Vector3.FORWARD
	_hero.reset_physics_interpolation()
	await _frames(4)
	await _land()
	await _frames(20)
	pass

# Waits for the leader to be on its feet again.
func _land() -> void:
	var waited: int = 0
	while (_hero.airborne or not _hero.is_on_floor()) and waited < 300:
		await _frames(1)
		waited += 1
	await _frames(2)
	pass

# How high the leader rises on a jump with the button held for so many ticks.
func _jump_peak(held: int) -> float:
	var ground: float = _hero.global_position.y
	var peak: float = 0.0
	Input.action_press(MotionInput.JUMP)
	for tick: int in range(90):
		if tick == held:
			Input.action_release(MotionInput.JUMP)
		await _frames(1)
		peak = maxf(peak, _hero.global_position.y - ground)
	await _land()
	return peak

# How far the walking leader travels over a jump, sprung from a walk or out of a dash.
func _jump_reach(from_dash: bool) -> float:
	if from_dash:
		await _tap(MotionInput.DASH)
	var from: Vector3 = _hero.global_position
	Input.action_press(MotionInput.JUMP)
	await _frames(12)
	if from_dash:
		print("dash-jump: took off in %s with %.2f charges" % [_state(), _hero.stamina.level])
	await _land()
	Input.action_release(MotionInput.JUMP)
	return Walker.flat(_hero.global_position - from).length()

# Whether the leader's stamina stands at so many charges, give or take what refilled meanwhile.
func _charges(many: float) -> bool:
	return _hero.stamina.level >= many - 0.01 and _hero.stamina.level < many + 0.25

# The name of the state the leader's machine is in.
func _state() -> StringName:
	return _hero.machine.current_state.name

# Presses an action for one physics tick, as a tap of its key.
func _tap(action: StringName) -> void:
	Input.action_press(action)
	await _frames(1)
	Input.action_release(action)
	await _frames(1)
	pass

# Holds the stick a way, or lets it go.
func _hold(way: Vector2) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	if way.x < 0.0:
		Input.action_press(&"move_left")
	elif way.x > 0.0:
		Input.action_press(&"move_right")
	if way.y < 0.0:
		Input.action_press(&"move_up")
	elif way.y > 0.0:
		Input.action_press(&"move_down")
	pass

# Lets the game run for a number of physics frames.
func _frames(count: int) -> void:
	for tick: int in range(count):
		await get_tree().physics_frame
		await get_tree().process_frame
	pass

# Records one measured result.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
