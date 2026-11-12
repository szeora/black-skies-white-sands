extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PLAYER: PackedScene = preload("res://world/player_body.tscn")
const BEAST: String = "res://characters/nightmares/husk.tres"
const BRUTE: FoeTemper = preload("res://world/foes/tempers/brute.tres")
const SKIRMISHER: FoeTemper = preload("res://world/foes/tempers/skirmisher.tres")

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _yard: Node3D = null
var _hero: PlayerBody = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands bands of foes in a yard of its own and checks that each foe is a body and a mind of
# its own, how it chooses its blows and moves, and what a band sees and hears.
func _ready() -> void:
	await get_tree().process_frame
	_yard = Node3D.new()
	get_tree().root.add_child(_yard)
	_block(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0), PhysicsLayers.GROUND)
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_hero.dress(GameState.new_run().party()[0])
	_hero.global_position = Vector3(0.0, 0.1, 60.0)
	await _frames(20)
	await _check_bodies()
	await _check_choices()
	await _check_senses()
	await _check_mist()
	print("FOES done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Every foe of a band is a body with a machine of its own, and the leader turning where it
# stands swings nobody round it.
func _check_bodies() -> void:
	var band: EnemyGroup = _band(Vector3.ZERO, 3)
	await _frames(40)
	var own: bool = band.foes.size() == 3
	for foe: Foe in band.foes:
		own = own and foe is CharacterBody3D and foe.machine.states.size() == 6 \
				and foe.machine != band.foes[(band.foes.find(foe) + 1) % 3].machine \
				and foe.get_parent() == band
	_expect(own and band.global_position.is_equal_approx(Vector3.ZERO),
			"a band's foes are bodies with machines of their own, and the band itself a still "
			+ "anchor")
	band.set_physics_process(false)
	band.march_to = Vector3.INF
	await _frames(180)
	var before: PackedVector3Array = band.spots()
	for tick: int in range(90):
		band.foes[0].rotation.y += deg_to_rad(4.0)
		await _frames(1)
	var swung: float = 0.0
	for index: int in range(1, 3):
		swung = maxf(swung, band.foes[index].global_position.distance_to(before[index]))
	_expect(swung < 0.1, "the leader turning a full circle where it stands moves nobody else: "
			+ "%.2f m" % swung)
	band.queue_free()
	await _frames(4)
	pass

# A foe chooses its blow by how far its prey stands and what its temper has, runs in for it,
# strikes with two of the band at most at a time, and one hurt enough backs off.
func _check_choices() -> void:
	var band: EnemyGroup = _band(Vector3(0.0, 0.0, 40.0), 3)
	_hero.global_position = Vector3(0.0, 0.1, 60.0)
	_hero.safe_for(99999.0)
	await _frames(10)
	var brute: Foe = band.foes[0]
	brute.temper = BRUTE
	var close: AttackMove = brute.choose_blow(1.5, _hero)
	var far: AttackMove = brute.choose_blow(5.0, _hero)
	var nimble: Foe = band.foes[1]
	nimble.temper = SKIRMISHER
	var leap: AttackMove = nimble.choose_blow(5.0, _hero)
	var jab: AttackMove = nimble.choose_blow(1.5, _hero)
	_expect(close != null and BRUTE.blows.has(close) and far == null and leap != null
			and leap.carry > 0.0 and jab != null and jab.carry == 0.0,
			"a blow is chosen by range and temper: a brute has none from 5 m, a skirmisher "
			+ "leaps from there and jabs up close")
	band.notice()
	var states: Dictionary[StringName, bool] = {}
	var tokens: int = 0
	for tick: int in range(600):
		await _frames(1)
		tokens = maxi(tokens, AttackTokens.out())
		for foe: Foe in band.foes:
			states[foe.machine.current_state.name] = true
	print("choices: states seen %s, %d tokens at most" % [states.keys(), tokens])
	_expect(band.fighting() and states.has(&"Chase") and states.has(&"Strike")
			and states.has(&"Circle") and tokens > 0 and tokens <= AttackTokens.MOST,
			"come to blows, the foes chase, circle and strike, %d at a time at most" % tokens)
	nimble.life = 1
	var backed: bool = false
	for tick: int in range(240):
		await _frames(1)
		backed = backed or nimble.machine.current_state.name == &"Retreat"
	_expect(backed, "and a skirmisher hurt enough backs off for a while")
	band.queue_free()
	await _frames(4)
	pass

# A band sees ahead of its leader but not through a wall, hears a dash behind it and not a
# crouching walk, and its shout rouses a band near it.
func _check_senses() -> void:
	var band: EnemyGroup = _band(Vector3(-100.0, 0.0, 0.0), 2)
	var other: EnemyGroup = _band(Vector3(-100.0, 0.0, -16.0), 2)
	band.set_physics_process(false)
	other.set_physics_process(false)
	_hero.safe_for(99999.0)
	await _frames(20)
	var ahead: Vector3 = band.where() + band.facing() * 10.0
	var wall: StaticBody3D = _block(band.where() + band.facing() * 5.0 + Vector3.UP * 2.0,
			Vector3(12.0, 4.0, 0.5), PhysicsLayers.WORLD)
	await _frames(3)
	var blocked: bool = not band.sees(ahead)
	wall.queue_free()
	await _frames(3)
	_expect(blocked and band.sees(ahead) and not band.sees(band.where() - band.facing() * 10.0),
			"a band sees ahead of its leader, not behind it, and not through a wall")
	_hero.global_position = band.where() - band.facing() * 15.0 + Vector3.UP * 0.1
	_hero.reset_physics_interpolation()
	await _frames(20)
	Input.action_press(&"crouch")
	Input.action_press(&"move_left")
	await _frames(60)
	var creeping: bool = band.hears(_hero)
	var crept: float = _hero.loudness()
	Input.action_release(&"crouch")
	await _frames(30)
	var walking: bool = band.hears(_hero)
	Input.action_press(&"dash")
	await _frames(3)
	Input.action_release(&"dash")
	var dashing: bool = band.hears(_hero)
	Input.action_release(&"move_left")
	await _frames(40)
	print("senses: crouching %.0f m loud heard %s, walking heard %s, dashing heard %s" % [crept,
			creeping, walking, dashing])
	_expect(not creeping and is_zero_approx(crept) and not walking and dashing,
			"behind a band, a crouching walk is silent, a walk too far to hear, a dash heard")
	band.set_physics_process(true)
	other.set_physics_process(true)
	_hero.global_position = band.where() + band.facing() * 6.0 + Vector3.UP * 0.1
	_hero.reset_physics_interpolation()
	var roused: bool = false
	for tick: int in range(240):
		await _frames(1)
		roused = roused or other.mood != EnemyGroup.Mood.CALM
	_expect(band.mood == EnemyGroup.Mood.CHASE and roused,
			"a band that sees the party runs it down, and its shout rouses the band near it")
	pass

# -------------------------------------------------------------------------------------------------

# A foe that falls topples, lies a moment and goes in mist: its body fades away while a puff
# rises where it lay, and then it is gone, the puff a moment after.
func _check_mist() -> void:
	var band: EnemyGroup = _band(Vector3(0.0, 0.0, 20.0), 1)
	band.hold(true)
	await _frames(20)
	var foe: Foe = band.foes[0]
	var body: Avatar = foe.body
	var hit: HitBox = HitBox.new()
	hit.damage = 9999
	hit.wielder = _hero
	foe.take_hit(hit)
	hit.free()
	await _frames(roundi((Foe.FALL_TIME + Foe.LIE) * 60.0) - 4)
	var lying: bool = foe.down and body.faded() == 1.0 \
			and get_tree().get_nodes_in_group(MistPuff.GROUP).is_empty()
	await _frames(roundi((Foe.STAY - Foe.FALL_TIME - Foe.LIE) * 30.0) + 4)
	var puffs: Array[Node] = get_tree().get_nodes_in_group(MistPuff.GROUP)
	var puff: MistPuff = puffs[0] as MistPuff if puffs.size() == 1 else null
	var fading: float = body.faded() if is_instance_valid(body) else -1.0
	var near: bool = puff != null and Walker.flat(puff.global_position
			- foe.global_position).length() < 0.5 and puff.share() > 0.2 and puff.share() < 0.8
	_expect(lying and fading > 0.1 and fading < 0.9 and near,
			"a foe that falls lies a moment, then goes in mist: its body %.2f faded, a puff "
			% fading + "rising where it lay")
	await _frames(roundi((Foe.STAY - Foe.FALL_TIME - Foe.LIE) * 30.0) + 12)
	_expect(not is_instance_valid(foe) and get_tree().get_nodes_in_group(MistPuff.GROUP)
			.is_empty(), "and then it is gone, and the mist with it")
	band.queue_free()
	await _frames(4)
	pass

# Stands a band of so many of one Nightmare at a place, fought with blows, watching the leader.
func _band(at: Vector3, many: int) -> EnemyGroup:
	var beast: Nightmare = load(BEAST) as Nightmare
	var pack: Encounter = Encounter.new()
	for index: int in range(many):
		pack.foes.append(beast)
	var band: EnemyGroup = EnemyGroup.new()
	band.key = StringName("probe_%d" % _yard.get_child_count())
	band.encounter = pack
	band.position = at
	_yard.add_child(band)
	band.watch(_hero)
	band.set_hittable(true)
	return band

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
		await get_tree().process_frame
	pass

# Records one measured result.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
