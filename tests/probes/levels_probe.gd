extends Node

# Progression as it stands until the tree of skills replaces the web: there is no experience;
# a level is a node of the web of principia, which the leader buys with Sora, dearer for every
# one taken, and everyone else stands at the leader's level; a node is taken only when it
# touches one held or the start (their race's entry, or the Dream); the web's layout, cut down
# to the nodes that still do something (attributes, Life, Energy, and the few Traits that
# bring a creature, a beast, a mount, a shape or change a spell); a Trait needing a feature
# doing nothing without its gift; the Tonic of Rebirth giving every node back with the Sora it
# cost; Life and Energy; the end of a fight giving back half of the Life lost; and a save
# keeping it all, and carrying a version 11 one forward.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NODES: int = 286
const KINDS: Dictionary[WebNode.Kind, int] = {
	WebNode.Kind.START: 1, WebNode.Kind.DREAM: 4, WebNode.Kind.ENTRY: 10,
	WebNode.Kind.NOTABLE: 2, WebNode.Kind.GIFT: 3, WebNode.Kind.MINOR: 266,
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
	_check_buying(run)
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

# That a level is a node bought with Sora, dearer each time, by the leader alone, everyone
# else standing at the leader's level; and that the Tonic of Rebirth gives it all back.
func _check_buying(run: SaveData) -> void:
	var chief: Character = run.leader()
	var bench: Character = run.member(&"qinoa")
	run.inventory.currency = 0
	_expect(chief.level == 0 and bench.level == 0 and run.node_cost() == TraitWeb.cost_of(0)
			and TraitWeb.cost_of(1) > TraitWeb.cost_of(0),
			"a journey starts at level 0, and each node costs more than the last: %d, then %d"
			% [TraitWeb.cost_of(0), TraitWeb.cost_of(1)])
	_expect(not run.buy_node(&"dream/strength") and chief.taken.is_empty(),
			"with no Sora no node is bought")
	run.inventory.earn(TraitWeb.cost_of(0) + TraitWeb.cost_of(1))
	var life: int = bench.vitals().life
	_expect(run.buy_node(&"dream/strength") and chief.level == 1 and run.inventory.currency
			== TraitWeb.cost_of(1) and chief.attributes().strength == chief.base.strength + 1,
			"the Sora buys the leader a node, which is a level and what the node gives")
	_expect(bench.level == 1 and not bench.in_party and bench.vitals().life > life,
			"and everyone, marching or not, stands at the leader's level: %d Life from %d"
			% [bench.vitals().life, life])
	_expect(not run.buy_node(&"creation/gift") and run.inventory.currency
			== TraitWeb.cost_of(1), "a node out of reach is refused, and costs nothing")
	_expect(run.buy_node(&"dream/psyche") and chief.level == 2 and run.inventory.currency == 0,
			"the second costs more, and is the second level")
	var back: int = run.rebirth()
	_expect(back == TraitWeb.cost_of(0) + TraitWeb.cost_of(1) and run.inventory.currency == back
			and chief.taken.is_empty() and chief.level == 0 and bench.level == 0
			and TraitWeb.start_of(chief) == TraitWeb.DREAM,
			"the Tonic of Rebirth gives every node back with the Sora it cost: %d" % back)
	run.inventory.currency = 0
	pass

# That the web stands as it is laid out: its nodes by kind, every one reachable from the
# Dream, each principium across from its duality, and the head of a wedge's middle column six
# points from its entry.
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
		var gift: int = from.get(StringName("%s/gift" % one.key), -1)
		_expect(gift == 6, "%s: the head of its column is %d points from its entry" % [one.key,
				gift])
	pass

# That a node is taken only touching one held or the start, for a point, and adds what it gives.
func _check_taking(run: SaveData) -> void:
	var velyar: Character = run.member(&"velyar")
	var before: Attributes = velyar.attributes()
	_expect(TraitWeb.start_of(velyar) == &"creation/entry" and before.psyche
			== velyar.base.psyche + 1 and before.strength == velyar.base.strength + 1,
			"a Leshy starts at Creation's entry, +1 Psyche and +1 Strength, free")
	_expect(not velyar.take_node(&"creation/gift") and not velyar.take_node(&"calamity/entry"),
			"a node out of reach is refused")
	_expect(velyar.take_node(&"creation/inner_1") and velyar.take_node(&"creation/inner_2")
			and velyar.level == 2 and not velyar.take_node(&"creation/inner_2"),
			"two nodes in a row are two levels, and a node held is not taken twice")
	var dreamer: Character = run.leader()
	_expect(TraitWeb.start_of(dreamer) == TraitWeb.DREAM and dreamer.take_node(&"dream/strength")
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
	for one: WebTrait in TraitWeb.traits_of(amora):
		traits.append(one.display_name)
	_expect(before == null and amora.summoned() != null
			and amora.spell_modifiers().size() == 1,
			"Summon brings the creature, and Nurture changes the spells cast: %s"
			% ", ".join(traits))
	var rider: Character = run.member(&"eldryn")
	var mounted: WebTrait = TraitWeb.node(&"domination/f_left").trait_given
	for key: StringName in [&"domination/inner_1", &"domination/inner_2",
			&"domination/n_centre", &"domination/column_1", &"domination/column_2"]:
		rider.take_node(key)
	var bare: Character = Character.template(&"eldryn").copied()
	bare.taken.assign(rider.taken)
	bare.taken.append(&"domination/f_left")
	rider.take_node(&"domination/gift")
	rider.take_node(&"domination/f_left")
	_expect(mounted != null and TraitWeb.working(rider, mounted) and rider.ridden() != null
			and rider.kept() == null and not TraitWeb.working(bare, mounted)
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
			and TraitWeb.start_of(amora) == &"creation/entry",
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
