extends Node

# Progression (SOURCE.md, Progression): experience is the party's, and every Character owes the
# levels it buys, from 0 to 20, taken when the player chooses on the Party page; every level
# gives two Trait points, each of which takes one node of the web of principia that touches one
# held or the Character's start (their race's entry, or the Dream); the web's layout and its
# rules (forms exclude each other, a Trait needing a feature does nothing without its gift); the
# Tonic of Rebirth giving every point back; the fundamentals; the end of a fight giving back half
# of what each pool lost; and a save keeping it all, and carrying a version 11 one forward.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NODES: int = 323
const KINDS: Dictionary[WebNode.Kind, int] = {
	WebNode.Kind.START: 1, WebNode.Kind.DREAM: 4, WebNode.Kind.ENTRY: 10,
	WebNode.Kind.NOTABLE: 60, WebNode.Kind.GIFT: 10, WebNode.Kind.KEYSTONE: 20,
	WebNode.Kind.BRIDGE: 10,
}

# -------------------------------------------------------------------------------------------------

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs every levelling check on a fresh journey.
func _ready() -> void:
	await _frames(2)
	GameState.start_run(GameState.new_run())
	var run: SaveData = GameState.save_data
	_check_experience(run)
	_check_level_up(run)
	_check_web_layout()
	_check_taking(run)
	_check_features(run)
	_check_rebirth(run)
	_check_fundamentals(run)
	_check_after_fight(run)
	_check_save(run)
	_check_carry_forward()
	print("LEVELS done fails=%d" % _fails)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# That experience buys party levels from 0, a step more for every level, and every Character,
# marching or not, owes them.
func _check_experience(run: SaveData) -> void:
	_expect(run.party_level() == 0 and run.leader().level == 0, "a journey starts at level 0")
	run.experience = 100
	_expect(run.party_level() == 1 and run.toward() == 0, "100 experience buys level 1")
	run.experience = 250
	_expect(run.party_level() == 1 and run.toward() == 150, "and 200 more the second: %d toward"
			% run.toward())
	run.experience = 300
	var bench: Character = run.member(&"qinoa")
	_expect(not bench.in_party and run.pending(bench) == 2 and run.pending(run.leader()) == 2,
			"300 experience: level 2 owed by everyone, marching or not")
	var far: int = 0
	for rank: int in range(Character.LEVEL_CAP):
		far += SaveData.step_after(rank)
	run.experience = far * 2
	_expect(run.party_level() == Character.LEVEL_CAP, "experience never buys past level %d"
			% Character.LEVEL_CAP)
	run.experience = 300
	pass

# That a level taken gives two Trait points, and no level is taken past the cap.
func _check_level_up(run: SaveData) -> void:
	var aeron: Character = run.member(&"aeron")
	aeron.level_up()
	aeron.level_up()
	_expect(aeron.level == 2 and aeron.trait_points() == 4 and run.pending(aeron) == 0,
			"two levels taken: four Trait points, nothing more owed")
	var top: Character = run.member(&"dorn")
	top.level = Character.LEVEL_CAP
	top.level_up()
	_expect(top.level == Character.LEVEL_CAP and top.trait_points() == 40,
			"no level past %d, and forty points by it" % Character.LEVEL_CAP)
	top.level = 0
	pass

# That the web stands as SOURCE.md lays it out: its nodes by kind, every one reachable from the
# Dream, each principium across from its duality, an entry three points from its first notable,
# six from its gift and about nine from its keystones.
func _check_web_layout() -> void:
	var web: TraitWeb = TraitWeb.web()
	var counted: Dictionary[WebNode.Kind, int] = {}
	for key: StringName in web.nodes:
		counted[web.nodes[key].kind] = counted.get(web.nodes[key].kind, 0) + 1
	var kinds_right: bool = true
	for kind: WebNode.Kind in KINDS:
		kinds_right = kinds_right and counted.get(kind, 0) == KINDS[kind]
	_expect(web.nodes.size() == NODES and kinds_right, "the web has %d nodes: %s" % [
			web.nodes.size(), str(counted)])
	var reached: Dictionary[StringName, int] = _distances(TraitWeb.DREAM)
	_expect(reached.size() == web.nodes.size(), "every node is reachable from the Dream")
	var duals: Dictionary[StringName, StringName] = {&"creation": &"calamity",
			&"regression": &"perpetuity", &"change": &"equilibrium",
			&"revocation": &"domination", &"divergence": &"convergence"}
	var places: Dictionary[StringName, int] = {}
	for one: Principium in web.principia:
		places[one.key] = one.place
	var across: bool = places[&"creation"] == 0
	for key: StringName in duals:
		across = across and absi(places[key] - places[duals[key]]) == 5
	_expect(across, "Creation stands on top and every principium across from its duality: %s"
			% str(places))
	for one: Principium in web.principia:
		var from: Dictionary[StringName, int] = _distances(StringName("%s/entry" % one.key))
		var notable: int = 99
		var keystone: int = 99
		for key: StringName in from:
			var node: WebNode = web.nodes[key]
			if node.principium == one and node.kind == WebNode.Kind.NOTABLE:
				notable = mini(notable, from[key])
			if node.principium == one and node.kind == WebNode.Kind.KEYSTONE:
				keystone = mini(keystone, from[key])
		var gift: int = from.get(StringName("%s/gift" % one.key), -1)
		_expect(notable == 3 and gift == 6 and keystone >= 8 and keystone <= 10,
				"%s: first notable %d, gift %d, keystone %d points from its entry" % [one.key,
				notable, gift, keystone])
	pass

# That a node is taken only touching one held or the start, for a point, and adds what it gives.
func _check_taking(run: SaveData) -> void:
	var velyar: Character = run.member(&"velyar")
	velyar.level = 1
	var before: Attributes = velyar.attributes()
	_expect(TraitWeb.start_of(velyar) == &"creation/entry" and before.psyche
			== velyar.base.psyche + 1 and before.strength == velyar.base.strength + 1,
			"a Leshy starts at Creation's entry, +1 Psyche and +1 Strength, free")
	_expect(not velyar.take_node(&"creation/gift") and not velyar.take_node(&"calamity/entry"),
			"a node out of reach is refused")
	_expect(velyar.take_node(&"creation/inner_1") and velyar.take_node(&"creation/inner_2")
			and not velyar.take_node(&"creation/n_centre") and velyar.trait_points() == 0,
			"two nodes in a row for the level's two points, and none for a third")
	var dreamer: Character = run.leader()
	dreamer.level = 1
	_expect(TraitWeb.start_of(dreamer) == TraitWeb.DREAM and dreamer.take_node(&"dream/strength")
			and dreamer.attributes().strength == dreamer.base.strength + 1,
			"the Dreamer starts at the Dream and takes its minors first")
	dreamer.taken.clear()
	dreamer.level = 0
	pass

# That a Trait needing a feature does nothing until its gift is taken, a gift gives its Action,
# and forms of one feature exclude each other.
func _check_features(run: SaveData) -> void:
	var amora: Character = run.member(&"amora")
	amora.level = Character.LEVEL_CAP
	for key: StringName in [&"creation/inner_1", &"creation/inner_2", &"creation/n_centre",
			&"creation/column_1", &"creation/column_2"]:
		amora.take_node(key)
	var before: int = amora.actions().size()
	amora.take_node(&"creation/gift")
	var summon: bool = amora.actions().size() == before + 1 and amora.gift().summon != null
	amora.take_node(&"creation/f_left")
	amora.take_node(&"creation/f_right")
	var traits: Array[String] = []
	for one: WebTrait in TraitWeb.traits_of(amora):
		traits.append(one.display_name)
	_expect(summon and not amora.take_node(&"creation/f_top") and amora.gift().brood > 0
			and not amora.gift().titan,
			"Summon gives its Action and the creature; Brood and Titan exclude each other: %s"
			% ", ".join(traits))
	var bare: Character = Character.template(&"velyar").copied()
	bare.level = Character.LEVEL_CAP
	_expect(TraitWeb.working(amora, TraitWeb.node(&"creation/f_left")
			.trait_given) and not TraitWeb.working(bare, TraitWeb.node(&"creation/f_left")
			.trait_given), "a creature's Trait works with Summon's gift and not without it")
	pass

# That the Tonic of Rebirth gives every Trait point back and keeps the level and the start.
func _check_rebirth(run: SaveData) -> void:
	var amora: Character = run.member(&"amora")
	var level: int = amora.level
	amora.reborn()
	_expect(amora.taken.is_empty() and amora.level == level and amora.trait_points()
			== level * Character.POINTS_A_LEVEL and TraitWeb.start_of(amora) == &"creation/entry",
			"the Tonic of Rebirth gives every point back, the level and the start kept")
	amora.level = 0
	pass

# That the four pools whole come from the attributes and the level as SOURCE.md says: Life 30 and
# Strength for every level, Guard 1 and Dexterity, Power 3 and Intellect, Essence 3 and Psyche.
func _check_fundamentals(run: SaveData) -> void:
	var ur: Character = run.member(&"ur")
	ur.level = 3
	var score: Attributes = ur.attributes()
	var whole: Vitals = ur.vitals()
	_expect(whole.life == 30 + score.strength * 3 and whole.guard == 1 + score.dexterity
			and whole.power == 3 + score.intellect and whole.essence == 3 + score.psyche,
			"Úr at level 3: %d Life, %d Guard, %d Power, %d Essence" % [whole.life, whole.guard,
			whole.power, whole.essence])
	ur.level = 0
	pass

# That a fight's end gives back half of what each pool lost, rounded up, and a Rest all of it.
func _check_after_fight(run: SaveData) -> void:
	var gwen: Character = run.member(&"gwendolyn")
	gwen.life_lost = 9
	gwen.guard_lost = 2
	gwen.power_lost = 3
	gwen.essence_lost = 1
	gwen.recover_after_fight()
	_expect(gwen.life_lost == 4 and gwen.guard_lost == 1 and gwen.power_lost == 1
			and gwen.essence_lost == 0, "half of what was lost comes back, rounded up: %d %d %d %d"
			% [gwen.life_lost, gwen.guard_lost, gwen.power_lost, gwen.essence_lost])
	gwen.rest()
	_expect(gwen.life_lost == 0 and gwen.guard_lost == 0 and gwen.power_lost == 0
			and gwen.essence_lost == 0, "a Rest makes all four whole")
	pass

# That a save keeps every level, every node taken, every pool spent, and the Dreamer's spread.
func _check_save(run: SaveData) -> void:
	var velyar: Character = run.member(&"velyar")
	velyar.life_lost = 5
	velyar.power_lost = 2
	run.leader().base = Attributes.rolled(5, 2, 3, 2)
	var packed: Dictionary = CharacterProgress.pack(velyar)
	var back: Character = CharacterProgress.unpack(JSON.parse_string(JSON.stringify(packed)))
	_expect(back != null and back.level == velyar.level and back.taken == velyar.taken
			and back.life_lost == 5 and back.power_lost == 2,
			"a save keeps the level, the nodes taken and the pools spent: %s" % str(back.taken))
	var dreamer: Character = CharacterProgress.unpack(JSON.parse_string(JSON.stringify(
			CharacterProgress.pack(run.leader()))))
	_expect(dreamer != null and dreamer.base.strength == 5 and dreamer.base.intellect == 3
			and dreamer.identity_actions.size() == 4, "the Dreamer comes back with their spread "
			+ "and their Identity")
	pass

# That a version 11 save's Character comes forward: its class and archetypes dropped, its level
# one lower, its hurt and strain kept as Life and Essence lost.
func _check_carry_forward() -> void:
	var old: Dictionary = {"id": "aeron", "party": true, "level": 3, "hurt": 6, "strain": 2,
			"vocation": "wizard", "archetypes": ["knight"], "traits": [], "points": [1, 0, 1, 0],
			"scars": [], "rings": []}
	var carried: Dictionary = CharacterProgress.carried_to_identities(old)
	var back: Character = CharacterProgress.unpack(carried)
	_expect(back != null and back.level == 2 and back.life_lost == 6 and back.essence_lost == 2
			and back.taken.is_empty() and not carried.has("vocation"),
			"a version 11 Character comes forward at level 2, 6 Life and 2 Essence down")
	pass

# The fewest steps from one node to every other.
func _distances(start: StringName) -> Dictionary[StringName, int]:
	var web: TraitWeb = TraitWeb.web()
	var found: Dictionary[StringName, int] = {start: 0}
	var edge: Array[StringName] = [start]
	while not edge.is_empty():
		var key: StringName = edge.pop_front()
		for next: StringName in web.nodes[key].links:
			if not found.has(next):
				found[next] = found[key] + 1
				edge.append(next)
	return found

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
