extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PLAYER: PackedScene = preload("res://world/player_body.tscn")
const LOOKS: SpellLookSet = preload("res://world/magic/looks/set.tres")
const ARCING: SpellModifier = preload("res://magic/modifiers/arcing.tres")
const ECHOES: SpellModifier = preload("res://magic/modifiers/echoes.tres")
const LIGHTNING_RING: String = "res://items/library/lightning_ring.tres"
const RUNE: StringName = &"regular"
const LIGHTNING: StringName = &"bolt"
const KEYS: Array[StringName] = [&"bolt", &"beam", &"wave", &"field", &"glyph", &"burst",
		SpellBody.FIELD, SpellBody.BEAT, SpellBody.SPLIT, SpellLook.VORTEX, SpellBook.CAST,
		SpellLook.IMPACT, SpellLook.ARC]
const MARGIN: int = 12
const HEARTED: Array[String] = ["bolt", "beam", "wave", "burst", "field", "glyph", "vortex",
		"impact", "cast", "split"]

# -------------------------------------------------------------------------------------------------

var _fails: int = 0
var _yard: Node3D = null
var _hero: PlayerBody = null
var _mage: Character = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Checks what a spell looks like and the effects it is drawn with: gold unless a modifier
# says otherwise, a look for every key a phase names, every effect running its life and
# ending, the hidden copies kept for the warm-up, and a cast spell wearing its looks.
func _ready() -> void:
	await get_tree().process_frame
	_yard = Node3D.new()
	get_tree().root.add_child(_yard)
	_block(Vector3(0.0, -0.5, 0.0), Vector3(400.0, 1.0, 400.0), PhysicsLayers.GROUND)
	_mage = GameState.new_run().leader()
	_hero = PLAYER.instantiate() as PlayerBody
	_yard.add_child(_hero)
	_hero.dress(_mage)
	_hero.global_position = Vector3(0.0, 0.1, 0.0)
	_hero.safe_for(99999.0)
	await _frames(10)
	_check_elements()
	_check_keys()
	await _check_lives()
	await _check_warmup()
	await _check_cast()
	await _check_studio()
	print("EFFECTS done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Magic is gold: a plan is pure Rún unless its spell has an element or a modifier names one,
# a spell's own element is kept under such a modifier, and compiling is as pure for the
# element as for the rest.
func _check_elements() -> void:
	var spell: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"creation"])
	var none: Array[SpellModifier] = []
	var ring: Array[SpellModifier] = [ARCING]
	var skill_of: Array[SpellModifier] = [ECHOES]
	var plain: SpellPlan = SpellCompiler.compile(spell, none, 0, 0)
	var turned: SpellPlan = SpellCompiler.compile(spell, ring, 0, 0)
	var again: SpellPlan = SpellCompiler.compile(spell, ring, 0, 0)
	var kept: SpellPlan = SpellCompiler.compile(spell, skill_of, 0, 0)
	_expect(plain.element != null and plain.element.key == RUNE and plain.element.plain(),
			"a spell nobody changed is pure Rún: %s" % plain.element.key)
	_expect(turned.element.key == LIGHTNING and again.element == turned.element,
			"the arcing ring's modifier turns it to lightning, every time it is compiled: %s"
			% turned.element.key)
	_expect(kept.element.key == RUNE and SpellPlan.RUNE.key == RUNE,
			"a modifier that names no element leaves it gold, and the one kept is not "
			+ "written on: %s" % kept.element.key)
	var fiery: Spell = spell.copied()
	fiery.element = &"fire"
	var burning: SpellPlan = SpellCompiler.compile(fiery, ring, 0, 0)
	_expect(burning.element.key == &"fire" and burning.arcs == ARCING.arcs,
			"a spell with an element of its own keeps it under the ring, and still arcs: %s"
			% burning.element.key)
	_expect(SpellElement.listed().size() == 11 and SpellElement.ORDER[0] == RUNE,
			"there are eleven elements to choose from, pure Rún the first")
	for made_of: SpellElement in SpellElement.listed():
		_expect(made_of.core.get_luminance() > made_of.body.get_luminance()
				and made_of.body.get_luminance() > made_of.shade.get_luminance(),
				"the element %s has a core lighter than its body and a contrast tone darker"
				% made_of.key)
	pass

# Every look a shape, the book or the body asks for by key is in the set.
func _check_keys() -> void:
	var missing: PackedStringArray = PackedStringArray()
	var asked: Array[StringName] = KEYS.duplicate()
	for cast_as: SpellShape in SpellShape.listed():
		asked.append(cast_as.look)
	for key: StringName in asked:
		if LOOKS.find(key) == null:
			missing.append(String(key))
	_expect(missing.is_empty(), "every key a spell shows has a look in the set: missing [%s]"
			% ", ".join(missing))
	_expect(LOOKS.find(&"no_such_look") == null, "and a key with no look shows nothing")
	pass

# Every effect is an Effect with something to draw, takes the colours it is given on every
# part of it, and ends: one that is over by itself at its time, one that is sustained only
# once it is told to stop.
func _check_lives() -> void:
	for scene: PackedScene in EffectWarmup.every():
		var called: String = scene.resource_path.get_file().get_basename()
		var made: Effect = Effect.spawn(scene, _yard, Vector3(0.0, 1.0, -4.0))
		made.tint(Color.WHITE, Color.RED, Color.BLACK, Color.RED)
		var drawn: Array[Node] = made.find_children("*", "GeometryInstance3D", true, false)
		var painted: bool = not drawn.is_empty()
		for part: Node in drawn:
			painted = painted and (part as GeometryInstance3D).get_instance_shader_parameter(
					Effect.TONE_BODY) == Color.RED
		_expect(painted, "%s has layers, and each takes the colours given" % called)
		made.heart(Color.WHITE, Color.BLUE, Color.BLACK)
		var hearts: int = 0
		var kept: bool = true
		for part: Node in drawn:
			var shown: GeometryInstance3D = part as GeometryInstance3D
			var own: bool = shown.is_in_group(Effect.HEART)
			hearts += 1 if own else 0
			kept = kept and shown.get_instance_shader_parameter(Effect.TONE_BODY) \
					== (Color.BLUE if own else Color.RED)
		_expect(kept and (hearts > 0 or not HEARTED.has(called)),
				"%s keeps its heart in tones of its own under the colours given: %d of its heart"
				% [called, hearts])
		var sustained: bool = made.sustained
		var whole: int = ceili((made.time if not sustained else 0.5) * 60.0)
		await _process_frames(whole - 2)
		var held: bool = is_instance_valid(made)
		if sustained:
			made.stop()
			await _process_frames(ceili(3.0 * 60.0))
		else:
			await _process_frames(MARGIN)
		_expect(held and not is_instance_valid(made), "%s %s"
				% [called, "stays until it is stopped, then dies away" if sustained
				else "lasts its time and is gone"])
	pass

# The warm-up keeps one hidden copy of every effect, and none of them runs.
func _check_warmup() -> void:
	var warmup: EffectWarmup = EffectWarmup.new()
	_yard.add_child(warmup)
	await _process_frames(20)
	var still: bool = true
	for child: Node in warmup.get_children():
		still = still and is_instance_valid(child) and is_zero_approx((child as Effect).age)
	_expect(warmup.kept() == EffectWarmup.every().size() and warmup.kept() >= KEYS.size() - 3
			and not warmup.visible and still,
			"the warm-up keeps one hidden copy of every effect, held still: %d kept"
			% warmup.kept())
	warmup.queue_free()
	pass

# A spell cast wears its looks: a bolt carried with its body in the plan's colours, the
# lightning's own layer over it with the ring on, and its form left in the world to die away
# when the body ends, never cut off with it.
func _check_cast() -> void:
	var spell: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"creation"])
	_hero.heading = Vector3.FORWARD
	_hero.spell_book.learn(_mage, [spell, null, null, null])
	var bodies: Array[SpellBody] = _hero.spell_book.loose(0, _hero)
	await _frames(4)
	var body: SpellBody = bodies[0] if not bodies.is_empty() else null
	var carried: Array[Node] = body.find_children("*", "Effect", true, false) \
			if body != null else []
	var gold: bool = carried.size() == 1 and (carried[0] as Effect).body == SpellPlan.RUNE.body
	_expect(body != null and body.form == &"bolt" and gold,
			"a bolt cast is carried by its body as one effect in Rún's gold: form %s, %d carried"
			% [body.form if body != null else &"", carried.size()])
	var form: Effect = carried[0] as Effect if not carried.is_empty() else null
	body.finish()
	await _frames(2)
	_expect(form != null and is_instance_valid(form) and form.get_parent() == _yard
			and form.stopping(), "and is left in the world to die away when its body ends")
	await _process_frames(ceili(3.0 * 60.0))
	_mage.wear(Item.of(load(LIGHTNING_RING) as Article))
	_hero.spell_book.rest_all()
	bodies = _hero.spell_book.loose(0, _hero)
	await _frames(4)
	body = bodies[0] if not bodies.is_empty() else null
	carried = body.find_children("*", "Effect", true, false) if body != null else []
	var blue: bool = carried.size() == 2
	for one: Node in carried:
		blue = blue and (one as Effect).body == ARCING.element.body
	_expect(blue, "with the lightning ring on, the bolt and the crackle over it are in "
			+ "lightning's colours: %d carried" % carried.size())
	_mage.strip(_mage.rings.back())
	if body != null:
		body.finish()
	await _process_frames(ceili(3.0 * 60.0))
	var burst: Spell = Spell.of(Spell.Nature.OFFENSIVE, [&"calamity"], &"circle")
	_hero.spell_book.learn(_mage, [burst, null, null, null])
	_hero.spell_book.rest_all()
	var before: int = get_tree().get_nodes_in_group(Effect.GROUP).size()
	_hero.spell_book.loose(0, _hero)
	await _frames(48)
	var laid: Effect = null
	for node: Node in get_tree().get_nodes_in_group(Effect.GROUP):
		var one: Effect = node as Effect
		if one.grounded and not one.sustained:
			laid = one
	_expect(laid != null and absf(laid.global_position.y) < 0.05 and laid.scale.x > 1.0
			and get_tree().get_nodes_in_group(Effect.GROUP).size() > before,
			"a burst is laid on the ground under the spell, as wide as it reaches: %s"
			% [laid.scale if laid != null else Vector3.ZERO])
	pass

# A spell's picture is drawn from the spell: the studio stages a plan with the looks the cast
# would use, one for each thing the plan makes, and keeps one picture a plan. Every
# Principium, shape and element has the mark it is known by.
func _check_studio() -> void:
	var studio: SpellStudio = SpellStudio.standing()
	await _process_frames(3)
	var none: Array[SpellModifier] = []
	var circle: SpellPlan = SpellCompiler.compile(_written([], &"circle"), none, 0, 0)
	var three: SpellPlan = SpellCompiler.compile(_written([&"divergence"], &"circle"), none,
			0, 0)
	var bursting: SpellPlan = SpellCompiler.compile(_written([&"divergence", &"calamity"],
			&"circle"), none, 0, 0)
	var staying: SpellPlan = SpellCompiler.compile(_written([&"perpetuity"], &"circle"), none,
			0, 0)
	var forked: SpellPlan = SpellCompiler.compile(_written([], &"bolt", &"bolt"), none, 0, 0)
	var counts: Array[int] = [studio.stage_plan(circle), studio.stage_plan(three),
			studio.stage_plan(bursting), studio.stage_plan(staying), studio.stage_plan(forked)]
	var fiery: SpellPlan = SpellCompiler.compile(_written([], &"bolt", &"fire"), none, 0, 0)
	studio.stage_plan(fiery)
	var staged: Effect = studio.stage.get_child(0) as Effect
	var gold: bool = staged != null and staged.body == fiery.element.body
	for part: Node in staged.find_children("*", "GeometryInstance3D", true, false):
		if part.is_in_group(Effect.HEART):
			gold = gold and (part as GeometryInstance3D).get_instance_shader_parameter(
					Effect.TONE_BODY) == SpellPlan.RUNE.body
	studio.clear_stage()
	_expect(counts == [1, 3, 6, 2, 2] and gold,
			"the studio stages what a plan makes: a circle, three with Divergence, a burst "
			+ "on each with Calamity, a field under one that stays, lightning's forks over a "
			+ "bolt of it, and fire round a heart left gold: %s" % [counts])
	var first: Texture2D = SpellStudio.picture_of(circle)
	_expect(first != null and SpellStudio.picture_of(circle) == first
			and SpellStudio.picture_of(SpellCompiler.compile(_written([], &"circle"), none, 0,
			0)) == first and SpellStudio.picture_of(three) != first
			and SpellStudio.picture_of(fiery) != SpellStudio.picture_of(forked)
			and SpellStudio.picture_of(SpellPlan.new()) == null,
			"a plan has one picture, the same for whoever asks, another plan another, and "
			+ "one that is not sound none")
	var bare: PackedStringArray = []
	for home: Principium in SkillTree.listed():
		if home.mark == null:
			bare.append(String(home.key))
	for cast_as: SpellShape in SpellShape.listed():
		if cast_as.mark == null:
			bare.append(String(cast_as.key))
	for made_of: SpellElement in SpellElement.listed():
		if made_of.mark == null:
			bare.append(String(made_of.key))
	_expect(bare.is_empty(), "every Principium, shape and element has its mark: none bare %s"
			% [bare])
	pass

# -------------------------------------------------------------------------------------------------

# An Offensive spell of a shape and steps, made of an element or of none.
func _written(steps: Array[StringName], cast_as: StringName,
		made_of: StringName = &"") -> Spell:
	var spell: Spell = Spell.of(Spell.Nature.OFFENSIVE, steps, cast_as)
	spell.element = made_of
	return spell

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

# Lets the game run for a number of drawn frames, which is what an effect's clock counts.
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
