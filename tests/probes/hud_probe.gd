extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PLAYER: PackedScene = preload("res://world/player_body.tscn")
const HUD: PackedScene = preload("res://interface/world/hud.tscn")
const BEAST: String = "res://characters/nightmares/husk.tres"
const BOSS_NAME: String = "Probe Boss"

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _yard: Node3D = null
var _hero: PlayerBody = null
var _hud: WorldHud = null
var _view: Camera3D = null
var _leader: Character = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands the world's HUD over a yard of its own and checks the fight's part of it: the bar
# of Life and its white, the bars over the foes with the damage summed on them, the boss's
# bar, where the spells and the notices stand, and the party, spells and Sora showing only
# while a fight is on or one of them has just changed.
func _ready() -> void:
	await get_tree().process_frame
	_yard = Node3D.new()
	get_tree().root.add_child(_yard)
	_block(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0), PhysicsLayers.GROUND)
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_leader = GameState.new_run().party()[0]
	_hero.dress(_leader)
	_hero.global_position = Vector3(0.0, 0.1, 0.0)
	_hero.safe_for(99999.0)
	_view = Camera3D.new()
	_yard.add_child(_view)
	_view.global_position = Vector3(0.0, 6.0, 12.0)
	_view.look_at(Vector3(0.0, 1.0, -4.0))
	_view.current = true
	_hud = HUD.instantiate() as WorldHud
	get_tree().root.add_child(_hud)
	await _frames(20)
	await _check_life_bar()
	_check_places()
	await _check_foe_bars()
	await _check_boss_bar()
	await _check_aggro()
	print("HUD done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A bar of Life shows what a blow took in white, holds it a moment and drains it to the red;
# Life given back fills at once, with nothing in white.
func _check_life_bar() -> void:
	var bar: LifeBar = LifeBar.new()
	bar.size = Vector2(200.0, 12.0)
	_hud.foe_bars.add_child(bar)
	bar.show_life(100, 100)
	var whole: float = bar.white()
	bar.show_life(60, 100)
	var struck: float = bar.white()
	await _frames(roundi(LifeBar.HOLD * 60.0) - 6)
	var held: float = bar.white()
	await _frames(12)
	var draining: float = bar.white()
	await _frames(roundi(0.4 / LifeBar.DRAIN * 60.0) + 12)
	_expect(whole == 0.0 and is_equal_approx(struck, 0.4) and is_equal_approx(held, 0.4)
			and draining < 0.4 and draining > 0.0 and bar.white() == 0.0
			and is_equal_approx(bar.share(), 0.6),
			"what a blow took stands in white, holds, then drains to the red: %.2f, %.2f, "
			% [struck, held] + "%.2f, %.2f" % [draining, bar.white()])
	bar.show_life(20, 100)
	bar.show_life(80, 100)
	_expect(bar.white() == 0.0 and is_equal_approx(bar.share(), 0.8) and not bar.is_processing(),
			"Life given back fills at once, with nothing in white")
	bar.queue_free()
	pass

# The spells stand at the bottom left with the notices of what was taken over them, and the
# boss's bar at the foot of the screen's middle.
func _check_places() -> void:
	var screen: Vector2 = _hud.get_viewport().get_visible_rect().size
	var spells: Rect2 = _hud.spells.get_global_rect()
	var taken: Rect2 = _hud.notices.get_parent_control().get_global_rect()
	var boss: Rect2 = _hud.boss_bar.get_global_rect()
	_expect(spells.position.x < 64.0 and spells.end.x < screen.x * 0.25
			and spells.end.y > screen.y - 64.0 and taken.end.y <= spells.position.y
			and is_equal_approx(taken.position.x, spells.position.x),
			"the four spells stand at the bottom left, the notices over them: %s" % spells)
	_expect(absf(boss.get_center().x - screen.x * 0.5) < 1.0 and boss.position.y
			> screen.y * 0.6 and boss.end.y < screen.y - 96.0 and not _hud.boss_bar.visible,
			"the boss's bar keeps the foot of the screen's middle, over the prompt, shown "
			+ "only for a boss: %s" % boss)
	pass

# A foe struck has a bar over its head with the damage of its blows summed beside it for a
# moment; the bar leaves a foe that is not fighting, stands over every foe that is, and goes
# a moment after its foe falls.
func _check_foe_bars() -> void:
	var band: EnemyGroup = _band(Vector3(0.0, 0.0, -6.0), 2, false)
	band.hold(true)
	await _frames(30)
	var first: Foe = band.foes[0]
	var calm: int = _hud.foe_bars.showing()
	first.take_hit(_blow(7))
	await _frames(3)
	first.take_hit(_blow(5))
	await _frames(3)
	var bar: FoeBar = _hud.foe_bars.bar_of(first)
	var over: Vector2 = _view.unproject_position(first.crown())
	_expect(calm == 0 and bar != null and bar.visible and bar.sum == 12
			and bar.number.visible and bar.number.text == "12" and bar.life.white() > 0.0
			and bar.life.left == first.life and _hud.foe_bars.showing() == 1
			and absf(bar.get_global_rect().get_center().x - over.x) < 1.5
			and absf(bar.get_global_rect().end.y - over.y) < 1.5,
			"a foe struck has its bar over its head, the blows of a moment summed on it: %d "
			% (bar.sum if bar != null else -1) + "at %s" % (bar.get_global_rect() if bar != null
			else Rect2()))
	await _frames(roundi(FoeBar.SUM_HOLD * 60.0) + 6)
	_expect(bar.visible and bar.sum == 0 and not bar.number.visible,
			"the number goes after a moment without a blow, the bar staying")
	await _frames(roundi(FoeBar.LINGER * 60.0))
	_expect(not bar.visible and _hud.foe_bars.showing() == 0,
			"and the bar leaves a foe that was struck a while ago and is not fighting")
	band.hold(false)
	var waited: int = 0
	while not band.hunting() and waited < 600:
		await _frames(1)
		waited += 1
	await _frames(3)
	_expect(band.hunting() and _hud.foe_bars.showing() == 2,
			"every foe of a band that fights has its bar: %d" % _hud.foe_bars.showing())
	var key: int = first.get_instance_id()
	first.take_hit(_blow(9999))
	await _frames(3)
	var emptied: bool = bar.visible and bar.life.left == 0 and bar.life.white() > 0.0
	await _frames(roundi(FoeBar.FALLEN_STAY * 60.0) + 12)
	_expect(emptied and not _hud.foe_bars._bars.has(key) and _hud.foe_bars.showing() == 1,
			"a foe that falls has its bar emptied, the white running down, and then gone")
	band.queue_free()
	await _frames(roundi(FoeBar.FALLEN_STAY * 60.0) + 12)
	_expect(_hud.foe_bars.showing() == 0 and _hud.foe_bars._bars.is_empty(),
			"and no bar is left for a band that is gone")
	pass

# A boss's band has no bars over its foes: its Life stands at the foot of the screen's middle
# under its name, with the damage summed, and goes a moment after it falls.
func _check_boss_bar() -> void:
	var band: EnemyGroup = _band(Vector3(0.0, 0.0, -6.0), 1, true)
	var boss: Foe = band.foes[0]
	var waited: int = 0
	while not band.hunting() and waited < 600:
		await _frames(1)
		waited += 1
	await _frames(3)
	var bar: BossBar = _hud.boss_bar
	_expect(band.hunting() and bar.visible and bar.called.text == BOSS_NAME
			and bar.life.left == boss.whole and bar.life.whole == boss.whole
			and bar.called.get_global_rect().end.y <= bar.life.get_global_rect().position.y
			and bar.called.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
			and is_equal_approx(bar.called.get_global_rect().get_center().x,
			bar.life.get_global_rect().get_center().x)
			and _hud.foe_bars.bar_of(boss) == null and _hud.foe_bars.showing() == 0,
			"a boss that fights has its bar at the foot of the screen, its name centred "
			+ "over it, and no bar over its head: '%s'" % bar.called.text)
	boss.take_hit(_blow(10))
	await _frames(3)
	boss.take_hit(_blow(6))
	await _frames(3)
	_expect(bar.sum == 16 and bar.number.text == "16" and bar.life.left == boss.whole - 16
			and bar.life.white() > 0.0 and _hud.foe_bars.bar_of(boss) == null,
			"the damage it takes is summed on the bar, in white before it drains: %s"
			% bar.number.text)
	boss.take_hit(_blow(9999))
	await _frames(3)
	var emptied: bool = bar.visible and bar.life.left == 0
	await _frames(roundi(BossBar.FALLEN_STAY * 60.0) + 12)
	_expect(emptied and not bar.visible,
			"and when it falls the bar empties, and a moment later is gone")
	pass

# The party, the spells and the Sora are up only while they are needed: they go when nothing
# happens, come back when Life changes, stay while a band is after the party (which the watch
# says once, and says is over only after a moment of calm), and stay for whoever asked for
# them always.
func _check_aggro() -> void:
	var watch: AggroWatch = AggroWatch.new()
	watch.grace = 1.0
	_yard.add_child(watch)
	var heard: PackedStringArray = []
	watch.began.connect(func() -> void:
			heard.append("began")
			_hud.set_fighting(true))
	watch.ended.connect(func() -> void:
			heard.append("ended")
			_hud.set_fighting(false))
	var members: Array[Character] = [_leader]
	var charges: Array[Stamina] = [_hero.stamina]
	_hud.show_party(members, charges)
	var idle: int = roundi((WorldHud.LINGER + WorldHud.FADE) * 60.0) + 12
	var rise: int = roundi(WorldHud.FADE * 60.0) + 6
	await _frames(rise)
	var first: float = _hud.shown()
	await _frames(idle)
	_expect(first == 1.0 and _hud.shown() == 0.0 and _hud.party.modulate.a == 0.0
			and _hud.spells.modulate.a == 0.0 and _hud.sora.modulate.a == 0.0
			and heard.is_empty() and not watch.on,
			"with nothing after the party and nothing changing, the party, the spells and "
			+ "the Sora leave the screen after a while")
	_leader.life_lost += 3
	_hud.refresh_party()
	await _frames(rise)
	var woken: float = _hud.shown()
	await _frames(idle)
	_expect(woken == 1.0 and _hud.shown() == 0.0,
			"Life changing brings them back, to linger and go again")
	var band: EnemyGroup = _band(Vector3(0.0, 0.0, -6.0), 1, false)
	var waited: int = 0
	while not band.hunting() and waited < 600:
		await _frames(1)
		waited += 1
	await _frames(idle)
	_expect(heard == PackedStringArray(["began"]) and watch.on and _hud.shown() == 1.0,
			"a band after the party is a fight begun, said once, and they stay up all "
			+ "through it")
	band.hold(true)
	await _frames(30)
	band.hold(false)
	await _frames(90)
	_expect(heard == PackedStringArray(["began"]) and watch.on,
			"a band that lets go for a breath and comes on again does not end the fight")
	band.hold(true)
	await _frames(roundi(watch.grace * 60.0) + 12)
	var over: bool = heard == PackedStringArray(["began", "ended"]) and not watch.on
	await _frames(idle)
	_expect(over and _hud.shown() == 0.0,
			"once nothing has been after the party for a moment the fight is over, and "
			+ "they go again")
	Settings.hud_always = true
	await _frames(rise)
	var kept: float = _hud.shown()
	Settings.hud_always = false
	_expect(kept == 1.0, "and whoever asked for the HUD always has it always")
	band.queue_free()
	watch.queue_free()
	await _frames(4)
	pass

# A blow of so much damage, the leader's.
func _blow(damage: int) -> HitBox:
	var hit: HitBox = HitBox.new()
	hit.damage = damage
	hit.wielder = _hero
	return hit

# Stands a band of so many of one Nightmare at a place, watching the leader; a boss's, with
# its name, when asked.
func _band(at: Vector3, many: int, boss: bool) -> EnemyGroup:
	var beast: Nightmare = load(BEAST) as Nightmare
	var pack: Encounter = Encounter.new()
	pack.display_name = BOSS_NAME if boss else ""
	for index: int in range(many):
		pack.foes.append(beast)
	var band: EnemyGroup = EnemyGroup.new()
	band.key = StringName("probe_%d" % _yard.get_child_count())
	band.encounter = pack
	band.boss = boss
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
	pass

# Counts a check, and says whether it held.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
