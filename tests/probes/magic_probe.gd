extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ORDER: Array[StringName] = [&"creation", &"calamity", &"regression", &"perpetuity",
		&"change", &"equilibrium", &"revocation", &"domination", &"divergence", &"convergence"]
const SHAPES: Array[StringName] = [&"bolt", &"beam", &"wave", &"circle", &"glyph"]
const LOOKS: SpellLookSet = preload("res://world/magic/looks/set.tres")
const ARCING: SpellModifier = preload("res://magic/modifiers/arcing.tres")
const ECHOES: SpellModifier = preload("res://magic/modifiers/echoes.tres")
const FORK: SpellModifier = preload("res://magic/modifiers/fork.tres")
const TRANSMUTE: SpellModifier = preload("res://magic/modifiers/transmute.tres")
const SEED: SpellModifier = preload("res://magic/modifiers/seed.tres")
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

# Checks the spells' core: what a spell is (a base and its steps), that compiling one is pure
# and that every step changes the spell as it stands, so that steps blend and their order
# matters; what modifiers and attributes do to the plan; and that what is cast is what was
# compiled.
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
	await _check_shapes()
	await _check_steps()
	await _check_building()
	await _check_beams()
	await _check_elements()
	await _check_modified_casts()
	await _check_casting()
	await _check_held()
	print("MAGIC done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The ten Principia are listed in the order given; a spell is a name, a shape and up to ten of
# them, none twice, kept by a save as all of that.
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
	var spell: Spell = _spell([&"creation"])
	var taken: Array[bool] = [spell.take(&"revocation", 2), spell.take(&"regression", 2),
			spell.take(&"creation"), spell.take(&"regression")]
	_expect(taken == [true, false, false, true] and spell.steps.size() == 3 and spell.sound(),
			"a spell takes a Principium only while a step is open for it, and none twice: %s"
			% [spell.steps])
	var moved: Spell = spell.copied()
	var goes: Array[bool] = [moved.move_step(0, true), moved.move_step(2, true),
			moved.move_step(0, false)]
	_expect(goes == [true, false, false] and moved.steps == [&"revocation", &"creation",
			&"regression"] and not moved.same_as(spell),
			"a step is moved one earlier or later, never off the spell's ends, and the spell "
			+ "is then another: %s" % [moved.steps])
	var whole: Spell = _spell(ORDER)
	var widest: SpellPlan = SpellCompiler.compile(whole, [], 2, 2)
	_expect(Spell.STEPS_MOST == 10 and Spell.STEPS_FIRST == 2 and whole.sound()
			and not whole.can_take(&"creation") and widest.sound
			and widest.describe().size() == 11,
			"a spell of all ten Principia is sound and compiles, a line for its shape and one "
			+ "a step: %.1f s" % widest.cooldown)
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
	var bare: Spell = _spell([], &"circle")
	var shapeless: Spell = _spell([&"creation"], &"nothing")
	var twice: Spell = _spell([&"calamity", &"calamity"])
	var unknown: Spell = _spell([&"nothing"])
	var unwritten: Spell = Spell.of(Spell.Nature.SUMMON, [&"creation"])
	_expect(bare.sound() and SpellCompiler.compile(bare, [], 1, 1).root != null
			and not shapeless.sound() and not twice.sound() and not unknown.sound()
			and not unwritten.sound() and StepRule.written(Spell.Nature.OFFENSIVE)
			and not StepRule.written(Spell.Nature.SUMMON)
			and not SpellCompiler.compile(twice, [], 1, 1).sound
			and SpellCompiler.compile(twice, [], 1, 1).root == null,
			"a spell of no step is its shape alone and can be cast; one of no shape, a step "
			+ "twice, an unknown step or a nature not written yet is not sound, and compiles "
			+ "to nothing")
	var every: bool = true
	for key: StringName in ORDER:
		var rule: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, key)
		every = every and rule != null and rule.principium == key \
				and not rule.line.is_empty() and rule.weight > 0.0
	var shaped: bool = SpellShape.ORDER == SHAPES and SpellShape.listed().size() == SHAPES.size()
	for cast_as: SpellShape in SpellShape.listed():
		shaped = shaped and not cast_as.line.is_empty() and not cast_as.display_name.is_empty() \
				and LOOKS.find(cast_as.look) != null and cast_as.weight > 0.0
	_expect(every and shaped, "every Principium has an Offensive rule with its line, and "
			+ "every shape its line and a look in the set")
	var named: Spell = _spell([&"divergence"], &"circle")
	named.title = "Ring of Three"
	named.element = &"fire"
	var kept: Spell = Spell.unpacked(JSON.parse_string(JSON.stringify(named.packed())))
	var old: Spell = Spell.unpacked({"nature": "offensive", "steps": ["calamity", "creation"]})
	var odd: Spell = _spell([])
	odd.element = &"nothing"
	_expect(not odd.sound(), "a spell of an element there is not is not sound")
	_expect(kept != null and kept.same_as(named) and kept.title == "Ring of Three"
			and kept.shape == &"circle" and kept.element == &"fire"
			and old != null and old.shape == &"circle" and old.steps.size() == 2
			and Spell.unpacked({"nature": "offensive", "steps": ["calamity", "calamity"]}) == null
			and Spell.unpacked("nothing") == null,
			"a spell comes back from a save with its name, its shape and its element; one "
			+ "saved before spells had a shape is given the one its first step made; one that "
			+ "is not sound comes back as none")
	var book: SaveData = SaveData.new()
	var page: int = book.write_spell(named)
	_expect(page == 0 and book.spells[0].title == "Ring of Three"
			and book.spells[0] != named and book.write_spell(named.copied()) == 0,
			"the Grimoire keeps a copy of a spell written in it, name and all, and finds the "
			+ "same recipe again rather than write it twice")
	pass

# Compiling is pure, changes the spell as it stands step by step, and prices it by its parts.
func _check_compiling() -> void:
	var example: Spell = _spell([&"creation", &"revocation", &"regression"])
	var once: SpellPlan = SpellCompiler.compile(example, [], 2, 2)
	var again: SpellPlan = SpellCompiler.compile(example, [], 2, 2)
	_expect(once.sound and once.describe() == again.describe()
			and is_equal_approx(once.cooldown, again.cooldown) and once.damage == again.damage
			and once.signature() == again.signature() and once.describe().size() == 4,
			"the same spell, modifiers and scores compile to the same plan: %s"
			% " ".join(once.describe()))
	var three: SpellPlan = SpellCompiler.compile(_spell([&"divergence"], &"circle"), [], 2, 2)
	_expect(three.root.shape.key == &"circle" and three.root.count == 3
			and three.parts().size() == 1,
			"his example: a circle with Divergence is three circles and nothing beside them, "
			+ "never a shot: %d of %s, %d parts" % [three.root.count, three.root.shape.key,
			three.parts().size()])
	var split_first: SpellPlan = SpellCompiler.compile(_spell([&"divergence", &"calamity"],
			&"circle"), [], 2, 2)
	var burst_first: SpellPlan = SpellCompiler.compile(_spell([&"calamity", &"divergence"],
			&"circle"), [], 2, 2)
	_expect(split_first.root.count == 3 and split_first.root.after.size() == 1
			and split_first.root.after[0].count == 1 and burst_first.root.count == 1
			and burst_first.root.after.size() == 1 and burst_first.root.after[0].count == 3
			and split_first.signature() != burst_first.signature()
			and is_equal_approx(split_first.cooldown, burst_first.cooldown),
			"order is meaning: Divergence then Calamity is three circles that each burst, "
			+ "Calamity then Divergence one circle whose burst is three, at the same price")
	var echo_first: SpellPlan = SpellCompiler.compile(_spell([&"creation", &"divergence"]), [],
			2, 2)
	var echo_last: SpellPlan = SpellCompiler.compile(_spell([&"divergence", &"creation"]), [],
			2, 2)
	var bursts_both: SpellPlan = SpellCompiler.compile(_spell([&"creation", &"calamity"]), [],
			2, 2)
	var bursts_twice: SpellPlan = SpellCompiler.compile(_spell([&"calamity", &"creation"]), [],
			2, 2)
	_expect(echo_first.root.count == 3 and echo_first.root.again == 1
			and echo_last.root.count == 3 and echo_last.root.again == 1
			and bursts_both.root.again == 1 and bursts_both.root.after[0].again == 0
			and bursts_twice.root.again == 0 and bursts_twice.root.after[0].again == 1,
			"Creation makes again the spell as it ends up, every step after it changing both "
			+ "makings (Roberto: everything builds on what is there): three bolts made again "
			+ "either way round Divergence; with Calamity after it both burst, before it the "
			+ "burst breaks out twice")
	var lens: SpellPlan = SpellCompiler.compile(_spell([&"divergence", &"convergence"],
			&"beam"), [], 2, 2)
	var several: SpellPart = lens.root
	var one: SpellPart = several.joins
	var beam: SpellShape = SpellShape.find(&"beam")
	_expect(several.count == 3 and one != null and one.count == 1 and one.size > several.size
			and is_equal_approx(one.share, several.share * 3.0)
			and is_equal_approx(one.ahead, beam.reach * beam.meet) and one.draw > 0.0
			and several.draw <= 0.0 and lens.parts().size() == 2,
			"his example: Divergence then Convergence rejoins three beams as one larger beam, "
			+ "the three's blow together, which begins where they meet and draws foes in")
	var joined_burst: SpellPlan = SpellCompiler.compile(_spell([&"divergence", &"convergence",
			&"calamity"], &"beam"), [], 2, 2)
	var spread_burst: SpellPlan = SpellCompiler.compile(_spell([&"divergence", &"calamity",
			&"convergence"]), [], 2, 2)
	_expect(joined_burst.root.after.is_empty() and joined_burst.root.joins.after.size() == 1
			and spread_burst.root.count == 3 and spread_burst.root.after[0].count == 1
			and spread_burst.many_of(spread_burst.root.after[0]) == 3
			and spread_burst.root.after[0].joins != null,
			"and what comes after builds on the one they became: Calamity after Convergence is "
			+ "the larger beam's; and three bolts that each burst are several bursts, which "
			+ "Convergence joins into one")
	var blends: PackedStringArray = []
	for cast_as: StringName in SHAPES:
		var plain: SpellPlan = SpellCompiler.compile(_spell([], cast_as), [], 2, 2)
		for key: StringName in ORDER:
			var plan: SpellPlan = SpellCompiler.compile(_spell([key], cast_as), [], 2, 2)
			if not plan.sound or plan.root.shape.key != cast_as \
					or plan.signature() == plain.signature():
				blends.append("%s+%s" % [cast_as, key])
	_expect(blends.is_empty(), "every Principium changes every shape and leaves it that "
			+ "shape: none unchanged %s" % [blends])
	var creation: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, &"creation")
	var revocation: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, &"revocation")
	var regression: StepRule = StepRule.find(Spell.Nature.OFFENSIVE, &"regression")
	var bolt: SpellShape = SpellShape.find(&"bolt")
	var alone: SpellPlan = SpellCompiler.compile(_spell([]), [], 2, 2)
	var long: SpellPlan = SpellCompiler.compile(_spell([&"creation", &"revocation",
			&"regression", &"calamity"]), [], 2, 2)
	var whole: float = SpellCompiler.BASE_COOLDOWN + bolt.weight + creation.weight \
			+ revocation.weight + regression.weight
	_expect(is_equal_approx(once.cooldown, whole * (1.0 - SpellCompiler.haste(2)))
			and alone.cooldown < once.cooldown and once.cooldown < long.cooldown
			and once.lines == PackedStringArray([bolt.line, creation.line, revocation.line,
			regression.line]),
			"the cooldown is a base and what the shape and each step weigh: %.2f s for the "
			% alone.cooldown + "bolt alone, %.2f for three steps, %.2f for four"
			% [once.cooldown, long.cooldown])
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

# A ring's and a skill's modifiers shape the plan, each where it applies, a step's rule reads
# what they give, and a Character carries them into the plan of what they cast.
func _check_modifiers() -> void:
	var example: Spell = _spell([&"creation", &"revocation", &"regression"])
	var other: Spell = _spell([&"calamity", &"creation"])
	var plain: SpellPlan = SpellCompiler.compile(example, [], 2, 2)
	var both: SpellPlan = SpellCompiler.compile(example, [ARCING, ECHOES], 2, 2)
	_expect(plain.arcs == 0 and plain.copies == 0 and both.arcs == ARCING.arcs
			and both.copies == ECHOES.copies and both.notes == PackedStringArray([ARCING.line,
			ECHOES.line]) and both.describe().size() == plain.describe().size() + 2
			and is_equal_approx(both.cooldown, plain.cooldown + (ARCING.weight + ECHOES.weight)
			* (1.0 - SpellCompiler.haste(2))),
			"the lightning ring's arc and the Creation skill's copies are in the plan and in "
			+ "its words, and each weighs on the cooldown: %s" % " ".join(both.notes))
	var begun: SpellPlan = SpellCompiler.compile(other, [ARCING, ECHOES], 2, 2)
	_expect(begun.arcs == ARCING.arcs and begun.copies == 0
			and begun.notes == PackedStringArray([ARCING.line]),
			"a modifier kept to spells begun with a Principium leaves the others alone")
	var forked: SpellPlan = SpellCompiler.compile(_spell([&"divergence", &"calamity"]),
			[FORK, TRANSMUTE, SEED], 2, 2)
	var through: bool = true
	for part: SpellPart in forked.parts():
		through = through and part.pierces
	_expect(forked.root.count == 4 and through and forked.root.linger <= 0.0
			and forked.root.after[0].linger > 0.0,
			"a step's rule reads what the modifiers give (a split of one part more: %d), what "
			% forked.root.count + "is every part's is laid on every part (passing through), "
			+ "and what is the spell's end's on the part it came to last (staying)")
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
			+ "the ring and the skill")
	pass

# His example, cast in a yard: a circle round the caster, and with Divergence three circles
# standing round them at its radius, with no shot anywhere.
func _check_example() -> void:
	var band: EnemyGroup = await _band(Vector3(0.0, 0.0, -3.0), 2)
	band.foes[0].global_position = Vector3(-3.0, 0.0, 0.0)
	band.foes[1].global_position = Vector3(3.0, 0.0, 0.0)
	await _frames(2)
	var plan: SpellPlan = _mage.plan_of(_spell([], &"circle"))
	var one: Array[SpellBody] = _cast([], &"circle")
	var stood: float = Walker.flat(one[0].global_position).length() if not one.is_empty() \
			else -1.0
	await _spent()
	_expect(one.size() == 1 and stood < 0.1 and _blows.size() == 2
			and _blows[0][0] != _blows[1][0] and _blows[0][1] == plan.blow(0.8),
			"a circle stands on its caster and strikes a foe either side of them: %d struck "
			% _blows.size() + "for %d" % plan.blow(0.8))
	band.foes[0].global_position = Vector3(0.0, 0.0, -4.0)
	band.foes[1].global_position = Vector3(60.0, 0.0, 0.0)
	await _frames(2)
	var three: Array[SpellBody] = _cast([&"divergence"], &"circle")
	var radius: float = SpellShape.find(&"circle").radius
	var round_them: bool = three.size() == 3
	var apart: float = INF
	for index: int in range(three.size()):
		round_them = round_them and three[index].part.shape.key == &"circle" \
				and absf(Walker.flat(three[index].global_position).length() - radius) < 0.1
		for other: int in range(index):
			apart = minf(apart, three[index].global_position.distance_to(
					three[other].global_position))
	var ahead: bool = three.size() == 3 and three[0].global_position.z < -radius + 0.1
	await _frames(6)
	var forms: PackedStringArray = []
	for node: Node in get_tree().get_nodes_in_group(SpellBody.GROUP):
		forms.append(String((node as SpellBody).form))
	await _spent()
	_expect(round_them and ahead and apart > radius and not forms.has("bolt")
			and forms.count("field") == 3 and _blows.size() == 1
			and _blows[0][1] == plan.blow(0.4),
			"with Divergence three circles stand round the caster at its radius, the first "
			+ "ahead, and nothing is shot: forms %s, %.1f m apart, %d struck" % [forms, apart,
			_blows.size()])
	band.queue_free()
	await _frames(2)
	pass

# Every Principium does something to every shape: each of the fifty, cast at a foe three
# metres ahead, strikes it and is gone again.
func _check_every_step() -> void:
	var band: EnemyGroup = await _band(Vector3(0.0, 0.0, -3.0), 1)
	var dead: PackedStringArray = []
	var stuck: PackedStringArray = []
	for cast_as: StringName in SHAPES:
		for key: StringName in ORDER:
			var made: Array[SpellBody] = _cast([key], cast_as)
			var gone: bool = await _spent()
			if made.is_empty() or _blows.is_empty():
				dead.append("%s+%s" % [cast_as, key])
			if not gone:
				stuck.append("%s+%s" % [cast_as, key])
	_expect(dead.is_empty() and stuck.is_empty(),
			"all ten Principia on all five shapes strike a foe ahead and end: none dead %s, "
			% [dead] + "none left over %s" % [stuck])
	band.queue_free()
	await _frames(2)
	pass

# What each shape is by itself, measured on the foes it meets.
func _check_shapes() -> void:
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -4.0), 2)
	pair.foes[0].global_position = Vector3(0.0, 0.0, -4.0)
	pair.foes[1].global_position = Vector3(0.0, 0.0, -8.0)
	await _frames(2)
	var plan: SpellPlan = _mage.plan_of(_spell([]))
	_cast([])
	await _spent()
	_expect(_blows.size() == 1 and _blows[0][0] == pair.foes[0] and _blows[0][1] == plan.blow(1.0),
			"a bolt flies from the hand and stops at the first foe it strikes: %d struck"
			% _blows.size())
	_cast([], &"wave")
	await _spent()
	_expect(_blows.size() == 2 and _blows[0][0] != _blows[1][0],
			"a wave passes through a foe to the one behind it: %d struck" % _blows.size())
	_cast([], &"beam")
	await _spent()
	var near: int = 0
	var far: int = 0
	for blow: Array in _blows:
		near += 1 if blow[0] == pair.foes[0] else 0
		far += 1 if blow[0] == pair.foes[1] else 0
	_expect(near >= 3 and far >= 3 and _blows[0][1] == plan.blow(0.25),
			"a beam strikes on along its length: %d blows on the near foe, %d on the far"
			% [near, far])
	var wall: StaticBody3D = _block(Vector3(0.0, 1.0, -6.0), Vector3(4.0, 3.0, 0.5),
			PhysicsLayers.WORLD)
	await _frames(2)
	_cast([], &"beam")
	await _spent()
	var past: int = 0
	for blow: Array in _blows:
		past += 1 if blow[0] == pair.foes[1] else 0
	_expect(past == 0 and not _blows.is_empty(),
			"and stops at a wall: %d blows past it" % past)
	wall.queue_free()
	pair.foes[0].global_position = Vector3(0.0, 0.0, -6.0)
	pair.foes[1].global_position = Vector3(60.0, 0.0, 0.0)
	await _frames(2)
	var marks: Array[SpellBody] = _cast([], &"glyph")
	var set_on: float = Walker.flat(marks[0].global_position
			- pair.foes[0].global_position).length() if not marks.is_empty() else -1.0
	await _frames(6)
	var waiting: int = _blows.size()
	await _spent()
	_expect(set_on < 0.1 and waiting == 0 and _blows.size() == 1,
			"a glyph is set on the foe aimed at and strikes a moment later: %.1f m off, %d "
			% [set_on, waiting] + "struck at once, %d after" % _blows.size())
	var row: Array[SpellBody] = _cast([&"divergence"], &"glyph")
	var across: bool = row.size() == 3
	for index: int in range(1, row.size()):
		across = across and absf(row[index].global_position.z - row[0].global_position.z) < 0.1 \
				and row[index].global_position.x > row[index - 1].global_position.x + 1.0
	await _spent()
	_expect(across, "with Divergence three glyphs lie in a row across the aim")
	pair.queue_free()
	await _frames(2)
	pass

# What the steps do to a shape, each measured on the foes it meets, and what their order does.
func _check_steps() -> void:
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -3.0), 2)
	pair.foes[0].global_position = Vector3(-3.0, 0.0, 0.0)
	pair.foes[1].global_position = Vector3(3.0, 0.0, 0.0)
	await _frames(2)
	var plan: SpellPlan = _mage.plan_of(_spell([]))
	_cast([&"equilibrium"], &"circle")
	await _spent()
	var shared: int = _blows[0][1] if not _blows.is_empty() else 0
	pair.foes[1].global_position = Vector3(60.0, 0.0, 0.0)
	await _frames(2)
	_cast([&"equilibrium"], &"circle")
	await _spent()
	_expect(_blows.size() == 1 and shared == plan.blow(0.8) and _blows[0][1] == plan.blow(1.6),
			"Equilibrium shares a circle's blow evenly: %d each between two, %d on one alone"
			% [shared, _blows[0][1] if not _blows.is_empty() else 0])
	_cast([&"perpetuity"], &"circle")
	await _spent()
	_expect(_blows.size() >= 4, "Perpetuity has a circle stay and strike on: %d blows"
			% _blows.size())
	_cast([&"regression"], &"circle")
	await _spent()
	_expect(_blows.size() == 2, "Regression has a circle strike again as it closes: %d blows"
			% _blows.size())
	pair.foes[0].global_position = Vector3(0.0, 0.0, -8.0)
	await _frames(2)
	_mage.life_lost = 10
	var back: Array[SpellBody] = _cast([&"regression"])
	var ends: Array[Vector3] = []
	if not back.is_empty():
		back[0].ended.connect(func(body: SpellBody) -> void: ends.append(body.global_position))
	await _spent()
	_expect(_blows.size() == 2 and _mage.life_lost < 10 and ends.size() == 1
			and Walker.flat(ends[0] - _hero.global_position).length() < 3.0,
			"and a bolt come back to its caster, striking going and coming and giving Life "
			+ "back: %d blows, %d lost after 10" % [_blows.size(), _mage.life_lost])
	pair.foes[0].global_position = Vector3(0.0, 0.0, -4.0)
	pair.foes[1].global_position = Vector3(0.0, 0.0, -8.0)
	await _frames(2)
	_cast([&"change"])
	await _spent()
	_expect(_blows.size() == 2, "Change has a bolt pass through to the foe behind: %d struck"
			% _blows.size())
	_cast([&"domination"])
	await _spent()
	var hard: int = _blows[0][1] if not _blows.is_empty() else 0
	_cast([&"revocation"])
	await _spent()
	_expect(hard == plan.blow(1.8) and _blows.size() == 1 and _blows[0][2]
			and _blows[0][1] == plan.blow(0.8),
			"Domination has a bolt strike hard (%d) and Revocation has it cut a wind-up short"
			% hard)
	var fan: Array[SpellBody] = _cast([&"divergence"])
	var ways: bool = fan.size() == 3
	for index: int in range(1, fan.size()):
		ways = ways and fan[index].way.angle_to(fan[index - 1].way) > 0.1
	await _spent()
	_expect(ways, "Divergence has three bolts fan out from the hand: %d" % fan.size())
	_cast([&"creation"])
	await _spent()
	_expect(_blows.size() == 2 and _blows[0][1] == plan.blow(1.0)
			and _blows[1][1] == plan.blow(0.7),
			"Creation has a second, lesser bolt follow the first: %s"
			% [_blows.map(func(blow: Array) -> int: return blow[1])])
	pair.foes[1].global_position = Vector3(3.0, 0.0, -4.0)
	await _frames(2)
	_cast([&"calamity"])
	await _spent()
	_expect(_blows.size() == 3 and _blows[1][1] == plan.blow(0.8) and _blows[2][1] == plan.blow(0.8),
			"Calamity has a bolt burst where it lands, on the foe beside the one it struck "
			+ "too: %s" % [_blows.map(func(blow: Array) -> int: return blow[1])])
	_cast([&"calamity", &"divergence"])
	var bursts: int = 0
	while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty():
		var now: int = 0
		for node: Node in get_tree().get_nodes_in_group(SpellBody.GROUP):
			now += 1 if (node as SpellBody).part.shape.key == &"burst" else 0
		bursts = maxi(bursts, now)
		await get_tree().physics_frame
	var fanned: Array[SpellBody] = _cast([&"divergence", &"calamity"])
	await _spent()
	_expect(bursts == 3 and fanned.size() == 3,
			"and order is what is cast: Calamity then Divergence is one bolt whose burst is "
			+ "three (%d), Divergence then Calamity three bolts (%d)" % [bursts, fanned.size()])
	pair.foes[0].global_position = Vector3(-2.5, 0.0, -6.0)
	pair.foes[1].global_position = Vector3(2.5, 0.0, -6.0)
	await _frames(2)
	_cast([&"convergence", &"perpetuity"], &"glyph")
	var waited: int = 0
	while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty() and waited < 900:
		for foe: Foe in pair.foes:
			foe.step(Vector3.ZERO, 1.0 / 60.0)
		await get_tree().physics_frame
		waited += 1
	var apart: float = pair.foes[0].global_position.distance_to(pair.foes[1].global_position)
	_expect(apart < 2.5, "Convergence has a glyph draw the foes together: %.1f m apart from 5"
			% apart)
	pair.queue_free()
	await _frames(2)
	pass

# What Convergence builds on, cast in the yard (Roberto, November 2026): three beams rejoin as
# one larger beam that begins where they meet and alone reaches past it, the two side ones laid
# bent; three bolts curve in and fly on as one, larger, which lands the three's blow together;
# three circles strike nothing themselves and slide together onto their caster, where the one
# they become strikes round them, larger.
func _check_building() -> void:
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -18.0), 2)
	pair.foes[0].global_position = Vector3(0.0, 0.0, -18.0)
	pair.foes[1].global_position = Vector3(60.0, 0.0, 0.0)
	await _frames(2)
	var lens: SpellPlan = _mage.plan_of(_spell([&"divergence", &"convergence"], &"beam"))
	_cast([&"divergence", &"convergence"], &"beam")
	await _frames(4)
	var several: int = 0
	var bent: int = 0
	var joined: SpellBody = null
	for node: Node in get_tree().get_nodes_in_group(SpellBody.GROUP):
		var body: SpellBody = node as SpellBody
		if body.part == lens.root.joins or body.part.signature() == lens.root.joins.signature():
			joined = body
		else:
			several += 1
			bent += 1 if body.leg == 1 else 0
	var hand: Vector3 = SpellBody.origin_of(_hero) * ShapeBeam.HAND
	var begins: float = Walker.flat(joined.global_position - hand).length() if joined != null \
			else -1.0
	var holding: bool = joined != null and joined.holds_caster()
	var beam: SpellShape = SpellShape.find(&"beam")
	await _spent()
	var only_joined: bool = not _blows.is_empty()
	for blow: Array in _blows:
		only_joined = only_joined and blow[0] == pair.foes[0] \
				and blow[1] == lens.blow(lens.root.joins.share)
	_expect(several == 5 and bent == 2 and holding
			and absf(begins - beam.reach * beam.meet) < 0.3 and only_joined,
			"three beams rejoin as one larger beam: %d bodies of the three, %d of them the "
			% [several, bent] + "bent legs, and the one they became held from %.1f m ahead, "
			% begins + "alone reaching the foe past where they met: %d blows of %s (%d each)"
			% [_blows.size(), str(_blows.map(func(blow: Array) -> int: return blow[1])),
			lens.blow(lens.root.joins.share)])
	var bolts: SpellPlan = _mage.plan_of(_spell([&"divergence", &"convergence"]))
	_cast([&"divergence", &"convergence"])
	var met: bool = false
	var largest: float = 0.0
	while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty():
		for node: Node in get_tree().get_nodes_in_group(SpellBody.GROUP):
			var body: SpellBody = node as SpellBody
			if body.part.count == 1 and body.part.size > bolts.root.size:
				met = true
				largest = maxf(largest, body.part.size)
		await get_tree().physics_frame
	await _frames(3)
	_expect(met and _blows.size() == 1 and _blows[0][0] == pair.foes[0]
			and _blows[0][1] == bolts.blow(bolts.root.joins.share),
			"three bolts curve in and fly on as one, %.2f as large, landing the three's blow "
			% largest + "together: %s" % [_blows.map(func(blow: Array) -> int: return blow[1])])
	pair.foes[0].global_position = Vector3(-3.0, 0.0, 0.0)
	pair.foes[1].global_position = Vector3(3.0, 0.0, 0.0)
	await _frames(2)
	var rings: SpellPlan = _mage.plan_of(_spell([&"divergence", &"convergence"], &"circle"))
	_cast([&"divergence", &"convergence"], &"circle")
	await _frames(6)
	var early: int = _blows.size()
	await _spent()
	_expect(early == 0 and _blows.size() == 2 and _blows[0][0] != _blows[1][0]
			and _blows[0][1] == rings.blow(rings.root.joins.share),
			"three circles strike nothing themselves, close on their caster and strike round "
			+ "them as one, larger: %d blows at first, then %d" % [early, _blows.size()])
	pair.queue_free()
	await _frames(2)
	pass

# What the other steps build on a beam (Roberto, November 2026: everything builds on what is
# there): it bursts at its tip; it stays where it was laid, let go of by the hand, once its time
# is over, whichever way its caster turns; it is drawn back into the hand, shorter and shorter;
# and its shared blow is divided among the foes along it.
func _check_beams() -> void:
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -4.0), 2)
	pair.foes[0].global_position = Vector3(60.0, 0.0, 0.0)
	pair.foes[1].global_position = Vector3(-60.0, 0.0, 0.0)
	await _frames(2)
	_cast([&"calamity"], &"beam")
	var tip: float = -1.0
	while not get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty():
		for node: Node in get_tree().get_nodes_in_group(SpellBody.GROUP):
			var body: SpellBody = node as SpellBody
			if body.part.shape.key == &"burst":
				tip = maxf(tip, Walker.flat(body.global_position - _hero.global_position).length())
		await get_tree().physics_frame
	await _frames(3)
	var beam: SpellShape = SpellShape.find(&"beam")
	_expect(tip > beam.reach * 0.9, "Calamity bursts a beam at its tip, %.1f m out" % tip)
	var stays: Array[SpellBody] = _cast([&"perpetuity"], &"beam")
	var laid: SpellBody = stays[0] if not stays.is_empty() else null
	var waited: int = 0
	while is_instance_valid(laid) and laid.stage != SpellBody.Stage.LINGERING and waited < 600:
		await get_tree().physics_frame
		waited += 1
	var where: Transform3D = laid.global_transform if is_instance_valid(laid) \
			else Transform3D.IDENTITY
	_hero.face(Vector3.RIGHT)
	await _frames(10)
	var kept: bool = is_instance_valid(laid) and laid.form == &"beam" \
			and not laid.holds_caster() and laid.global_transform.is_equal_approx(where)
	_hero.face(Vector3.FORWARD)
	await _spent()
	_expect(kept, "Perpetuity has a beam stay where it was laid, itself, let go of by the hand, "
			+ "when its caster turns away")
	var drawn: Array[SpellBody] = _cast([&"regression"], &"beam")
	var back: SpellBody = drawn[0] if not drawn.is_empty() else null
	var lengths: PackedFloat32Array = PackedFloat32Array()
	while is_instance_valid(back):
		if back.stage == SpellBody.Stage.RETURNING:
			lengths.append(back.flown)
		await get_tree().physics_frame
	await _frames(3)
	var shrinking: bool = lengths.size() > 4
	for index: int in range(1, lengths.size()):
		shrinking = shrinking and lengths[index] <= lengths[index - 1] + 0.01
	_expect(shrinking and lengths[lengths.size() - 1] < 2.0,
			"Regression draws a beam back into the hand, shorter every tick: from %.1f m to %.1f"
			% [lengths[0] if not lengths.is_empty() else 0.0,
			lengths[lengths.size() - 1] if not lengths.is_empty() else 0.0])
	pair.foes[0].global_position = Vector3(0.0, 0.0, -4.0)
	pair.foes[1].global_position = Vector3(0.0, 0.0, -8.0)
	await _frames(2)
	var even: SpellPlan = _mage.plan_of(_spell([&"equilibrium"], &"beam"))
	_cast([&"equilibrium"], &"beam")
	await _spent()
	var shared: int = _blows[0][1] if not _blows.is_empty() else 0
	pair.foes[1].global_position = Vector3(60.0, 0.0, 0.0)
	await _frames(2)
	_cast([&"equilibrium"], &"beam")
	await _spent()
	var alone: int = _blows[0][1] if not _blows.is_empty() else 0
	_expect(shared == even.blow(even.root.share * 0.5) and alone == even.blow(even.root.share),
			"Equilibrium divides a beam's blow among the foes along it: %d each of two, %d on "
			% [shared, alone] + "one alone")
	pair.queue_free()
	await _frames(2)
	pass

# Every element is in the plan, its words and its price, and does what it says to a foe it
# strikes: a bolt of each cast at a foe eight metres off, another standing beside that one.
func _check_elements() -> void:
	var bare: SpellPlan = SpellCompiler.compile(_spell([]), [], 2, 2)
	var mute: PackedStringArray = []
	for made_of: SpellElement in SpellElement.listed():
		if made_of.plain():
			continue
		var spell: Spell = _spell([])
		spell.element = made_of.key
		var plan: SpellPlan = SpellCompiler.compile(spell, [], 2, 2)
		if plan.element != made_of or plan.lines.size() != bare.lines.size() + 1 \
				or not plan.lines.has(made_of.line) or plan.cooldown <= bare.cooldown:
			mute.append(String(made_of.key))
	_expect(mute.is_empty(), "every element is in the plan of a spell made of it, says what "
			+ "it does and weighs on the cooldown: none mute %s" % [mute])
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -8.0), 2)
	var foe: Foe = pair.foes[0]
	pair.foes[1].global_position = Vector3(4.0, 0.0, -8.0)
	await _frames(2)
	var blow: int = _mage.plan_of(_spell([])).blow(1.0)
	await _cast_of(&"fire")
	var before: int = foe.life
	var beat: int = foe.status.advance(1.0)
	foe.wear(beat)
	_expect(foe.status.bears(&"burning") and beat == maxi(roundi(float(blow) * 0.15), 1)
			and foe.life == before - beat,
			"Fire leaves what it strikes burning: %d a beat off a blow of %d" % [beat, blow])
	foe.status.clear()
	await _cast_of(&"poison")
	_expect(foe.status.bears(&"poisoned") and foe.status.left_of(&"poisoned") > 6.0,
			"Poison leaves it poisoned for long: %.1f s" % foe.status.left_of(&"poisoned"))
	foe.status.clear()
	await _cast_of(&"water")
	var slowed: float = foe.status.speed_scale()
	foe.status.clear()
	await _cast_of(&"bramble")
	_expect(is_equal_approx(slowed, 0.5) and is_zero_approx(foe.status.speed_scale()),
			"Water slows it to half its pace and Bramble roots it: %.1f and %.1f"
			% [slowed, foe.status.speed_scale()])
	foe.status.clear()
	await _cast_of(&"dark")
	var first: int = _blows[0][1] if not _blows.is_empty() else 0
	var then: int = foe.life
	await _cast_of(&"dark")
	_expect(foe.status.bears(&"cursed") and first == blow
			and then - foe.life == roundi(float(blow) * 1.25),
			"Dark curses it, and it takes more from the next blow: %d, then %d"
			% [first, then - foe.life])
	foe.status.clear()
	foe.velocity = Vector3.ZERO
	await _cast_of(&"air")
	_expect(Walker.flat(foe.velocity).length() > 6.0 and foe.velocity.z < 0.0,
			"Air throws it back from the caster: %.1f m/s" % Walker.flat(foe.velocity).length())
	foe.velocity = Vector3.ZERO
	await _cast_of(&"earth")
	_expect(_blows.size() == 1 and _blows[0][2], "Earth staggers it through a wind-up")
	await _cast_of(&"bolt")
	_expect(_blows.size() == 2 and _blows[1][0] == pair.foes[1],
			"Bolt arcs from it to the foe beside it: %d struck" % _blows.size())
	_mage.life_lost = 10
	await _cast_of(&"blood")
	_expect(_mage.life_lost < 10, "Blood gives Life back for what it takes: %d lost after 10"
			% _mage.life_lost)
	_mage.rest()
	var dazzling: Spell = _spell([])
	dazzling.element = &"light"
	_expect(_mage.plan_of(dazzling).silence > 0.0 and _mage.plan_of(_spell([])).silence == 0.0,
			"Light holds back the blows of what it strikes: %.1f s"
			% _mage.plan_of(dazzling).silence)
	pair.queue_free()
	await _frames(2)
	pass

# The ring's arc and the skill's copies are in the cast as they are in the words.
func _check_modified_casts() -> void:
	var pair: EnemyGroup = await _band(Vector3(0.0, 0.0, -8.0), 2)
	pair.foes[0].global_position = Vector3(0.0, 0.0, -8.0)
	pair.foes[1].global_position = Vector3(4.0, 0.0, -8.0)
	await _frames(2)
	_cast([])
	await _spent()
	var plain: int = _blows.size()
	_mage.wear(Item.of(load(LIGHTNING_RING) as Article))
	var plan: SpellPlan = _mage.plan_of(_spell([]))
	_cast([])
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
	var copies: int = 0
	for body: SpellBody in echoed:
		copies += 1 if is_equal_approx(body.lesser, ECHOES.copy_share) \
				and body.part == echoed[0].part else 0
	await _spent()
	var other: Array[SpellBody] = _cast([&"calamity"])
	await _spent()
	_expect(copies == ECHOES.copies and other.size() == 1,
			"with the Creation skill a spell begun with Creation is cast with two lesser "
			+ "copies beside it, and another is not: %d copies, then %d body" % [copies,
			other.size()])
	_mage.taken.clear()
	pair.queue_free()
	await _frames(2)
	pass

# The four slots: a press casts, on the move; a slot on cooldown refuses; an empty one too.
func _check_casting() -> void:
	var book: SpellBook = _hero.spell_book
	var spell: Spell = _spell([&"calamity"])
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
	var keyed: Dictionary[StringName, Array] = {}
	for action: StringName in MotionInput.SPELLS:
		keyed[action] = [0, -1]
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventKey:
				keyed[action][0] = (event as InputEventKey).physical_keycode
			elif event is InputEventJoypadButton:
				keyed[action][1] = (event as InputEventJoypadButton).button_index
	_expect(binds and not walks and keyed == {&"spell_down": [KEY_4, JOY_BUTTON_DPAD_DOWN],
			&"spell_up": [KEY_2, JOY_BUTTON_DPAD_UP],
			&"spell_right": [KEY_3, JOY_BUTTON_DPAD_RIGHT],
			&"spell_left": [KEY_1, JOY_BUTTON_DPAD_LEFT]},
			"the four spells are on the D-pad and on 1 to 4 as the pad lays them (1 Left, "
			+ "2 Up, 3 Right, 4 Down), and the D-pad walks no more")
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

# A beam is held (Roberto, November 2026): casting one roots its caster in a casting pose until
# it goes out, a walk asked for going nowhere and a jump pressed waiting, and turns them toward
# where the camera looks by no more than the beam's turn a second; once it is out they walk
# again, and a blow that reels them puts it out.
func _check_held() -> void:
	var book: SpellBook = _hero.spell_book
	book.learn(_mage, [_spell([], &"beam"), null, null, null])
	book.rest_all()
	_hero.face(Vector3.FORWARD)
	await _frames(2)
	Input.action_press(&"spell_down")
	await _frames(2)
	Input.action_release(&"spell_down")
	var cast: ActionCast = _hero.actions.find(&"Cast") as ActionCast
	var waited: int = 0
	while not (_hero.actions.current_state == cast and cast.holding()) and waited < 60:
		await get_tree().physics_frame
		waited += 1
	var began: int = Engine.get_physics_frames()
	var eye: Camera3D = Camera3D.new()
	_yard.add_child(eye)
	eye.global_transform = Transform3D(Basis.looking_at(Vector3.RIGHT),
			_hero.global_position + Vector3.UP * 2.0)
	eye.make_current()
	Input.action_press(&"move_up")
	_hero.press(MotionInput.JUMP)
	var from: Vector3 = _hero.global_position
	var first: float = atan2(-_hero.heading.x, -_hero.heading.z)
	var last: float = first
	var steepest: float = 0.0
	var rooted: bool = true
	for tick: int in range(60):
		await get_tree().physics_frame
		var now: float = atan2(-_hero.heading.x, -_hero.heading.z)
		steepest = maxf(steepest, absf(angle_difference(last, now)))
		last = now
		rooted = rooted and Walker.flat(_hero.velocity).length() < 0.3 and _hero.is_on_floor()
	var turned: float = rad_to_deg(absf(angle_difference(first, last)))
	_expect(rooted and Walker.flat(_hero.global_position - from).length() < 0.3
			and turned > 40.0 and rad_to_deg(steepest) <= 60.0 / 60.0 * 1.05,
			"a beam roots its caster, the walk asked going nowhere and the jump pressed waiting, "
			+ "and turns them toward where the camera looks: %.0f degrees in a second, never "
			% turned + "more than 60 a second")
	while cast.holding() and Engine.get_physics_frames() - began < 600:
		await get_tree().physics_frame
	var held_for: float = float(Engine.get_physics_frames() - began) / 60.0
	await _frames(20)
	var walking: float = Walker.flat(_hero.velocity).length()
	_expect(held_for > 2.5 and held_for < 4.0 and walking > 1.0
			and _hero.actions.current_state != cast,
			"it holds them until it goes out, %.1f s, and then they walk again: %.1f m/s"
			% [held_for, walking])
	Input.action_release(&"move_up")
	book.rest_all()
	await _frames(10)
	Input.action_press(&"spell_down")
	await _frames(2)
	Input.action_release(&"spell_down")
	waited = 0
	while not cast.holding() and waited < 60:
		await get_tree().physics_frame
		waited += 1
	var out: bool = cast.holding()
	_hero.actions.change_state(_hero.actions.find(&"Stagger"), true)
	await _frames(3)
	_expect(out and get_tree().get_nodes_in_group(SpellBody.GROUP).is_empty(),
			"and a blow that reels them puts it out")
	eye.queue_free()
	await _frames(30)
	pass

# -------------------------------------------------------------------------------------------------

# An Offensive spell of the steps given, cast in a shape (a bolt unless another is named).
func _spell(steps: Array[StringName], cast_as: StringName = &"bolt") -> Spell:
	return Spell.of(Spell.Nature.OFFENSIVE, steps, cast_as)

# Casts a spell of a shape and the steps given from the leader's first slot, rested, the
# leader facing down the yard; the blows it lands are counted from here.
func _cast(steps: Array[StringName], cast_as: StringName = &"bolt") -> Array[SpellBody]:
	_blows.clear()
	_hero.heading = Vector3.FORWARD
	_hero.spell_book.learn(_mage, [_spell(steps, cast_as), null, null, null])
	_hero.spell_book.rest_all()
	return _hero.spell_book.loose(0, _hero)

# Casts a plain bolt made of an element down the yard and waits it out.
func _cast_of(made_of: StringName) -> void:
	_blows.clear()
	var spell: Spell = _spell([])
	spell.element = made_of
	_hero.heading = Vector3.FORWARD
	_hero.spell_book.learn(_mage, [spell, null, null, null])
	_hero.spell_book.rest_all()
	_hero.spell_book.loose(0, _hero)
	await _spent()
	pass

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
