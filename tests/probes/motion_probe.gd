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
const BY_LEDGE: Vector3 = Vector3(80.0, 0.1, 19.25)
const TARGET: Vector3 = Vector3(-80.0, 0.9, 0.0)
const IN_REACH: Vector3 = Vector3(-80.0, 0.1, 1.5)
const OUT_OF_REACH: Vector3 = Vector3(-80.0, 0.1, 8.0)
const CITY: String = "res://world/places/city.tscn"
const CITY_AT: Vector3 = Vector3(0.0, 0.0, 100.0)
const CLIMB_RUNS: Array[float] = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0, 5.5, 6.0, 6.5]
const CLIMB_TICKS: int = 120

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _yard: Node3D = null
var _hero: PlayerBody = null
var _mate: Follower = null
var _hits: int = 0
var _blow: int = 0
var _slowed: bool = false
var _mate_swung: bool = false
var _dressed_charges: bool = false
var _fell: int = 0
var _dodges: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Moves a leader and a companion about a yard built for it (level ground, a wall, a ramp, a
# stair, a ledge, a dummy), through every way a walker moves, what each costs, and the Base
# Attack out of each.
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
	await _check_city_ledges()
	await _check_follower()
	await _check_holds()
	await _check_mount()
	await _check_attack()
	await _check_chain()
	await _check_commitment()
	await _check_openers()
	await _check_landings()
	await _check_mantle()
	await _check_hurt()
	await _check_dodge()
	print("MOTION done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# Notes, frame by frame, whether time was ever held for a blow and whether the companion ever
# swung.
func _process(_delta: float) -> void:
	_slowed = _slowed or Engine.time_scale < 1.0
	_mate_swung = _mate_swung or (_mate != null and _mate.actions != null
			and _mate.actions.current_state is ActionAttack)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The Base Attack out of a standstill is the combo's first swing, free, made by the walker's
# other machine while its legs stand: its box opens only at its mark, strikes what stands in
# reach once however many ticks it is open, holds time a moment, and strikes nothing out of
# reach.
func _check_attack() -> void:
	await _place(IN_REACH)
	_hero.stamina.fill()
	_hits = 0
	_slowed = false
	await _tap(MotionInput.ATTACK)
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	var began: bool = _action() == &"Attack" and swing.move.clip == &"combo_1" \
			and _state() == &"Idle"
	var early: bool = _hero.hit_box.active
	var acted: bool = _hero.body.acting()
	await _frames(60)
	print("attack: %d hit of %d damage, time held %s, back in %s and %s" % [_hits, _blow,
			_slowed, _state(), _action()])
	_expect(began and not early and acted, "an attack standing swings the combo's first on the "
			+ "upper body, the legs standing, its box shut until its mark")
	_expect(_hits == 1 and _blow == swing.move.damage and _action() == &"Ready",
			"and strikes what is in reach once a swing, for the swing's damage: %d hit of %d"
			% [_hits, _blow])
	_expect(_slowed and is_equal_approx(Engine.time_scale, 1.0) and not HitStop.holding(),
			"time holds a moment as the blow lands, and runs again")
	_expect(_charges(3.0), "and the attack costs no stamina")
	await _place(OUT_OF_REACH)
	_hits = 0
	await _tap(MotionInput.ATTACK)
	await _frames(60)
	_expect(_hits == 0, "a swing strikes nothing out of its reach: %d hits" % _hits)
	pass

# The combo is three swings: a press waiting in a swing's recovery chains the next, each
# striking once, and the third ends it; the count is kept a moment after a swing, for the next
# press to go on from, and then starts over. A swing out of a dash or the air is its own, and
# counts as a step all the same.
func _check_chain() -> void:
	await _place(IN_REACH)
	_hits = 0
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	var seen: Array[StringName] = await _swings([0, 4, 24, 50], 150)
	print("chain: %s, %d hits" % [seen, _hits])
	_expect(seen == [&"combo_1", &"combo_2", &"combo_3"] and _hits == 3
			and _action() == &"Ready",
			"presses in recovery chain the three swings, one hit each, and the third ends the "
			+ "combo: %s, %d hits" % [seen, _hits])
	await _frames(90)
	await _tap(MotionInput.ATTACK)
	await _frames(40)
	await _tap(MotionInput.ATTACK)
	var went_on: StringName = swing.move.clip if _action() == &"Attack" else &""
	await _frames(40 + roundi(swing.chain_time * 60.0))
	await _tap(MotionInput.ATTACK)
	var anew: StringName = swing.move.clip if _action() == &"Attack" else &""
	await _frames(60)
	_expect(went_on == &"combo_2" and anew == &"combo_1",
			"a press soon after a swing goes on from the next (%s), and later starts anew (%s)"
			% [went_on, anew])
	await _place(HOME)
	_hero.stamina.fill()
	await _tap(MotionInput.DASH)
	await _frames(3)
	seen = await _swings([0, 10, 40], 150)
	_expect(seen == [&"lunge", &"combo_2", &"combo_3"],
			"a lunge counts as the combo's first step: %s" % [seen])
	await _place(HOME)
	await _tap(MotionInput.ATTACK)
	await _frames(34)
	Input.action_press(MotionInput.JUMP)
	await _frames(8)
	seen = await _swings([0], 50)
	Input.action_release(MotionInput.JUMP)
	await _land()
	seen.append_array(await _swings([0], 60))
	_expect(seen == [&"jump_attack", &"combo_3"],
			"and a jump attack after one swing counts as the second: %s" % [seen])
	pass

# Until its blow's window has closed a swing is committed: the legs take no press, so a dash
# pressed early waits, and ends the swing in its recovery; and whatever ends the swing shuts
# the hit box.
func _check_commitment() -> void:
	await _place(OUT_OF_REACH)
	_hero.stamina.fill()
	await _tap(MotionInput.ATTACK)
	await _tap(MotionInput.DASH)
	await _frames(3)
	var held: bool = _action() == &"Attack" and _state() != &"Dash" and _charges(3.0)
	var cut: bool = false
	for tick: int in range(20):
		await _frames(1)
		cut = cut or _state() == &"Dash"
	await _frames(2)
	_expect(held and cut and _action() == &"Ready" and not _hero.hit_box.active
			and _charges(2.0),
			"a dash pressed in a swing's startup waits, then ends it in its recovery for a charge")
	await _frames(120)
	await _tap(MotionInput.ATTACK)
	var waited: int = 0
	while not _hero.hit_box.active and waited < 60:
		await _frames(1)
		waited += 1
	var open: bool = _hero.hit_box.active
	_hero.actions.change_state(_hero.actions.find(&"Ready"), true)
	await _frames(1)
	_expect(open and not _hero.hit_box.active and is_equal_approx(_hero.pace_share, 1.0),
			"and a swing cut off while its box is open shuts it, and gives the legs their pace")
	pass

# The legs go on while the torso swings, and each way of moving has a swing of its own: walking
# on at a slowed pace through the combo, a lunge while the dash lasts, a running and a sliding
# attack, and out of the air a jump attack whose box stays open until it lands. A rider has
# none, and the companion never swings.
func _check_openers() -> void:
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	await _place(HOME)
	_hold(Vector2.UP)
	await _frames(40)
	var walking: float = Walker.flat(_hero.velocity).length()
	await _tap(MotionInput.ATTACK)
	await _frames(8)
	var slowed: float = Walker.flat(_hero.velocity).length()
	var stepping: bool = _action() == &"Attack" and swing.move.clip == &"combo_1" \
			and _state() == &"Walk"
	var legs: String = String(_hero.body._player.current_animation).to_lower()
	await _frames(60)
	var after: float = Walker.flat(_hero.velocity).length()
	_hold(Vector2.ZERO)
	print("walk and swing: %.1f m/s walking, %.1f swinging (%s), %.1f after" % [walking, slowed,
			legs, after])
	_expect(stepping and slowed > 0.5 and slowed < walking * 0.6
			and (legs.contains("walk") or legs.contains("run")) and after > walking * 0.9,
			"a walker swings as it walks, its legs keeping a share of their pace and their "
			+ "own clip: %.1f of %.1f m/s" % [slowed, walking])
	await _place(HOME)
	_hero.stamina.fill()
	await _tap(MotionInput.DASH)
	await _frames(3)
	var from: Vector3 = _hero.global_position
	await _tap(MotionInput.ATTACK)
	var lunged: bool = _action() == &"Attack" and swing.move.clip == &"lunge" \
			and _state() == &"Dash"
	await _frames(40)
	var borne: float = Walker.flat(_hero.global_position - from).length()
	_expect(lunged and borne > 3.0,
			"out of a dash the attack is a lunge, made while the dash goes on: %.1f m" % borne)
	await _place(HOME)
	Input.action_press(MotionInput.JUMP)
	await _frames(10)
	await _tap(MotionInput.ATTACK)
	var plunging: bool = _action() == &"Attack" and swing.move.clip == &"jump_attack"
	await _frames(22)
	var aloft: bool = _hero.hit_box.active and _hero.airborne
	Input.action_release(MotionInput.JUMP)
	await _land()
	await _frames(4)
	_expect(plunging and aloft and not _hero.hit_box.active,
			"out of a jump it is a jump attack, its box open until it lands and shut after")
	await _frames(60 + roundi(swing.chain_time * 60.0))
	_hero.stamina.fill()
	_hold(Vector2.UP)
	await _tap(MotionInput.DASH)
	await _frames(25)
	var ran: bool = _state() == &"Run"
	await _tap(MotionInput.ATTACK)
	var running: bool = _action() == &"Attack" and swing.move.clip == &"run_attack"
	await _frames(60 + roundi(swing.chain_time * 60.0))
	_expect(ran and running, "out of a run it is a running attack")
	await _place(ON_RAMP)
	_hold(Vector2.DOWN)
	await _frames(20)
	Input.action_press(MotionInput.CROUCH)
	await _frames(6)
	var slid: bool = _hero.sliding
	await _tap(MotionInput.ATTACK)
	var sliding: bool = _action() == &"Attack" and swing.move.clip == &"slide_attack" \
			and _hero.sliding
	Input.action_release(MotionInput.CROUCH)
	_hold(Vector2.ZERO)
	await _frames(60)
	_expect(slid and sliding, "and out of a slide a sliding attack, made as it slides on")
	_hero.saddle(HORSE)
	await _frames(4)
	await _check_saddle_fight(swing)
	_hero.saddle(null)
	await _frames(30)
	_expect(not _mate_swung and _mate.actions != null and _mate.actions != _hero.actions,
			"and the companion, with a machine for actions of its own, never swung through it")
	pass

# A swing begun in the air ends once it has landed, whatever the walker did on the way up (a
# jump, a second one, a dash), and leaves it standing still and held to the ground: it used to
# be left swinging for ever, flickering between falling and landing, until a dash cut it off.
func _check_landings() -> void:
	for moves: Array in [[MotionInput.JUMP], [MotionInput.JUMP, MotionInput.JUMP],
			[MotionInput.JUMP, MotionInput.DASH]]:
		await _place(HOME)
		_hero.stamina.fill()
		for action: StringName in moves:
			await _tap(action)
			await _frames(6)
		await _tap(MotionInput.ATTACK)
		await _frames(150)
		var settled: StringName = _state()
		var changes: int = 0
		var shown: Avatar.Motion = _hero.body.motion
		for tick: int in range(60):
			await _frames(1)
			changes += 1 if _state() != settled or _hero.body.motion != shown else 0
		print("landing after %s: %s and %s, %d changes, snap %.2f, airborne %s" % [moves,
				settled, _action(), changes, _hero.floor_snap_length, _hero.airborne])
		_expect(settled == &"Idle" and _action() == &"Ready" and changes == 0
				and not _hero.airborne and _hero.floor_snap_length > 0.0
				and not _hero.hit_box.active and not _hero.body.acting(),
				"a swing in the air after %s ends on landing and leaves the walker standing"
				% [moves])
	pass

# A second jump in the air rises as high as the first, however it was pressed and however fast
# the walker was falling, and leaves a ring; and with jump held at a ledge it can reach, a
# walker in the air climbs onto it for nothing, and comes out of the climb in a slide with
# crouch held.
func _check_mantle() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	await _tap(MotionInput.JUMP)
	await _frames(16)
	var from: float = _hero.global_position.y
	var falling: float = _hero.velocity.y
	await _tap(MotionInput.JUMP)
	var rings: int = get_tree().get_nodes_in_group(JumpRing.GROUP).size()
	var peak: float = from
	for tick: int in range(40):
		await _frames(1)
		peak = maxf(peak, _hero.global_position.y)
	await _land()
	await _frames(40)
	print("second jump: pressed falling at %.1f m/s, rose %.2f m more, %d ring" % [falling,
			peak - from, rings])
	_expect(falling < 0.0 and peak - from > 1.5 and rings >= 1
			and get_tree().get_nodes_in_group(JumpRing.GROUP).is_empty(),
			"a tapped second jump rises as high as the first (%.2f m) and leaves a ring that "
			% (peak - from) + "fades")
	for held_crouch: bool in [false, true]:
		await _place(BY_LEDGE)
		_hero.stamina.fill()
		_hold(Vector2.UP)
		Input.action_press(MotionInput.JUMP)
		if held_crouch:
			Input.action_press(MotionInput.CROUCH)
		var climbed: bool = false
		var slid: bool = false
		for tick: int in range(90):
			await _frames(1)
			climbed = climbed or _state() == &"Mantle"
			slid = slid or (climbed and _hero.sliding)
		Input.action_release(MotionInput.JUMP)
		Input.action_release(MotionInput.CROUCH)
		_hold(Vector2.ZERO)
		await _frames(30)
		print("mantle: climbed %s to %.2f m, slid %s" % [climbed, _hero.global_position.y, slid])
		_expect(climbed and _hero.global_position.y > 1.9 and _hero.is_on_floor()
				and _charges(3.0) and slid == held_crouch,
				"with jump held at a ledge the walker climbs onto it for nothing%s"
				% (", and slides on along its top with crouch held" if held_crouch else ""))
	pass

# A blow that finds a walker's hurt box takes its damage from the Character's Life, sets the
# walker reeling away from it and cuts its swing short; for a moment after, and in the first
# moment of a dash, no blow lands; out of Life it falls, takes no press and no blow, and gets
# up again when it is raised.
func _check_hurt() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	var sheet: Character = _hero.record
	sheet.life_lost = 0
	var holder: Node3D = Node3D.new()
	_yard.add_child(holder)
	holder.global_position = _hero.global_position + Vector3(0.0, 0.0, 1.0)
	var blow: HitBox = HitBox.new()
	blow.mask = PhysicsLayers.PARTY_HURT
	holder.add_child(blow)
	await _tap(MotionInput.ATTACK)
	blow.open(4, Vector3(2.0, 2.0, 2.0), holder)
	await _frames(3)
	var reeling: bool = _action() == &"Stagger" and not _hero.hit_box.active
	var knocked: float = _hero.velocity.z
	blow.close()
	blow.open(4, Vector3(2.0, 2.0, 2.0), holder)
	await _frames(3)
	blow.close()
	print("hurt: %d Life lost, action %s, knocked %.1f m/s" % [sheet.life_lost, _action(),
			knocked])
	_expect(sheet.life_lost == 4 and reeling and knocked < -1.0,
			"a blow takes its damage from the walker's Life once, cuts its swing short and "
			+ "sets it reeling away: %d lost" % sheet.life_lost)
	await _frames(40)
	_expect(_action() == &"Ready" and _state() == &"Idle", "and the reeling ends")
	blow.damage = 4
	await _tap(MotionInput.DASH)
	_hero.take_blow(blow)
	var through: bool = sheet.life_lost == 4
	await _frames(40)
	_hero.take_blow(blow)
	_expect(through and sheet.life_lost == 8,
			"no blow lands in the first moment of a dash, and one does after it")
	await _frames(40)
	blow.damage = 9999
	_fell = 0
	_hero.fell.connect(func(_one: Walker) -> void:
			_fell += 1)
	_hero.take_blow(blow)
	await _frames(4)
	var lying: bool = _hero.down and _state() == &"Down" and not _hero.hurt_box.active
	await _tap(MotionInput.DASH)
	await _tap(MotionInput.JUMP)
	_hero.take_blow(blow)
	_expect(lying and _fell == 1 and _state() == &"Down"
			and sheet.life_left() == 0,
			"out of Life the walker falls once, and lying takes no press and no blow")
	_hero.rise()
	await _frames(40)
	_expect(not _hero.down and _state() == &"Idle" and _hero.hurt_box.active
			and sheet.life_left() == 1,
			"raised, it stands again with a little Life")
	sheet.life_lost = 0
	holder.queue_free()
	pass

# A companion may dash out of a blow it is told is coming, but not as a rule: only by chance,
# only one it faces, only with a charge of Energy, and not again for a while.
func _check_dodge() -> void:
	await _place(HOME)
	_mate.rejoin()
	await _frames(20)
	var threat: Node3D = Node3D.new()
	_yard.add_child(threat)
	threat.global_position = _mate.global_position + _mate.heading * 2.0
	_dodges = 0
	_mate.dodged.connect(func() -> void:
			_dodges += 1)
	for attempt: int in range(80):
		_mate._dodge_rest = 0.0
		_mate.stamina.fill()
		_mate.sense_blow(threat, 0.5)
	var seen: int = _dodges
	_mate._dodge_rest = 0.0
	_mate.stamina.fill()
	threat.global_position = _mate.global_position - _mate.heading * 2.0
	for attempt: int in range(40):
		_mate._dodge_rest = 0.0
		_mate.sense_blow(threat, 0.5)
	var behind: int = _dodges - seen
	threat.global_position = _mate.global_position + _mate.heading * 2.0
	_mate.stamina.level = 0.0
	for attempt: int in range(40):
		_mate._dodge_rest = 0.0
		_mate.sense_blow(threat, 0.5)
	var spent: int = _dodges - seen - behind
	_mate.stamina.fill()
	_mate._dodge_rest = Follower.DODGE_REST
	for attempt: int in range(40):
		_mate.sense_blow(threat, 0.5)
	var resting: int = _dodges - seen - behind - spent
	print("dodge: %d of 80 seen coming, %d from behind, %d without Energy, %d too soon" % [
			seen, behind, spent, resting])
	_expect(seen > 12 and seen < 68,
			"a companion dodges a blow it sees coming only some of the time: %d of 80" % seen)
	_expect(behind == 0 and spent == 0 and resting == 0,
			"and never one from behind, without a charge of Energy, or too soon after the last")
	var dashed: bool = false
	for tick: int in range(40):
		await _frames(1)
		dashed = dashed or _mate.dashing()
	_expect(dashed and _mate.stamina.level < float(_mate.stamina.charges),
			"a dodge is a dash aside, paid for with a charge")
	threat.queue_free()
	pass

# Three charges, each paying for one dash; a fourth dash is refused; a charge comes back in its
# time, half of it in half the time.
func _check_stamina() -> void:
	var stamina: Stamina = _hero.stamina
	_expect(_dressed_charges, "a walker dressed as a Character has as many charges as their "
			+ "Guard was")
	_expect(stamina.charges == 3 and is_equal_approx(stamina.level, 3.0),
			"given three, it starts with its three charges whole")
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
	var trail: MotionTrail = _hero.get_node("Trail") as MotionTrail
	var calm: bool = not trail.blowing()
	await _tap(MotionInput.DASH)
	await _frames(4)
	var blowing: bool = trail.blowing()
	await _frames(36)
	var running: float = Walker.flat(_hero.velocity).length()
	var shown: StringName = _state()
	await _frames(90)
	var after: float = Walker.flat(_hero.velocity).length()
	_hold(Vector2.ZERO)
	_expect(calm and blowing and not trail.blowing(),
			"a walker leaves its trail of light in a dash, and not at a walk")
	print("run: %.1f m/s walking, %.1f after a dash (%s), %.1f later" % [walking, running, shown,
			after])
	_expect(shown == &"Run" and running > walking * 1.4,
			"a dash leaves the leader running a moment: %.1f against %.1f m/s"
			% [running, walking])
	_expect(_state() == &"Walk" and absf(after - walking) < 0.5,
			"and then walking again: %.1f m/s" % after)
	pass

# Crouch is one key: on the level it crouches for as long as it is held, standing or creeping
# at half its pace; in a dash or the moment after it, it slides; down a ramp or a stair,
# from a walk, it slides for nothing and gathers speed, and a jump out of the slide keeps its
# speed.
func _check_slides() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	Input.action_press(MotionInput.CROUCH)
	await _frames(6)
	var low: bool = _state() == &"Crouch" and _hero.body.motion == Avatar.Motion.CROUCH
	_hold(Vector2.UP)
	await _frames(40)
	var creeping: float = Walker.flat(_hero.velocity).length()
	var crept: bool = _state() == &"Crouch" and not _hero.sliding
	Input.action_release(MotionInput.CROUCH)
	await _frames(30)
	var walking: float = Walker.flat(_hero.velocity).length()
	var stood: bool = _state() == &"Walk"
	print("crouch: %.1f m/s creeping, %.1f walking" % [creeping, walking])
	_expect(low and crept and stood and creeping > 1.0 and creeping < walking * 0.6,
			"held on the level, crouch crouches, creeping at half the pace, and stands on "
			+ "release: %.1f of %.1f m/s" % [creeping, walking])
	await _tap(MotionInput.DASH)
	await _frames(4)
	Input.action_press(MotionInput.CROUCH)
	await _frames(6)
	var in_dash: bool = _hero.sliding
	Input.action_release(MotionInput.CROUCH)
	await _frames(90)
	await _tap(MotionInput.DASH)
	await _frames(18)
	var dash_over: bool = not _hero.dashing()
	await _tap(MotionInput.CROUCH)
	Input.action_press(MotionInput.CROUCH)
	await _frames(4)
	var after_dash: bool = _hero.sliding
	Input.action_release(MotionInput.CROUCH)
	_hold(Vector2.ZERO)
	await _frames(40)
	print("dash and slide: in the dash %s, the dash over %s, after it %s" % [in_dash, dash_over,
			after_dash])
	_expect(in_dash and dash_over and after_dash,
			"crouch in a dash, or in the moment after it, slides on the level too, as in "
			+ "Deadlock")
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
		Input.action_press(MotionInput.JUMP)
		await _frames(10)
		var carried: float = Walker.flat(_hero.velocity).length()
		Input.action_release(MotionInput.JUMP)
		Input.action_release(MotionInput.CROUCH)
		_hold(Vector2.ZERO)
		await _land()
		await _frames(40)
		print("slide: %.1f m/s walking down, %.1f sliding, %.1f in the jump out, stairs %s" % [
				walked, slid, carried, stairs])
		_expect(carried > walked * 1.2, "a jump out of the slide keeps its speed: %.1f m/s"
				% carried)
		_expect(sliding and slid > walked * 1.2 and stairs == (where == ON_STAIR),
				"down %s it slides from a walk and gathers speed: %.1f against %.1f m/s" % [
				"a stair" if where == ON_STAIR else "a ramp", slid, walked])
		_expect(not _hero.sliding, "and letting go of crouch stands them up again")
	await _place(ON_RAMP)
	_hold(Vector2.DOWN)
	await _frames(20)
	Input.action_press(MotionInput.CROUCH)
	var lasted: int = 0
	var began: bool = false
	for tick: int in range(480):
		await _frames(1)
		began = began or _hero.sliding
		if began and not _hero.sliding:
			break
		lasted += 1
	var stood_at: float = _hero.global_position.y
	_hold(Vector2.ZERO)
	await _frames(60)
	var again: bool = _hero.sliding or _state() != &"Crouch"
	Input.action_release(MotionInput.CROUCH)
	print("slide: lasted %d ticks down the ramp with crouch held, stood up %.1f m high" % [lasted,
			stood_at])
	_expect(began and lasted < 360 and not again,
			"a slide with crouch held all the way still slows and ends, and crouch still held "
			+ "starts no other, but crouches: %d ticks" % lasted)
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

# A held leader takes no move.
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
	pass

# A rider's mount bursts as the walker does on foot, each burst for a charge: it dashes the way
# it faces, jumps again in the air and dashes there, each once before it lands, and jumps out of
# a dash. It never slides, crouches or kicks off a wall, and lands back in its gait.
func _check_mount() -> void:
	await _place(HOME)
	_hero.stamina.fill()
	_hero.saddle(HORSE)
	await _frames(4)
	var riding: bool = _state() == &"Ride"
	var from: Vector3 = _hero.global_position
	_hold(Vector2(1.0, 0.0))
	await _tap(MotionInput.DASH)
	var dashed: bool = _state() == &"RideDash"
	var left: float = _hero.stamina.level
	await _frames(40)
	_hold(Vector2.ZERO)
	var gone: Vector3 = Walker.flat(_hero.global_position - from)
	_expect(riding and dashed and left < 2.5 and gone.length() > 8.0
			and absf(gone.normalized().dot(Vector3.FORWARD)) > 0.9 and _state() == &"Ride",
			"a rider's mount dashes for a charge, the way it faces whatever is asked, and is "
			+ "back in its gait after: %.1f m, %.2f charges left" % [gone.length(), left])
	await _frames(90)
	_hero.stamina.fill()
	await _tap(MotionInput.CROUCH)
	var seated: bool = _state() == &"Ride"
	await _tap(MotionInput.JUMP)
	var jumped: bool = _state() == &"Jump" and is_equal_approx(_hero.stamina.level, 3.0)
	await _frames(6)
	await _tap(MotionInput.JUMP)
	var again: bool = _state() == &"RideAirJump"
	var after_jump: float = _hero.stamina.level
	await _frames(4)
	await _tap(MotionInput.JUMP)
	var thrice: bool = _state() == &"RideAirJump" and _hero.stamina.level < after_jump - 0.5
	await _tap(MotionInput.DASH)
	var air_dashed: bool = _state() == &"RideAirDash"
	var after_dash: float = _hero.stamina.level
	_expect(seated and jumped and again and after_jump < 2.5 and not thrice and air_dashed
			and after_dash < after_jump - 0.5,
			"it neither slides nor crouches, jumps free, jumps again in the air once for a "
			+ "charge and dashes there for another: %.2f then %.2f left"
			% [after_jump, after_dash])
	await _land()
	_expect(_state() == &"Ride", "and it lands back in its gait")
	await _frames(60)
	_hero.stamina.fill()
	await _tap(MotionInput.DASH)
	await _frames(18)
	await _tap(MotionInput.JUMP)
	_expect(_state() == &"RideDashJump" and _hero.stamina.level < 1.5,
			"and it jumps out of a dash, for a charge more: %.2f left" % _hero.stamina.level)
	await _land()
	_hero.saddle(null)
	await _frames(4)
	pass

# -------------------------------------------------------------------------------------------------

# A rider fights from the saddle: an attack is the mount's sweep, down the side a foe is on
# (the right for none, the left for one locked on there), which strikes beside the mount,
# leaves it its pace and its way, and is made again on another press; and a spell is cast
# riding, later than on foot.
func _check_saddle_fight(swing: ActionAttack) -> void:
	var ride: MotionRide = _hero.machine.find(&"Ride") as MotionRide
	var dummy: HurtBox = null
	for child: Node in _yard.get_children():
		if child is HurtBox:
			dummy = child as HurtBox
	await _place(TARGET + Vector3(-1.5, -0.8, 0.0))
	_hits = 0
	await _tap(MotionInput.ATTACK)
	var swept: bool = _action() == &"Attack" and swing.move == ride.sweep_right \
			and _state() == &"Ride"
	await _frames(12)
	var paced: bool = is_equal_approx(_hero.pace_share, 1.0)
	await _frames(14)
	var first: int = _hits
	await _tap(MotionInput.ATTACK)
	var again: bool = _action() == &"Attack" and swing.move == ride.sweep_right
	await _frames(50)
	_expect(swept and paced and first == 1 and again and _hits == 2 and _state() == &"Ride",
			"a rider's attack is a sweep down the mount's right, which strikes what stands "
			+ "beside it and leaves the mount its pace; pressed again it sweeps again: "
			+ "%d then %d struck" % [first, _hits])
	await _place(TARGET + Vector3(1.5, -0.8, 0.0))
	_hero.quarry = dummy
	_hits = 0
	await _tap(MotionInput.ATTACK)
	var other: bool = _action() == &"Attack" and swing.move == ride.sweep_left
	await _frames(50)
	var kept: float = _hero.heading.dot(Vector3.FORWARD)
	_hero.quarry = null
	_expect(other and _hits == 1 and kept > 0.99 and ride.sweep() == ride.sweep_right,
			"with a foe locked on to its left the sweep is down the left, and the mount is "
			+ "not turned to it: %d struck, heading kept %.2f" % [_hits, kept])
	await _place(HOME)
	_hero.spell_book.learn(_hero.record, [Spell.of(Spell.Nature.OFFENSIVE, [])])
	_hero.spell_book.rest_all()
	await _tap(MotionInput.SPELLS[0])
	var casting: bool = _action() == &"Cast" and _state() == &"Ride"
	var mounted: int = await _frames_to_loose()
	await _frames(150)
	_hero.saddle(null)
	await _frames(30)
	_hero.spell_book.rest_all()
	await _tap(MotionInput.SPELLS[0])
	var afoot: int = await _frames_to_loose()
	await _frames(150)
	_hero.spell_book.learn(_hero.record, [])
	_hero.saddle(HORSE)
	await _frames(4)
	_expect(casting and mounted < 120 and afoot < 120 and mounted >= afoot + 3,
			"a rider casts, later than on foot: loosed %d frames after the press, %d afoot"
			% [mounted, afoot])
	await _place(HOME)
	_hero.spell_book.learn(_hero.record, [Spell.of(Spell.Nature.OFFENSIVE, [], &"beam")])
	_hero.spell_book.rest_all()
	_hold(Vector2(0.0, -1.0))
	await _frames(60)
	var running: float = Walker.flat(_hero.velocity).length()
	await _tap(MotionInput.SPELLS[0])
	var cast: ActionCast = _hero.actions.find(&"Cast") as ActionCast
	var waited: int = 0
	while not cast.holding() and waited < 120:
		await _frames(1)
		waited += 1
	await _frames(60)
	var reined: float = Walker.flat(_hero.velocity).length()
	var held: bool = cast.holding() and _state() == &"Ride"
	_hold(Vector2.ZERO)
	while cast.holding() and waited < 600:
		await _frames(1)
		waited += 1
	_hero.spell_book.learn(_hero.record, [])
	await _frames(20)
	_expect(running > 3.0 and held and reined < 0.5,
			"a rider holding a beam has the mount stand while it lasts: %.1f m/s, then %.1f"
			% [running, reined])
	pass

# Waits until a spell is out in the yard, and says how many frames that took.
func _frames_to_loose() -> int:
	var waited: int = 0
	while get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty() and waited < 120:
		await _frames(1)
		waited += 1
	return waited

# The city's ledges are sized to the walker's reach (Roberto's movement gym, its measures the
# walker's own): its row of ledges stood in the yard, the walker climbs the one a jump and its
# mantle just reach and not the one past it, and with a double jump the next pair the same.
func _check_city_ledges() -> void:
	var city: Node3D = (load(CITY) as PackedScene).instantiate() as Node3D
	_yard.add_child(city)
	city.global_position = CITY_AT
	for child: Node in city.get_children():
		if child.name != &"Ledges":
			child.free()
	await _frames(4)
	var climbed: Array[bool] = []
	for pair: Array in [[&"Ledge2_9", false], [&"Ledge3_4", false], [&"Ledge3_4", true],
			[&"Ledge4_6", true], [&"Ledge5_2", true]]:
		var ledge: Block = city.get_node("Ledges/%s" % pair[0]) as Block
		climbed.append(await _climb(ledge, pair[1]))
	city.queue_free()
	await _frames(2)
	_expect(climbed == [true, false, true, true, false],
			"the city's ledges are sized to the walker: from a jump 2.9 m is climbed and 3.4 m "
			+ "not, from a double jump 3.4 m and 4.6 m are and 5.2 m not: %s" % [climbed])
	pass

# Whether the walker can come to stand on a block's top by running at it: from each of a row
# of distances back from its face it runs, jumps (and, asked, jumps again at the top of the
# first) and holds jump for the mantle, and any one run that ends on top is enough, as a
# player finds the run-up that works.
func _climb(ledge: Block, twice: bool) -> bool:
	for back: float in CLIMB_RUNS:
		if await _climb_from(ledge, back, twice):
			return true
	return false

# Whether one run at a block, from so far back from its face, ends on its top.
func _climb_from(ledge: Block, back: float, twice: bool) -> bool:
	var face: Vector3 = ledge.global_position + Vector3(0.0, 0.0, ledge.size.z * 0.5 + back)
	await _place(Vector3(face.x, 0.1, face.z))
	_hero.stamina.fill()
	_hold(Vector2(0.0, -1.0))
	Input.action_press(MotionInput.JUMP)
	await _frames(2)
	var again: bool = false
	var stood: bool = false
	for tick: int in range(CLIMB_TICKS):
		if twice and not again and _hero.velocity.y <= 0.0 and _hero.airborne:
			again = true
			Input.action_release(MotionInput.JUMP)
			await _frames(1)
			Input.action_press(MotionInput.JUMP)
		await get_tree().physics_frame
		var down: bool = _hero.is_on_floor() and not _hero.airborne
		stood = down and _hero.global_position.y > ledge.size.y - 0.3
		if stood or (down and tick > 8):
			break
	Input.action_release(MotionInput.JUMP)
	_hold(Vector2.ZERO)
	await _frames(4)
	return stood

# Builds the yard: level ground, a wall, a ramp, a stair of built stone, a ledge, a dummy to
# strike, the leader and one companion behind them.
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
	_block(Vector3(80.0, 1.0, 14.0), Vector3(8.0, 2.0, 8.0), 0.0, PhysicsLayers.WORLD)
	var dummy: HurtBox = HurtBox.new()
	var hull: CollisionShape3D = CollisionShape3D.new()
	var form: CapsuleShape3D = CapsuleShape3D.new()
	form.radius = 0.4
	form.height = 1.8
	hull.shape = form
	dummy.add_child(hull)
	dummy.collision_layer = PhysicsLayers.FOE_HURT
	dummy.collision_mask = 0
	_yard.add_child(dummy)
	dummy.global_position = TARGET
	dummy.damaged.connect(_on_dummy_struck)
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_hero.global_position = HOME
	_hero.reset_physics_interpolation()
	var run: SaveData = GameState.new_run()
	_hero.dress(run.party()[0])
	_dressed_charges = _hero.stamina.charges == run.party()[0].vitals().energy
	_hero.stamina.set_charges(3)
	_mate = FOLLOWER.instantiate() as Follower
	_yard.add_child(_mate)
	_mate.setup(run.party()[1], _hero, 1)
	_mate.stamina.set_charges(3)
	pass

# The dummy was struck: counts it, and notes the blow.
func _on_dummy_struck(hit: HitBox) -> void:
	_hits += 1
	_blow = hit.damage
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

# Puts the leader at a spot, still, on its feet, with no chain of swings open, and lets it
# settle there.
func _place(at: Vector3) -> void:
	_hold(Vector2.ZERO)
	_hero.global_position = at
	_hero.velocity = Vector3.ZERO
	_hero.rotation.y = 0.0
	_hero.heading = Vector3.FORWARD
	_hero.keep_chain(0.0)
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

# Presses attack at each of some ticks of a run of ticks, and returns the swings made in it.
func _swings(presses: Array[int], ticks: int) -> Array[StringName]:
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	var seen: Array[StringName] = []
	for tick: int in range(ticks):
		if presses.has(tick):
			Input.action_press(MotionInput.ATTACK)
		elif presses.has(tick - 1):
			Input.action_release(MotionInput.ATTACK)
		await _frames(1)
		if _action() == &"Attack" and (seen.is_empty() or seen.back() != swing.move.clip):
			seen.append(swing.move.clip)
	Input.action_release(MotionInput.ATTACK)
	return seen

# The name of the action the leader's other machine is in.
func _action() -> StringName:
	return _hero.actions.current_state.name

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
