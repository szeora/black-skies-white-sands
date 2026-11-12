extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ORDER: Array[StringName] = [&"creation", &"calamity", &"regression", &"perpetuity",
		&"change", &"equilibrium", &"revocation", &"domination", &"divergence", &"convergence"]
const ARCING: SpellModifier = preload("res://magic/modifiers/arcing.tres")
const ECHOES: SpellModifier = preload("res://magic/modifiers/echoes.tres")
const LIGHTNING_RING: String = "res://items/library/lightning_ring.tres"
const PLAYER: PackedScene = preload("res://world/player_body.tscn")
const BEAST: String = "res://characters/nightmares/husk.tres"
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

# Checks the spells' core: what a spell is, that compiling one is pure and reads it in the
# order written, and what modifiers and attributes do to the plan.
func _ready() -> void:
	await get_tree().process_frame
	_check_recipes()
	_check_compiling()
	_check_modifiers()
	_yard = Node3D.new()
	get_tree().root.add_child(_yard)
	_block(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0), PhysicsLayers.GROUND)
	_mage = GameState.new_run().leader()
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_hero.dress(_mage)
	_hero.global_position = Vector3(0.0, 0.1, 0.0)
	_hero.safe_for(99999.0)
	await _frames(20)
	await _check_example()
	await _check_every_step()
	await _check_kinds()
	await _check_modified_casts()
	await _check_casting()
	print("MAGIC done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The ten Principia are listed in the order given, and a spell is up to four of them, none
# twice, kept by a save as its nature and its steps.
func _check_recipes() -> void:
	var listed: Array[StringName] = []
	for home: Principium in SkillTree.listed():
		listed.append(home.key)
	var ring: Array[int] = []
	for home: Principium in SkillTree.tree().principia:
		ring.append(home.place)
	_expect(listed == ORDER and ring == [0, 1, 2, 3, 4, 5, 6, 7, 8, 9],
			"the ten principia are listed Creation to Convergence in the order given, the "
			+ "tree's ring left as it was: %s" % [listed])
	var spell: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"creation"])
	var taken: Array[bool] = [spell.take(&"revocation", 2), spell.take(&"regression", 2),
			spell.take(&"creation"), spell.take(&"regression")]
	_expect(taken == [true, false, false, true] and spell.steps.size() == 3 and spell.sound(),
			"a spell takes a Principium only while a step is open for it, and none twice: %s"
			% [spell.steps])
	var whole: Spell = Spell.of(Spell.Nature.OFFENSIVE, ORDER)
	var widest: SpellPlan = SpellCompiler.compile(whole, [], 2, 2)
	_expect(Spell.STEPS_MOST == 10 and Spell.STEPS_FIRST == 2 and whole.sound()
			and not whole.can_take(&"creation") and widest.sound
			and widest.describe().size() == 10,
			"a spell of all ten Principia is sound and compiles, a line a step: %.1f s"
			% widest.cooldown)
	var run: SaveData = SaveData.new()
	var heard: Array[int] = []
	run.step_opened.connect(func(now: int) -> void: heard.append(now))
	var long: Spell = _spell([&"creation", &"revocation", &"regression"])
	var refused: int = run.write_spell(long)
	var short: int = run.write_spell(_spell([&"creation", &"revocation"]))
	var granted: Array[bool] = [run.open_step(&"probe/a"), run.open_step(&"probe/a")]
	_expect(run.steps_open == 3 and refused == SaveData.NO_SPELL and short == 0
			and granted == [true, false] and heard == [3] and run.write_spell(long) == 1,
			"a journey begins with two steps open and refuses a longer spell; a grant opens "
			+ "one more, once, and then the longer spell is written")
	for index: int in range(12):
		run.open_step(StringName("probe/%d" % index))
	_expect(run.steps_open == Spell.STEPS_MOST and not run.open_step(&"probe/last"),
			"and no more than ten are ever open: %d" % run.steps_open)
	var empty: Spell = Spell.of(Spell.Nature.OFFENSIVE, [])
	var twice: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"calamity", &"calamity"])
	var unknown: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"nothing"])
	var unwritten: Spell = Spell.of(Spell.Nature.SUMMON, [&"creation"])
	_expect(not empty.sound() and not twice.sound() and not unknown.sound()
			and not unwritten.sound() and StepRule.written(Spell.Nature.OFFENSIVE)
			and not StepRule.written(Spell.Nature.SUMMON)
			and not SpellCompiler.compile(twice, [], 1, 1).sound
			and SpellCompiler.compile(twice, [], 1, 1).phases.is_empty(),
			"one with no step, a step twice, an unknown step or a nature not written yet is "
			+ "not sound, and compiles to nothing")
	var every: bool = true
	for key: StringName in ORDER:
		var rule: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, key)
		every = every and rule != null and rule.principium == key \
				and not rule.first_line.is_empty() and not rule.later_line.is_empty() \
				and rule.weight > 0.0
	_expect(every, "every Principium has an Offensive rule, with a line for coming first and "
			+ "one for coming later")
	var kept: Spell = Spell.unpacked(JSON.parse_string(JSON.stringify(spell.packed())))
	_expect(kept != null and kept.same_as(spell) and Spell.unpacked({"nature": "offensive",
			"steps": ["calamity", "calamity"]}) == null and Spell.unpacked("nothing") == null,
			"a spell comes back from a save as it was written, and one that is not sound "
			+ "comes back as none")
	pass

# Compiling is pure, reads the steps in the order written, and prices the spell by them.
func _check_compiling() -> void:
	var example: Spell = Spell.of(Spell.Nature.OFFENSIVE,
			[&"creation", &"revocation", &"regression"])
	var once: SpellPlan = SpellCompiler.compile(example, [], 2, 2)
	var again: SpellPlan = SpellCompiler.compile(example, [], 2, 2)
	_expect(once.sound and once.describe() == again.describe()
			and is_equal_approx(once.cooldown, again.cooldown) and once.damage == again.damage
			and once.phases.size() == again.phases.size() and once.describe().size() == 3,
			"the same spell, modifiers and scores compile to the same plan: %s"
			% " ".join(once.describe()))
	var creation: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, &"creation")
	var revocation: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, &"revocation")
	var regression: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, &"regression")
	_expect(once.lines == PackedStringArray([creation.first_line, revocation.later_line,
			regression.later_line]),
			"his example reads made, sent, returning: the first step's rule for coming first, "
			+ "the others' for coming later")
	var turned: SpellPlan = SpellCompiler.compile(Spell.of(Spell.Nature.OFFENSIVE,
			[&"regression", &"revocation", &"creation"]), [], 2, 2)
	_expect(turned.lines == PackedStringArray([regression.first_line, revocation.later_line,
			creation.later_line]) and turned.describe() != once.describe()
			and is_equal_approx(turned.cooldown, once.cooldown),
			"the same three Principia in another order are another spell, at the same price: "
			+ "%s" % " ".join(turned.describe()))
	var alone: SpellPlan = SpellCompiler.compile(Spell.of(Spell.Nature.OFFENSIVE,
			[&"creation"]), [], 2, 2)
	var burst: SpellPlan = SpellCompiler.compile(Spell.of(Spell.Nature.OFFENSIVE,
			[&"creation", &"calamity"]), [], 2, 2)
	_expect(alone.lines == PackedStringArray([creation.first_line, creation.loosed_line])
			and burst.lines.size() == 3 and burst.lines[1] == creation.loosed_line
			and not once.lines.has(creation.loosed_line),
			"a bolt no later step sends is loosed right after it is made, and one that is "
			+ "sent is not: %s" % " ".join(burst.lines))
	var long: SpellPlan = SpellCompiler.compile(Spell.of(Spell.Nature.OFFENSIVE,
			[&"creation", &"revocation", &"regression", &"calamity"]), [], 2, 2)
	var whole: float = SpellCompiler.BASE_COOLDOWN + creation.weight + revocation.weight \
			+ regression.weight
	_expect(is_equal_approx(once.cooldown, whole * (1.0 - SpellCompiler.haste(2)))
			and alone.cooldown < once.cooldown and once.cooldown < long.cooldown,
			"the cooldown is a base and what each step weighs: %.2f s for one step, %.2f for "
			% [alone.cooldown, once.cooldown] + "three, %.2f for four" % long.cooldown)
	var keen: SpellPlan = SpellCompiler.compile(example, [], 8, 2)
	var deep: SpellPlan = SpellCompiler.compile(example, [], 2, 8)
	_expect(keen.cooldown < once.cooldown and keen.damage == once.damage
			and deep.damage > once.damage and is_equal_approx(deep.cooldown, once.cooldown)
			and SpellCompiler.compile(example, [], 99, 2).cooldown
			>= whole * (1.0 - SpellCompiler.HASTE_MOST) - 0.001,
			"Intellect shortens the cooldown and nothing else (%.2f s at 8), never past its "
			% keen.cooldown + "most; Psyche raises what it does and nothing else (%d over %d)"
			% [deep.damage, once.damage])
	pass

# A ring's and a Trait's modifiers shape the plan, each where it applies, and a Character
# carries them into the plan of what they cast.
func _check_modifiers() -> void:
	var example: Spell = Spell.of(Spell.Nature.OFFENSIVE,
			[&"creation", &"revocation", &"regression"])
	var other: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"calamity", &"creation"])
	var plain: SpellPlan = SpellCompiler.compile(example, [], 2, 2)
	var both: SpellPlan = SpellCompiler.compile(example, [ARCING, ECHOES], 2, 2)
	_expect(plain.arcs == 0 and plain.copies == 0 and both.arcs == ARCING.arcs
			and both.copies == ECHOES.copies and both.notes == PackedStringArray([ARCING.line,
			ECHOES.line]) and both.describe().size() == plain.describe().size() + 2
			and is_equal_approx(both.cooldown, plain.cooldown + (ARCING.weight + ECHOES.weight)
			* (1.0 - SpellCompiler.haste(2))),
			"the lightning ring's arc and the Creation Trait's copies are in the plan and in "
			+ "its words, and each weighs on the cooldown: %s" % " ".join(both.notes))
	var begun: SpellPlan = SpellCompiler.compile(other, [ARCING, ECHOES], 2, 2)
	_expect(begun.arcs == ARCING.arcs and begun.copies == 0
			and begun.notes == PackedStringArray([ARCING.line]),
			"a modifier kept to spells begun with a Principium leaves the others alone")
	var run: SaveData = GameState.new_run()
	var mage: Character = run.leader()
	var bare: SpellPlan = mage.plan_of(example)
	mage.wear(Item.of(load(LIGHTNING_RING) as Article))
	var ringed: SpellPlan = mage.plan_of(example)
	for node: SkillNode in SkillTree.tree().nodes.values():
		if node.skill != null and node.skill.spell_modifier == ECHOES:
			mage.taken.append(node.key)
	var learned: SpellPlan = mage.plan_of(example)
	var score: Attributes = mage.attributes()
	_expect(bare.modifiers.is_empty() and ringed.modifiers == [ARCING]
			and learned.modifiers == [ARCING, ECHOES]
			and bare.damage == SpellCompiler.compile(example, [], score.intellect,
			score.psyche).damage,
			"a Character casts with what they wear and hold: nothing, then the ring, then "
			+ "the ring and the Trait")
	pass

# His example, cast in a yard: made, sent at the foe, and back, striking going and coming.
func _check_example() -> void:
	var band: EnemyGroup = await _band(Vector3(0.0, 0.0, -8.0), 1)
	var plan: SpellPlan = _mage.plan_of(_spell([&"creation", &"revocation", &"regression"]))
	var made: Array[SpellBody] = _cast([&"creation", &"revocation", &"regression"])
	var ends: Array[Vector3] = []
	if not made.is_empty():
		made[0].ended.connect(func(body: SpellBody) -> void:
				ends.append(body.global_position))
	await _spent()
	_expect(made.size() == 1 and _blows.size() == 2 and _blows[0][0] == band.foes[0]
			and _blows[1][0] == band.foes[0] and _blows[0][1] == plan.blow(1.0)
			and _blows[0][2] and ends.size() == 1
			and Walker.flat(ends[0] - _hero.global_position).length() < 3.0,
			"his example is made, sent at the foe and comes back, striking going and coming "
			+ "and ending at the caster: %d blows of %d, ended %.1f m off" % [_blows.size(),
			plan.blow(1.0), Walker.flat(ends[0] - _hero.global_position).length()
			if not ends.is_empty() else -1.0])
	var turned: Array[SpellBody] = _cast([&"regression", &"revocation", &"creation"])
	var far: Array[Vector3] = []
	if not turned.is_empty():
		turned[0].ended.connect(func(body: SpellBody) -> void:
				far.append(body.global_position))
	await _spent()
	_expect(turned.size() == 1 and not _blows.is_empty() and far.size() == 1
			and Walker.flat(far[0] - _hero.global_position).length() > 5.0,
			"the same three in another order do something else: it ends out at the foe, "
			+ "%.1f m off" % (Walker.flat(far[0] - _hero.global_position).length()
			if not far.is_empty() else -1.0))
	band.queue_free()
	await _frames(2)
	pass

# Every Principium does something first and something later: each alone, and each after
# Creation, lands on a foe three metres ahead and is gone again.
func _check_every_step() -> void:
	var band: EnemyGroup = await _band(Vector3(0.0, 0.0, -3.0), 1)
	var dead: PackedStringArray = []
	var stuck: PackedStringArray = []
	for key: StringName in ORDER:
		var recipes: Array[Array] = [[key]]
		if key != &"creation":
			recipes.append([&"creation", key])
		for steps: Array in recipes:
			var made: Array[SpellBody] = _cast(Array(steps, TYPE_STRING_NAME, &"", null))
			var gone: bool = await _spent()
			if made.is_empty() or _blows.is_empty():
				dead.append(str(steps))
			if not gone:
				stuck.append(str(steps))
	_expect(dead.is_empty() and stuck.is_empty(),
			"all ten Principia, first and after Creation, strike a foe ahead and end: none "
			+ "dead %s, none left over %s" % [dead, stuck])
	band.queue_free()
	await _frames(2)
	pass

# What the kinds of phase do, each measured on the foes it meets.
func _check_kinds() -> void:
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -3.0), 2)
	pair.foes[0].global_position = Vector3(-3.0, 0.0, 0.0)
	pair.foes[1].global_position = Vector3(3.0, 0.0, 0.0)
	await _frames(2)
	var burst: SpellPlan = _mage.plan_of(_spell([&"calamity"]))
	_cast([&"calamity"])
	await _spent()
	_expect(_blows.size() == 2 and _blows[0][0] != _blows[1][0]
			and _blows[0][1] == burst.blow(0.8),
			"Calamity's burst reaches a foe either side of the caster: %d struck for %d"
			% [_blows.size(), burst.blow(0.8)])
	_cast([&"equilibrium"])
	await _spent()
	var shared: int = _blows[0][1] if not _blows.is_empty() else 0
	pair.foes[1].global_position = Vector3(60.0, 0.0, 0.0)
	await _frames(2)
	_cast([&"equilibrium"])
	await _spent()
	_expect(_blows.size() == 1 and shared == burst.blow(1.0) and _blows[0][1] == burst.blow(2.0),
			"Equilibrium's blow is shared evenly: %d each between two, %d on one alone"
			% [shared, _blows[0][1] if not _blows.is_empty() else 0])
	_cast([&"perpetuity"])
	await _spent()
	_expect(_blows.size() >= 4, "Perpetuity's field strikes on: %d blows" % _blows.size())
	pair.foes[0].global_position = Vector3(0.0, 0.0, -2.0)
	await _frames(2)
	_mage.life_lost = 10
	_cast([&"regression"])
	await _spent()
	_expect(_blows.size() == 1 and _mage.life_lost < 10,
			"Regression's blow gives Life back: %d lost after 10" % _mage.life_lost)
	pair.foes[0].global_position = Vector3(0.0, 0.0, -4.0)
	pair.foes[1].global_position = Vector3(0.0, 0.0, -8.0)
	await _frames(2)
	_cast([&"change"])
	await _spent()
	var through: int = _blows.size()
	_cast([&"creation"])
	await _spent()
	_expect(through == 2 and _blows.size() == 1,
			"Change's wave passes through a foe to the one behind it (%d struck), a plain "
			% through + "bolt stops at the first (%d)" % _blows.size())
	var heavy: SpellPlan = _mage.plan_of(_spell([&"domination"]))
	_cast([&"domination"])
	await _spent()
	var hard: int = _blows[0][1] if not _blows.is_empty() else 0
	_cast([&"revocation"])
	await _spent()
	_expect(hard == heavy.blow(1.8) and _blows.size() == 1 and _blows[0][2],
			"Domination's bolt strikes hard (%d) and Revocation's cuts a wind-up short" % hard)
	var bodies: Array[SpellBody] = _cast([&"divergence"])
	await _frames(4)
	var three: int = get_tree().get_nodes_in_group(SpellBody.GROUP).size()
	await _spent()
	_expect(bodies.size() == 1 and three == 3, "Divergence makes three bolts: %d" % three)
	_cast([&"creation", &"revocation", &"domination"])
	await _spent()
	_expect(_blows.size() == 2 and _blows[0][0] != _blows[1][0],
			"Domination after a bolt has struck seeks the next foe: %d struck" % _blows.size())
	pair.foes[0].global_position = Vector3(-2.5, 0.0, -6.0)
	pair.foes[1].global_position = Vector3(2.5, 0.0, -6.0)
	await _frames(2)
	_cast([&"convergence"])
	while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty():
		for foe: Foe in pair.foes:
			foe.step(Vector3.ZERO, 1.0 / 60.0)
		await get_tree().physics_frame
	var apart: float = pair.foes[0].global_position.distance_to(pair.foes[1].global_position)
	_expect(apart < 2.5, "Convergence draws the foes together: %.1f m apart from 5" % apart)
	pair.queue_free()
	await _frames(2)
	pass

# The ring's arc and the Trait's copies are in the cast as they are in the words.
func _check_modified_casts() -> void:
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -8.0), 2)
	pair.foes[0].global_position = Vector3(0.0, 0.0, -8.0)
	pair.foes[1].global_position = Vector3(4.0, 0.0, -8.0)
	await _frames(2)
	_cast([&"creation"])
	await _spent()
	var plain: int = _blows.size()
	_mage.wear(Item.of(load(LIGHTNING_RING) as Article))
	var plan: SpellPlan = _mage.plan_of(_spell([&"creation"]))
	_cast([&"creation"])
	await _spent()
	_expect(plain == 1 and _blows.size() == 2 and _blows[0][0] == pair.foes[0]
			and _blows[1][0] == pair.foes[1]
			and _blows[1][1] == maxi(roundi(float(plan.blow(1.0)) * ARCING.arc_share), 1),
			"with the lightning ring a bolt arcs from the foe it strikes to the one beside "
			+ "it, for half: %d then %d" % [_blows[0][1] if _blows.size() > 0 else 0,
			_blows[1][1] if _blows.size() > 1 else 0])
	_mage.strip(_mage.rings.back())
	for node: SkillNode in SkillTree.tree().nodes.values():
		if node.skill != null and node.skill.spell_modifier == ECHOES:
			_mage.taken.append(node.key)
	var echoed: Array[SpellBody] = _cast([&"creation"])
	var lesser: float = echoed[1].lesser if echoed.size() > 1 else 0.0
	await _spent()
	var other: Array[SpellBody] = _cast([&"calamity"])
	await _spent()
	_expect(echoed.size() == 3 and is_equal_approx(lesser, ECHOES.copy_share)
			and other.size() == 1,
			"with the Creation Trait a spell begun with Creation is cast with two lesser "
			+ "copies, and another is not: %d bodies, then %d" % [echoed.size(), other.size()])
	_mage.taken.clear()
	pair.queue_free()
	await _frames(2)
	pass

# The four slots: a press casts, on the move; a slot on cooldown refuses; an empty one too.
func _check_casting() -> void:
	var book: SpellBook = _hero.spell_book
	var spell: Spell = _spell([&"creation", &"calamity"])
	book.learn(_mage, [spell, null, null, null])
	book.rest_all()
	var plan: SpellPlan = book.plan_at(0)
	var first: Array[SpellBody] = book.loose(0, _hero)
	var second: Array[SpellBody] = book.loose(0, _hero)
	_expect(first.size() == 1 and second.is_empty() and not book.rested(0)
			and is_equal_approx(book.cooldown_left(0), plan.cooldown)
			and is_equal_approx(book.cooldown_share(0), 1.0) and book.loose(1, _hero).is_empty(),
			"a cast starts its slot's cooldown (%.2f s), and a slot on cooldown or empty "
			% plan.cooldown + "casts nothing")
	await _frames(60)
	_expect(book.cooldown_left(0) < plan.cooldown - 0.8 and book.cooldown_share(0) < 1.0,
			"the cooldown runs down: %.2f s left" % book.cooldown_left(0))
	await _spent()
	book.rest_all()
	var binds: bool = true
	for action: StringName in MotionInput.SPELLS:
		binds = binds and InputMap.has_action(action) and InputMap.action_get_events(
				action).size() == 2
	var walks: bool = false
	for action: StringName in [&"move_up", &"move_down", &"move_left", &"move_right"]:
		for event: InputEvent in InputMap.action_get_events(action):
			walks = walks or event is InputEventJoypadButton
	_expect(binds and not walks,
			"the four spells are on the D-pad and on 1 to 4, and the D-pad walks no more")
	Input.action_press(&"move_up")
	await _frames(30)
	Input.action_press(&"spell_down")
	await _frames(2)
	Input.action_release(&"spell_down")
	var casting: bool = false
	var pace: float = 0.0
	for tick: int in range(20):
		if _hero.actions.current_state is ActionCast:
			casting = true
			pace = maxf(pace, Walker.flat(_hero.velocity).length())
		await get_tree().physics_frame
	var loosed: int = get_tree().get_nodes_in_group(SpellBody.GROUP).size()
	Input.action_release(&"move_up")
	await _spent()
	_expect(casting and pace > 2.0 and loosed >= 1 and not book.rested(0),
			"a press of the Down spell casts it while the leader walks on: %.1f m/s, %d out"
			% [pace, loosed])
	pass

# -------------------------------------------------------------------------------------------------

# An Offensive spell of the steps given.
func _spell(steps: Array[StringName]) -> Spell:
	return Spell.of(Spell.Nature.OFFENSIVE, steps)

# Casts a spell of the steps given from the leader's first slot, rested, the leader facing
# down the yard; the blows it lands are counted from here.
func _cast(steps: Array[StringName]) -> Array[SpellBody]:
	_blows.clear()
	_hero.heading = Vector3.FORWARD
	_hero.spell_book.learn(_mage, [_spell(steps), null, null, null])
	_hero.spell_book.rest_all()
	return _hero.spell_book.loose(0, _hero)

# Waits until no spell is left out in the yard, a few frames more for its last blow; whether
# they were all gone in time.
func _spent() -> bool:
	var waited: int = 0
	while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty() and waited < 900:
		await get_tree().physics_frame
		waited += 1
	await _frames(3)
	return waited < 900

# Stands a band of so many sturdy foes at a place, hittable and stock-still (neither the band
# nor its foes think or move of themselves), and counts every blow they take: who, how much,
# and whether it breaks a wind-up.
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
	await _frames(4)
	band.set_physics_process(false)
	for foe: Foe in band.foes:
		foe.set_hittable(true)
		foe.set_physics_process(false)
		foe.whole = STURDY
		foe.life = STURDY
		foe.struck.connect(func(struck: Foe, hit: HitBox) -> void:
				_blows.append([struck, hit.damage, hit.breaks]))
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
