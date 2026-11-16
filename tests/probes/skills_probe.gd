extends Node

# The tree of skills (Roberto, November 2026): there is no experience; a level is a node of
# the tree, which the leader buys with Sora, dearer for every one taken, and everyone else
# stands at the leader's level; a node is taken only when it touches one held or the start;
# the tree's layout (three skills a path, a bridge on every border, attribute nodes between);
# a skill needing a feature doing nothing without the one that brings it; the Tonic of Rebirth
# giving every node back with the Sora it cost; Life and Energy; a save keeping it all. Then
# every skill of the tree, each through its own mechanism: that it has what its kind says,
# and that what it gives is not there for a walker who does not know it and is there for one
# who does: the ways of moving in a yard built for them, the sword's on the Base Attack, the
# spells' on the plans compiled and on spells cast at a band.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PLAYER: PackedScene = preload("res://world/player_body.tscn")
const BEAST: String = "res://characters/nightmares/husk.tres"
const NODES: int = 206
const KINDS: Dictionary[SkillNode.Kind, int] = {
	SkillNode.Kind.START: 1, SkillNode.Kind.DREAM: 4, SkillNode.Kind.ENTRY: 10,
	SkillNode.Kind.SKILL: 34, SkillNode.Kind.BRIDGE: 10, SkillNode.Kind.MINOR: 147,
}
const SKILLS: int = 44
const HOME: Vector3 = Vector3(0.0, 0.1, 40.0)
const BY_WALL: Vector3 = Vector3(-1.2, 0.1, 0.0)
const STURDY: int = 100000

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _yard: Node3D = null
var _hero: PlayerBody = null
var _mage: Character = null
var _blows: Array[Array] = []

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs the tree's checks on a fresh journey, then every skill's in a yard built for them.
func _ready() -> void:
	await _frames(2)
	GameState.start_run(GameState.new_run(true))
	var run: SaveData = GameState.save_data
	_check_buying(run)
	_check_web_layout()
	_check_taking(run)
	_check_features(run)
	_check_rebirth(run)
	_check_fundamentals(run)
	_check_after_fight(run)
	_check_save(run)
	_check_carry_forward()
	_check_library()
	_check_spell_plans()
	_build_yard(run)
	await _frames(30)
	await _check_flight()
	await _check_glide()
	await _check_slam()
	await _check_momentum()
	await _check_wall_run()
	await _check_dashes()
	await _check_swings()
	await _check_swing_spells()
	await _check_poise()
	await _check_spells_cast()
	print("SKILLS done fails=%d" % _fails)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# That a level is a node bought with Sora, dearer each time, by the leader alone, everyone
# else standing at the leader's level; and that the Tonic of Rebirth gives it all back.
func _check_buying(run: SaveData) -> void:
	var chief: Character = run.leader()
	var bench: Character = run.member(&"qinoa")
	run.inventory.currency = 0
	_expect(chief.level == 0 and bench.level == 0 and run.node_cost() == SkillTree.cost_of(0)
			and SkillTree.cost_of(1) > SkillTree.cost_of(0),
			"a journey starts at level 0, and each node costs more than the last: %d, then %d"
			% [SkillTree.cost_of(0), SkillTree.cost_of(1)])
	_expect(not run.buy_node(&"dream/strength") and chief.taken.is_empty(),
			"with no Sora no node is bought")
	run.inventory.earn(SkillTree.cost_of(0) + SkillTree.cost_of(1))
	var life: int = bench.vitals().life
	_expect(run.buy_node(&"dream/strength") and chief.level == 1 and run.inventory.currency
			== SkillTree.cost_of(1) and chief.attributes().strength == chief.base.strength + 1,
			"the Sora buys the leader a node, which is a level and what the node gives")
	_expect(bench.level == 1 and not bench.in_party and bench.vitals().life > life,
			"and everyone, marching or not, stands at the leader's level: %d Life from %d"
			% [bench.vitals().life, life])
	_expect(not run.buy_node(&"creation/gift") and run.inventory.currency
			== SkillTree.cost_of(1), "a node out of reach is refused, and costs nothing")
	_expect(run.buy_node(&"dream/psyche") and chief.level == 2 and run.inventory.currency == 0,
			"the second costs more, and is the second level")
	var back: int = run.rebirth()
	_expect(back == SkillTree.cost_of(0) + SkillTree.cost_of(1) and run.inventory.currency == back
			and chief.taken.is_empty() and chief.level == 0 and bench.level == 0
			and SkillTree.start_of(chief) == SkillTree.DREAM,
			"the Tonic of Rebirth gives every node back with the Sora it cost: %d" % back)
	run.inventory.currency = 0
	pass

# That the tree stands as it is laid out: its nodes by kind, every one reachable from the
# Dream, each principium across from its duality, the first skill of a path three nodes from
# its entry, the other two five, the head of its column six, and a bridge seven.
func _check_web_layout() -> void:
	var tree: SkillTree = SkillTree.tree()
	var counted: Dictionary[SkillNode.Kind, int] = {}
	for key: StringName in tree.nodes:
		counted[tree.nodes[key].kind] = counted.get(tree.nodes[key].kind, 0) + 1
	var kinds_right: bool = true
	for kind: SkillNode.Kind in KINDS:
		kinds_right = kinds_right and counted.get(kind, 0) == KINDS[kind]
	_expect(tree.nodes.size() == NODES and kinds_right, "the tree has %d nodes: %s" % [
			tree.nodes.size(), str(counted)])
	var reached: Dictionary[StringName, int] = _distances(SkillTree.DREAM)
	_expect(reached.size() == tree.nodes.size(), "every node is reachable from the Dream")
	var duals: Dictionary[StringName, StringName] = {&"creation": &"calamity",
			&"regression": &"perpetuity", &"change": &"equilibrium",
			&"revocation": &"domination", &"divergence": &"convergence"}
	var places: Dictionary[StringName, int] = {}
	for one: Principium in tree.principia:
		places[one.key] = one.place
	var across: bool = places[&"creation"] == 0
	for key: StringName in duals:
		across = across and absi(places[key] - places[duals[key]]) == 5
	_expect(across, "Creation stands on top and every principium across from its duality: %s"
			% str(places))
	for one: Principium in tree.principia:
		var from: Dictionary[StringName, int] = _distances(StringName("%s/entry" % one.key))
		var reach: Array[int] = []
		for slot: String in ["n_centre", "n_left", "n_right", "gift"]:
			reach.append(from.get(StringName("%s/%s" % [one.key, slot]), -1))
		var bridge: int = 99
		for key: StringName in from:
			if tree.nodes[key].kind == SkillNode.Kind.BRIDGE:
				bridge = mini(bridge, from[key])
		_expect(reach == [3, 5, 5, 6] and bridge == 7 and one.skills.size() == 3,
				"%s: its skills %d, %d and %d nodes from its entry, its column's head %d, "
				% [one.key, reach[0], reach[1], reach[2], reach[3]] + "a bridge %d" % bridge)
	pass

# That a node is taken only touching one held or the start, for a point, and adds what it gives.
func _check_taking(run: SaveData) -> void:
	var velyar: Character = run.member(&"velyar")
	var before: Attributes = velyar.attributes()
	_expect(SkillTree.start_of(velyar) == &"creation/entry" and before.psyche
			== velyar.base.psyche + 1 and before.strength == velyar.base.strength + 1,
			"a Leshy starts at Creation's entry, +1 Psyche and +1 Strength, free")
	_expect(not velyar.take_node(&"creation/gift") and not velyar.take_node(&"calamity/entry"),
			"a node out of reach is refused")
	_expect(velyar.take_node(&"creation/inner_1") and velyar.take_node(&"creation/inner_2")
			and velyar.level == 2 and not velyar.take_node(&"creation/inner_2"),
			"two nodes in a row are two levels, and a node held is not taken twice")
	var dreamer: Character = run.leader()
	_expect(SkillTree.start_of(dreamer) == SkillTree.DREAM and dreamer.take_node(&"dream/strength")
			and dreamer.attributes().strength == dreamer.base.strength + 1,
			"the Dreamer starts at the Dream and takes its minors first")
	dreamer.taken.clear()
	dreamer.level = 0
	pass

# That a gift brings what it names to walk with its bearer, and a Trait needing a feature does
# nothing until that feature's gift is taken.
func _check_features(run: SaveData) -> void:
	var amora: Character = run.member(&"amora")
	for key: StringName in [&"creation/inner_1", &"creation/inner_2", &"creation/n_centre",
			&"creation/column_1", &"creation/column_2"]:
		amora.take_node(key)
	var before: Summon = amora.summoned()
	amora.take_node(&"creation/gift")
	var traits: Array[String] = []
	for one: Skill in SkillTree.skills_of(amora):
		traits.append(one.display_name)
	_expect(before == null and amora.summoned() != null
			and amora.spell_modifiers().size() == 1,
			"Summon brings the creature, and Echoes changes the spells cast: %s"
			% ", ".join(traits))
	var rider: Character = run.member(&"eldryn")
	var mounted: Skill = SkillTree.node(&"domination/f_left").skill
	for key: StringName in [&"domination/inner_1", &"domination/inner_2",
			&"domination/n_centre", &"domination/column_1", &"domination/column_2"]:
		rider.take_node(key)
	var bare: Character = Character.template(&"eldryn").copied()
	bare.taken.assign(rider.taken)
	bare.taken.append(&"domination/f_left")
	rider.take_node(&"domination/gift")
	rider.take_node(&"domination/f_left")
	_expect(mounted != null and SkillTree.working(rider, mounted) and rider.ridden() != null
			and rider.kept() == null and not SkillTree.working(bare, mounted)
			and bare.ridden() == null,
			"Mounted rides the beast with Beast's gift, and does nothing without it")
	rider.taken.clear()
	rider.level = 0
	pass

# That a rebirth gives every node back, and the levels with them, and keeps the start.
func _check_rebirth(run: SaveData) -> void:
	var amora: Character = run.member(&"amora")
	amora.reborn()
	_expect(amora.taken.is_empty() and amora.level == 0
			and SkillTree.start_of(amora) == &"creation/entry",
			"a rebirth gives every node back and the levels with them, the start kept")
	amora.level = 0
	pass

# That Life and Energy whole come from the attributes and the level: Life 30 and Strength for
# every level, Energy 1 and Dexterity.
func _check_fundamentals(run: SaveData) -> void:
	var ur: Character = run.member(&"ur")
	ur.level = 3
	var score: Attributes = ur.attributes()
	var whole: Vitals = ur.vitals()
	_expect(whole.life == 30 + score.strength * 3 and whole.energy == 1 + score.dexterity,
			"Úr at level 3: %d Life, %d Energy" % [whole.life, whole.energy])
	ur.level = 0
	pass

# That a fight's end gives back half of the Life lost, rounded up, and a Rest all of it.
func _check_after_fight(run: SaveData) -> void:
	var gwen: Character = run.member(&"gwendolyn")
	gwen.life_lost = 9
	gwen.recover_after_fight()
	_expect(gwen.life_lost == 4, "half of the Life lost comes back, rounded up: %d still lost"
			% gwen.life_lost)
	gwen.rest()
	_expect(gwen.life_lost == 0, "a Rest makes it whole")
	pass

# That a save keeps every level, every node taken, every pool spent, and the Dreamer's spread.
func _check_save(run: SaveData) -> void:
	var velyar: Character = run.member(&"velyar")
	velyar.life_lost = 5
	run.leader().base = Attributes.rolled(5, 2, 3, 2)
	var packed: Dictionary = CharacterProgress.pack(velyar)
	var back: Character = CharacterProgress.unpack(JSON.parse_string(JSON.stringify(packed)))
	_expect(back != null and back.level == velyar.level and back.taken == velyar.taken
			and back.life_lost == 5,
			"a save keeps the level, the nodes taken and the Life lost: %s" % str(back.taken))
	var dreamer: Character = CharacterProgress.unpack(JSON.parse_string(JSON.stringify(
			CharacterProgress.pack(run.leader()))))
	_expect(dreamer != null and dreamer.base.strength == 5 and dreamer.base.intellect == 3,
			"the Dreamer comes back with their spread")
	pass

# That a version 11 save's Character comes forward: its class and archetypes dropped, its level
# one lower, its hurt kept as Life lost.
func _check_carry_forward() -> void:
	var old: Dictionary = {"id": "aeron", "party": true, "level": 3, "hurt": 6, "strain": 2,
			"vocation": "wizard", "archetypes": ["knight"], "traits": [], "points": [1, 0, 1, 0],
			"scars": [], "rings": []}
	var carried: Dictionary = CharacterProgress.carried_to_identities(old)
	var back: Character = CharacterProgress.unpack(carried)
	_expect(back != null and back.level == 2 and back.life_lost == 6
			and back.taken.is_empty() and not carried.has("vocation"),
			"a version 11 Character comes forward at level 2, 6 Life down")
	pass

# -------------------------------------------------------------------------------------------------

# That every skill of the tree has what its kind says it gives: a way of moving a state of the
# walker's machine that names it, a sword skill its SwordSkill, a spell skill its modifier with
# the line the Grimoire prints, a bond what it brings; and that there are as many as were
# written, each with a name and its words.
func _check_library() -> void:
	var by_kind: Dictionary[Skill.Kind, int] = {}
	var seen: Array[StringName] = []
	var lacking: PackedStringArray = []
	var opened: Array[StringName] = []
	for state: Node in PLAYER.instantiate().get_node(^"%Machine").get_children():
		var legs: MotionState = state as MotionState
		if legs != null and not legs.skill.is_empty():
			opened.append(legs.skill)
	for node: SkillNode in SkillTree.tree().nodes.values():
		var one: Skill = node.skill
		if one == null or seen.has(one.key):
			continue
		seen.append(one.key)
		by_kind[one.kind] = by_kind.get(one.kind, 0) + 1
		var whole: bool = not one.display_name.is_empty() and not one.blurb.is_empty()
		match one.kind:
			Skill.Kind.MOVEMENT:
				whole = whole and opened.has(one.key)
			Skill.Kind.SWORD:
				whole = whole and one.sword != null
			Skill.Kind.SPELL:
				whole = whole and one.spell_modifier != null \
						and not one.spell_modifier.line.is_empty()
			Skill.Kind.BOND:
				whole = whole and one.passive != null
		if not whole:
			lacking.append(String(one.key))
	_expect(seen.size() == SKILLS and lacking.is_empty()
			and by_kind.get(Skill.Kind.MOVEMENT, 0) == 8 and opened.size() == 8,
			"the tree holds %d skills, each with what its kind gives (%s), every way of "
			% [seen.size(), str(by_kind)] + "moving a state of the walker's: lacking %s"
			% ", ".join(lacking))
	pass

# That every spell skill changes the plan of a spell and says so in the Grimoire's words, and
# that the plan of the same spell without it has none of it.
func _check_spell_plans() -> void:
	var spell: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"creation"])
	var plain: SpellPlan = SpellCompiler.compile(spell, [], 0, 0)
	var same: PackedStringArray = []
	var count: int = 0
	var seen: Array[StringName] = []
	for node: SkillNode in SkillTree.tree().nodes.values():
		var one: Skill = node.skill
		if one == null or one.spell_modifier == null or seen.has(one.key):
			continue
		seen.append(one.key)
		count += 1
		var with: SpellPlan = SpellCompiler.compile(spell, [one.spell_modifier], 0, 0)
		if _signature(with) == _signature(plain) \
				or not with.describe().has(one.spell_modifier.line):
			same.append(String(one.key))
	_expect(count == 20 and same.is_empty(),
			"each of the %d spell skills changes the plan of a spell and says so: unchanged %s"
			% [count, ", ".join(same)])
	var sown: SpellPlan = SpellCompiler.compile(spell, [_skill(&"seed").spell_modifier], 0, 0)
	_expect(sown.root.again == 1 and sown.root.linger > 0.0
			and plain.root.linger <= 0.0 and sown.cooldown > plain.cooldown,
			"Seed has the spell stay a moment where it ends, made again as it is with Creation, "
			+ "and adds its weight to the cooldown")
	pass

# Everything of a plan a spell skill may change, as one string to compare two plans by.
func _signature(plan: SpellPlan) -> String:
	return str([plan.copies, plan.arcs, plan.siphon, plan.per_foe, plan.silence, plan.homing,
			plan.splits, plan.draw_scale, plan.field_scale, plan.burst_repeats, plan.pierces,
			plan.refund, plan.signature()])

# -------------------------------------------------------------------------------------------------

# Flight: jump held on in the air lifts a walker who knows how, spending Energy all the
# while, and never one who does not, nor one with no Energy.
func _check_flight() -> void:
	_know([])
	var plain: Array[float] = await _hold_jump(120)
	_know([&"flight"])
	var flown: Array[float] = await _hold_jump(120)
	var spent: Array[float] = await _hold_jump(60, true)
	print("flight: plain %s, flying %s, with no Energy %s" % [plain, flown, spent])
	_expect(plain[1] == 0.0 and flown[1] > 0.0 and flown[0] > plain[0] + 1.0
			and flown[2] > 0.5 and plain[2] < 0.01 and spent[1] == 0.0,
			"jump held on in the air is flight for one who knows how, paid for in Energy, and "
			+ "nothing for one who does not or has none: %.1f m against %.1f"
			% [flown[0], plain[0]])
	pass

# A slow fall: jump held while falling keeps a walker who knows how from falling fast, free.
func _check_glide() -> void:
	_know([])
	var plain: Array[float] = await _drop(true)
	_know([&"glide"])
	var slow: Array[float] = await _drop(true)
	var let_go: Array[float] = await _drop(false)
	_expect(plain[0] > 8.0 and slow[0] < 2.5 and slow[1] > 0.0 and plain[1] == 0.0
			and let_go[0] > 8.0 and slow[2] < 0.01,
			"jump held while falling is a slow fall for one who knows how, free: %.1f m/s "
			% slow[0] + "against %.1f, and %.1f let go" % [plain[0], let_go[0]])
	pass

# A dive: crouch in the air sends a walker who knows how at the ground for a charge, and the
# landing strikes what stands round it, behind it too.
func _check_slam() -> void:
	var dummy: HurtBox = _dummy(HOME + Vector3(0.0, 0.9, 3.0))
	var hits: Array[int] = [0]
	dummy.damaged.connect(func(_hit: HitBox) -> void: hits[0] += 1)
	_know([])
	var plain: bool = await _dive()
	var missed: int = hits[0]
	_know([&"slam"])
	_hero.stamina.fill()
	var dived: bool = await _dive()
	var cost: float = 3.0 - _hero.stamina.level
	dummy.queue_free()
	_expect(not plain and missed == 0 and dived and hits[0] == 1 and cost > 0.75,
			"crouch in the air is a dive for one who knows how, for a charge, and its landing "
			+ "strikes what stands round: %d blow, %.2f charges" % [hits[0], cost])
	pass

# A slide that runs on: on level ground a slide dies away, but for one who knows how it runs
# on for as long as Energy pays for it.
func _check_momentum() -> void:
	_know([])
	var plain: Array[float] = await _slide_flat()
	_know([&"momentum"])
	_hero.stamina.fill()
	var long: Array[float] = await _slide_flat()
	_hero.stamina.fill()
	print("momentum: a slide lasted %d ticks, then %d for %.2f charges" % [roundi(plain[0]),
			roundi(long[0]), long[1]])
	_expect(long[0] > plain[0] * 1.5 and long[1] > 0.5 and plain[1] < 0.01 and long[2] == 1.0
			and plain[2] == 0.0,
			"a slide on level ground runs on for one who knows how, paid for in Energy: %d "
			% roundi(long[0]) + "ticks against %d" % roundi(plain[0]))
	pass

# A run along a wall: a walker who knows how, going fast beside a wall in the air, runs along
# it hardly falling, once.
func _check_wall_run() -> void:
	_know([])
	var plain: Array[float] = await _leap_by_wall()
	_know([&"wall_run"])
	var ran: Array[float] = await _leap_by_wall()
	_expect(plain[0] == 0.0 and ran[0] > 10.0 and ran[1] < 1.5,
			"going fast beside a wall in the air, one who knows how runs along it, hardly "
			+ "falling: %d ticks on it, falling %.1f m/s at most" % [roundi(ran[0]), ran[1]])
	var walked: Array[float] = await _leap_by_wall(false)
	_expect(walked[0] == 0.0 and not _hero.wall_ran,
			"and a jump beside a wall at a walk is still a jump: %d ticks on the wall"
			% roundi(walked[0]))
	var box: HitBox = _hero.hit_box
	var swing: Node = _hero.actions.find(&"Attack")
	box.open(1, Vector3.ONE, _hero, false, false, swing)
	box.close(_hero.machine.find(&"Charge"))
	var kept: bool = box.active
	box.close(swing)
	await _frames(2)
	_expect(kept and not box.active,
			"the one hit box a walker has is closed only by whoever opened it: a dash ending "
			+ "leaves a swing's blow open")
	pass

# The two dashes a skill changes: on the ground one that strikes what it passes, in the air
# one that is faster and that no blow reaches.
func _check_dashes() -> void:
	var dummy: HurtBox = _dummy(HOME + Vector3(0.0, 0.9, -2.5))
	var hits: Array[int] = [0]
	dummy.damaged.connect(func(_hit: HitBox) -> void: hits[0] += 1)
	_know([])
	await _place(HOME)
	await _tap(MotionInput.DASH)
	var plain: StringName = _state()
	await _frames(40)
	var missed: int = hits[0]
	_know([&"overbear"])
	await _place(HOME)
	_hero.stamina.fill()
	await _tap(MotionInput.DASH)
	var charged: StringName = _state()
	await _frames(40)
	dummy.queue_free()
	_expect(plain == &"Dash" and missed == 0 and charged == &"Charge" and hits[0] == 1,
			"a dash on the ground strikes what it passes for one who knows how: %s, %d blow"
			% [charged, hits[0]])
	_know([])
	var air: Array = await _air_dash()
	_know([&"blink"])
	var blink: Array = await _air_dash()
	_mage.rest()
	_expect(air[0] == &"AirDash" and blink[0] == &"Blink" and float(blink[1]) > float(air[1])
			+ 1.0 and bool(air[2]) and not bool(blink[2]),
			"a dash in the air is faster for one who knows how, and no blow reaches them while "
			+ "it lasts: %.1f m against %.1f" % [float(blink[1]), float(air[1])])
	pass

# -------------------------------------------------------------------------------------------------

# What the sword's skills change about the swings: a fourth swing, a harder one out of a dash,
# the combo kept through a dash, a last swing that breaks, a second strike, and a heavy swing
# on attack held.
func _check_swings() -> void:
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	_know([])
	var three: int = swing.swings().size()
	_know([&"fourth_swing"])
	_expect(three == 3 and swing.swings().size() == 4 and (await _swing_clips(4)).size() == 4,
			"Fourth Swing adds a swing to the combo's end: %d" % swing.swings().size())
	_know([])
	var lunge: Array = await _dash_swing(0)
	_know([&"riposte"])
	var harder: Array = await _dash_swing(0)
	_expect(int(harder[0]) == roundi(float(int(lunge[0])) * 1.5) and int(lunge[0]) > 0,
			"Riposte lands a swing out of a dash half again as hard: %d against %d"
			% [int(harder[0]), int(lunge[0])])
	_know([])
	var broken: Array = await _dash_swing(1)
	_know([&"unbroken"])
	var kept: Array = await _dash_swing(1)
	_expect(broken[1] == &"lunge" and kept[1] == swing.combo[1].clip,
			"Unbroken makes a swing out of a dash the combo's next, not a lunge: %s against %s"
			% [kept[1], broken[1]])
	_know([])
	var soft: Array = await _last_swing()
	_know([&"sunder"])
	var hard: Array = await _last_swing()
	_expect(not bool(soft[0]) and bool(hard[0]),
			"Sunder has the combo's last swing break a wind-up")
	_know([])
	var once: Array = await _last_swing()
	_know([&"twin_cut"])
	var twice: Array = await _last_swing()
	_expect(int(once[1]) == 3 and int(twice[1]) == 6,
			"Twin Cut has every swing strike a second time: %d blows in three swings, "
			% int(twice[1]) + "against %d" % int(once[1]))
	_know([])
	var plain: bool = await _held_swing()
	_know([&"charged_swing"])
	var heavy: bool = await _held_swing()
	_expect(not plain and heavy,
			"Charged Swing follows a swing with the heavy one when attack is held through it")
	pass

# The spells the sword's skills loose: a circle that bursts on the combo's last swing (one
# body out at a time: its burst comes after it), a wave on every
# swing, and the Down slot's spell on the last, at no cooldown.
func _check_swing_spells() -> void:
	_hero.spell_book.learn(_mage, [Spell.of(Spell.Nature.OFFENSIVE, [])])
	_know([])
	var none: Array[int] = await _spells_by_swing()
	_know([&"ruin"])
	var ruin: Array[int] = await _spells_by_swing()
	_know([&"shifting_edge"])
	var edge: Array[int] = await _spells_by_swing()
	_know([&"spellblade"])
	var blade: Array[int] = await _spells_by_swing()
	_expect(none == [0, 0, 0] and ruin == [0, 0, 1] and edge == [1, 1, 1] and blade == [0, 0, 1]
			and _hero.spell_book.cooldown_left(0) == 0.0,
			"a swing looses a spell for one who knows how: Ruin on the last %s, Shifting Edge "
			% [ruin] + "on every one %s, Spellblade the Down slot's on the last %s, on no "
			% [edge, blade] + "cooldown")
	pass

# Poise: a light blow no longer breaks a swing, a heavy one still does.
func _check_poise() -> void:
	var blow: HitBox = HitBox.new()
	_yard.add_child(blow)
	blow.wielder = blow
	_know([])
	var reeled: StringName = await _struck_mid_swing(blow, 4)
	_know([&"poise"])
	var stood: StringName = await _struck_mid_swing(blow, 4)
	var felled: StringName = await _struck_mid_swing(blow, 12)
	blow.queue_free()
	_mage.rest()
	_expect(reeled == &"Stagger" and stood == &"Attack" and felled == &"Stagger",
			"Poise keeps a swing through a light blow, not through a heavy one: %s, %s, %s"
			% [reeled, stood, felled])
	pass

# The spell skills out in the yard, cast at a band: a circle's burst breaking out twice (the
# circle's own blow before it both times), Life back
# for what a blow takes, a foe's blows held back, a field left where a bolt ends, and a
# cooldown given back when the spell struck.
func _check_spells_cast() -> void:
	await _place(HOME)
	var band: EnemyGroup = await _band(HOME + Vector3(0.0, 0.0, -3.0), 1)
	var foe: Foe = band.foes[0]
	var burst: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"calamity"], &"circle")
	var bolt: Spell = Spell.of(Spell.Nature.OFFENSIVE, [])
	var once: int = await _cast(burst, [])
	var twice: int = await _cast(burst, [&"aftershock"])
	_expect(once == 2 and twice == 3,
			"Aftershock has a burst break out a second time: %d blows against %d"
			% [twice, once])
	_mage.life_lost = 10
	await _cast(burst, [])
	var unhealed: int = _mage.life_lost
	await _cast(burst, [&"siphon"])
	_expect(unhealed == 10 and _mage.life_lost < 10,
			"Siphon gives Life back for what a blow takes: %d lost, from 10" % _mage.life_lost)
	_mage.rest()
	await _cast(bolt, [])
	var rested: float = _longest_rest(foe)
	await _cast(bolt, [&"silence"])
	_expect(rested == 0.0 and _longest_rest(foe) > 1.0,
			"Silence holds the struck foe's blows back: %.1f s" % _longest_rest(foe))
	var single: int = await _cast(bolt, [])
	var seeded: int = await _cast(bolt, [&"seed"])
	_expect(single == 1 and seeded > 1,
			"Seed leaves a field where the bolt ends, striking on: %d blows against %d"
			% [seeded, single])
	await _cast(bolt, [])
	var kept: float = _hero.spell_book.cooldown_share(0)
	await _cast(bolt, [&"rewind"])
	_expect(_hero.spell_book.cooldown_share(0) < kept - 0.1,
			"Rewind gives cooldown back when the spell struck: %.2f of it left against %.2f"
			% [_hero.spell_book.cooldown_share(0), kept])
	_mage.taken.clear()
	band.queue_free()
	pass

# -------------------------------------------------------------------------------------------------

# Builds the yard the skills are tried in: level ground, a long wall to run along, and the
# leader, dressed as the run's and with a book of spells.
func _build_yard(run: SaveData) -> void:
	_yard = Node3D.new()
	_yard.name = "Yard"
	get_tree().root.add_child(_yard)
	_block(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0), PhysicsLayers.GROUND)
	_block(Vector3(-2.5, 6.0, -20.0), Vector3(1.0, 12.0, 80.0), PhysicsLayers.WORLD)
	_mage = run.leader()
	_mage.taken.clear()
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_hero.global_position = HOME
	_hero.reset_physics_interpolation()
	_hero.dress(_mage)
	_hero.stamina.set_charges(3)
	pass

# Has the leader know the skills named, and none other: the ways of moving they open and what
# the sword's among them change about the swings, as one.
func _know(keys: Array[StringName]) -> void:
	var swings: Array[SwordSkill] = []
	for key: StringName in keys:
		if _skill(key).sword != null:
			swings.append(_skill(key).sword)
	var known: Array[StringName] = []
	known.assign(keys)
	_hero.learn(known, SwordSkill.merged(swings))
	pass

# Holds the attack down for this tick, or lets it go.
func _press_attack(down: bool) -> void:
	if down:
		Input.action_press(MotionInput.ATTACK)
	else:
		Input.action_release(MotionInput.ATTACK)
	pass

# The skill of the tree with that key.
func _skill(key: StringName) -> Skill:
	for node: SkillNode in SkillTree.tree().nodes.values():
		if node.skill != null and node.skill.key == key:
			return node.skill
	return null

# The key of the node the skill with that key stands on.
func _node_of(key: StringName) -> StringName:
	for node: SkillNode in SkillTree.tree().nodes.values():
		if node.skill != null and node.skill.key == key:
			return node.key
	return &""

# Holds jump for so many ticks from a standstill, with all its Energy or kept at none: how
# high the leader rose, for how many ticks it flew, and the Energy it spent.
func _hold_jump(ticks: int, drained: bool = false) -> Array[float]:
	await _place(HOME)
	_hero.stamina.fill()
	var had: float = _hero.stamina.level
	var ground: float = _hero.global_position.y
	var peak: float = 0.0
	var flying: float = 0.0
	var least: float = had
	Input.action_press(MotionInput.JUMP)
	for tick: int in range(ticks):
		if drained:
			_hero.stamina.level = 0.0
		await _frames(1)
		peak = maxf(peak, _hero.global_position.y - ground)
		flying += 1.0 if _state() == &"Fly" else 0.0
		least = minf(least, _hero.stamina.level)
	Input.action_release(MotionInput.JUMP)
	await _land()
	_hero.stamina.fill()
	return [peak, flying, had - least]

# Drops the leader from high up, jump held or not: the fastest it fell, for how many ticks it
# glided, and the Energy it spent.
func _drop(held: bool) -> Array[float]:
	await _place(HOME)
	_hero.stamina.fill()
	_hero.global_position = HOME + Vector3.UP * 24.0
	_hero.velocity = Vector3.ZERO
	_hero.reset_physics_interpolation()
	if held:
		Input.action_press(MotionInput.JUMP)
	var fastest: float = 0.0
	var gliding: float = 0.0
	var least: float = _hero.stamina.level
	for tick: int in range(90):
		await _frames(1)
		fastest = maxf(fastest, -_hero.velocity.y)
		gliding += 1.0 if _state() == &"Glide" else 0.0
		least = minf(least, _hero.stamina.level)
	Input.action_release(MotionInput.JUMP)
	await _land()
	return [fastest, gliding, 3.0 - least]

# Jumps and presses crouch in the air: whether the leader dived.
func _dive() -> bool:
	await _place(HOME)
	Input.action_press(MotionInput.JUMP)
	await _frames(14)
	Input.action_release(MotionInput.JUMP)
	await _tap(MotionInput.CROUCH)
	var dived: bool = _state() == &"Slam"
	await _land()
	await _frames(30)
	return dived

# Dashes on level ground and drops into a slide with crouch held: how many ticks it slid, the
# Energy the slide spent, and whether it was the slide that runs on.
func _slide_flat() -> Array[float]:
	await _place(HOME)
	_hero.stamina.fill()
	await _tap(MotionInput.DASH)
	Input.action_press(MotionInput.CROUCH)
	await _frames(2)
	var had: float = _hero.stamina.level
	var long: float = 1.0 if _state() == &"LongSlide" else 0.0
	var slid: float = 0.0
	var least: float = had
	for tick: int in range(600):
		await _frames(1)
		if not _hero.sliding:
			break
		slid += 1.0
		least = minf(least, _hero.stamina.level)
	Input.action_release(MotionInput.CROUCH)
	await _frames(10)
	return [slid, had - least, long]

# Runs along the wall's foot and springs out of a dash beside it: for how many ticks the
# leader ran on the wall, and the fastest it fell while it did.
func _leap_by_wall(running: bool = true) -> Array[float]:
	await _place(BY_WALL)
	_hero.stamina.fill()
	_hold(Vector2(0.0, -1.0))
	await _frames(10)
	if running:
		await _tap(MotionInput.DASH)
	await _frames(8)
	Input.action_press(MotionInput.JUMP)
	var on_wall: float = 0.0
	var fell: float = 0.0
	var waited: int = 0
	while waited < 12 or ((_hero.airborne or not _hero.is_on_floor()) and waited < 300):
		await _frames(1)
		if waited == 12:
			Input.action_release(MotionInput.JUMP)
		if _state() == &"WallRun":
			on_wall += 1.0
			fell = maxf(fell, -_hero.velocity.y)
		waited += 1
	Input.action_release(MotionInput.JUMP)
	_hold(Vector2.ZERO)
	return [on_wall, fell]

# Jumps and dashes in the air: the state the dash was, how far it carried, and whether a blow
# landed late in it took any Life.
func _air_dash() -> Array:
	await _place(HOME)
	_hero.stamina.fill()
	_mage.rest()
	var blow: HitBox = HitBox.new()
	_yard.add_child(blow)
	blow.wielder = blow
	blow.damage = 1
	Input.action_press(MotionInput.JUMP)
	await _frames(14)
	Input.action_release(MotionInput.JUMP)
	var from: Vector3 = _hero.global_position
	await _tap(MotionInput.DASH)
	var state: StringName = _state()
	await _frames(8)
	_hero.take_blow(blow)
	var hurt: bool = _mage.life_lost > 0
	await _frames(6)
	var far: float = Walker.flat(_hero.global_position - from).length()
	blow.queue_free()
	await _land()
	await _frames(40)
	return [state, far, hurt]

# Makes so many swings on end from a standstill, and returns the clip of each.
func _swing_clips(many: int) -> Array[StringName]:
	await _place(HOME)
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	var seen: Array[StringName] = []
	var last: AttackMove = null
	for tick: int in range(many * 60):
		_press_attack(tick % 6 == 0)
		await _frames(1)
		if _action() == &"Attack" and swing.move != last:
			last = swing.move
			seen.append(swing.move.clip)
		if seen.size() >= many:
			break
	Input.action_release(MotionInput.ATTACK)
	await _frames(70)
	return seen

# Makes so many swings from a standstill, then dashes and swings out of the dash: the damage
# that swing's blow opened with, and its clip.
func _dash_swing(first: int) -> Array:
	await _place(HOME)
	_hero.stamina.fill()
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	for made: int in range(first):
		await _tap(MotionInput.ATTACK)
		await _frames(34)
	await _tap(MotionInput.DASH)
	await _frames(3)
	await _tap(MotionInput.ATTACK)
	var blow: int = 0
	for tick: int in range(50):
		await _frames(1)
		if _hero.hit_box.active and blow == 0:
			blow = _hero.hit_box.damage
	var clip: StringName = swing.move.clip if swing.move != null else &""
	await _frames(60)
	return [blow, clip]

# Makes the combo's three swings from a standstill at a dummy deep enough to stand in every
# one of them: whether the last swing's blow was one that breaks, and how many blows landed
# in all.
func _last_swing() -> Array:
	await _place(HOME)
	var dummy: HurtBox = _dummy(HOME + Vector3(0.0, 0.9, -6.0), Vector3(4.0, 1.8, 12.0))
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	var landed: Array[bool] = []
	dummy.damaged.connect(func(hit: HitBox) -> void: landed.append(hit.breaks))
	var steps: int = 0
	var last: AttackMove = null
	for tick: int in range(200):
		_press_attack(tick % 6 == 0 and steps < 3)
		await _frames(1)
		if _action() == &"Attack" and swing.move != last:
			last = swing.move
			steps += 1
		if _action() != &"Attack" and steps >= 3:
			break
	Input.action_release(MotionInput.ATTACK)
	await _frames(70)
	dummy.queue_free()
	return [not landed.is_empty() and landed.back(), landed.size()]

# Holds attack through a swing: whether the heavy swing followed it.
func _held_swing() -> bool:
	await _place(HOME)
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	var heavy: bool = false
	Input.action_press(MotionInput.ATTACK)
	for tick: int in range(120):
		await _frames(1)
		heavy = heavy or (_action() == &"Attack" and _hero.sword.charged != null
				and swing.move == _hero.sword.charged)
	Input.action_release(MotionInput.ATTACK)
	await _frames(70)
	return heavy

# Makes the combo's three swings from a standstill: how many spells each one loosed.
func _spells_by_swing() -> Array[int]:
	await _place(HOME)
	_hero.spell_book.rest_all()
	var swing: ActionAttack = _hero.actions.find(&"Attack") as ActionAttack
	var loosed: Array[int] = [0, 0, 0]
	var seen: Array[Node] = []
	var step: int = -1
	var last: AttackMove = null
	for tick: int in range(200):
		_press_attack(tick % 6 == 0 and step < 2)
		await _frames(1)
		if _action() == &"Attack" and swing.move != last:
			last = swing.move
			step += 1
		for body: Node in get_tree().get_nodes_in_group(SpellBody.GROUP):
			if not seen.has(body) and step >= 0 and step < 3:
				seen.append(body)
				loosed[step] += 1
		if step >= 2 and _action() != &"Attack":
			break
	Input.action_release(MotionInput.ATTACK)
	await _spent()
	await _frames(40)
	return loosed

# Starts a swing and lands a blow of so much on the leader in the middle of it: what the
# leader's upper body is doing right after.
func _struck_mid_swing(blow: HitBox, damage: int) -> StringName:
	await _place(HOME)
	_mage.rest()
	await _tap(MotionInput.ATTACK)
	await _frames(4)
	blow.damage = damage
	_hero.take_blow(blow)
	await _frames(1)
	var doing: StringName = _action()
	await _frames(80)
	return doing

# Casts a spell from the first slot at the band, the mage holding the skills named and none
# other: how many blows the band took from it.
func _cast(spell: Spell, keys: Array[StringName]) -> int:
	_mage.taken.clear()
	for key: StringName in keys:
		_mage.taken.append(_node_of(key))
	_hero.spell_book.learn(_mage, [spell])
	_hero.spell_book.rest_all()
	_blows.clear()
	await _place(HOME)
	_hero.spell_book.loose(0, _hero)
	await _spent()
	return _blows.size()

# The longest any blow of a foe has still to rest.
func _longest_rest(foe: Foe) -> float:
	var longest: float = 0.0
	for move: AttackMove in foe.temper.blows:
		longest = maxf(longest, float(foe.get(&"_rests").get(move, 0.0)))
	return longest

# Waits until no spell is left out in the yard, a few frames more for its last blow.
func _spent() -> void:
	var waited: int = 0
	while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty() and waited < 900:
		await get_tree().physics_frame
		waited += 1
	await _frames(3)
	pass

# Stands a band of so many sturdy foes at a place, hittable and stock-still, and counts every
# blow they take.
func _band(at: Vector3, many: int) -> EnemyGroup:
	var beast: Nightmare = load(BEAST) as Nightmare
	var pack: Encounter = Encounter.new()
	for index: int in range(many):
		pack.foes.append(beast)
	var band: EnemyGroup = EnemyGroup.new()
	band.key = &"probe_band"
	band.encounter = pack
	band.position = at
	_yard.add_child(band)
	band.watch(_hero)
	await _frames(4)
	band.set_physics_process(false)
	for foe: Foe in band.foes:
		foe.set_hittable(true)
		foe.set_physics_process(false)
		foe.whole = STURDY
		foe.life = STURDY
		foe.struck.connect(func(struck: Foe, hit: HitBox) -> void:
				_blows.append([struck, hit.damage]))
	return band

# Stands a dummy that can be struck at a place, as large as a body or as asked.
func _dummy(at: Vector3, size: Vector3 = Vector3(0.8, 1.8, 0.8)) -> HurtBox:
	var dummy: HurtBox = HurtBox.new()
	var hull: CollisionShape3D = CollisionShape3D.new()
	var form: BoxShape3D = BoxShape3D.new()
	form.size = size
	hull.shape = form
	dummy.add_child(hull)
	dummy.collision_layer = PhysicsLayers.FOE_HURT
	dummy.collision_mask = 0
	_yard.add_child(dummy)
	dummy.global_position = at
	return dummy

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

# Puts the leader at a spot, still, on its feet, facing forward, with no chain of swings
# open, and lets it settle there.
func _place(at: Vector3) -> void:
	_hold(Vector2.ZERO)
	for action: StringName in [MotionInput.JUMP, MotionInput.CROUCH, MotionInput.ATTACK,
			MotionInput.DASH]:
		Input.action_release(action)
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
	while (_hero.airborne or not _hero.is_on_floor()) and waited < 600:
		await _frames(1)
		waited += 1
	await _frames(2)
	pass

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

# The fewest steps from one node to every other.
func _distances(start: StringName) -> Dictionary[StringName, int]:
	var tree: SkillTree = SkillTree.tree()
	var found: Dictionary[StringName, int] = {start: 0}
	var edge: Array[StringName] = [start]
	while not edge.is_empty():
		var key: StringName = edge.pop_front()
		for next: StringName in tree.nodes[key].links:
			if not found.has(next):
				found[next] = found[key] + 1
				edge.append(next)
	return found

# Lets the game run for a number of physics frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
		await get_tree().process_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
