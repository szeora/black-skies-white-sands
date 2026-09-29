extends Node

# Every kit (the reworked KITS): each of the 24 archetypes and 7 races carries an Action, a Spell
# and a Defiance at the price GAME.md sets, each archetype under its class with the right bonus,
# and every one of those 93 deeds actually does something through the real pipeline — aimed,
# resolved and applied for the first two, held and enacted against a move for the Defiance.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const RACES: Array[String] = ["dreamer", "human", "faerie", "daemon", "leshen", "drake",
		"colossus"]

var _fails: int = 0
var _battle: Battle = null
var _enacted: int = 0

# Stages a standalone battle and runs every kit through it.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.save_data = null
	GameState.battle_request = null
	_battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(_battle)
	await _frames(2)
	_battle.set_process(false)
	_battle.cycle.rush()
	_check_catalogue()
	_check_rules_text("res://actions/library")
	var human: Race = load("res://characters/races/human.tres") as Race
	for path: Archetype in GameState.archetypes(null):
		_try_kit(path.display_name, _made(human, path), [path.action, path.spell,
				path.defiance])
	var mage: Archetype = load("res://characters/archetypes/mage.tres") as Archetype
	for key: String in RACES:
		var race: Race = load("res://characters/races/%s.tres" % key) as Race
		_try_kit(race.display_name, _made(race, mage), [race.action, race.spell,
				race.defiance])
	_expect(_enacted == 93, "all 93 deeds did something: %d" % _enacted)
	print("KITS done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That the catalogue is whole: six archetypes a class, each with its three deeds at 2, each race's
# at 1, the bonuses GAME.md gives, and Foresight on the Oracle alone.
func _check_catalogue() -> void:
	for kind: Vocation in GameState.vocations():
		var paths: Array[Archetype] = GameState.archetypes(kind)
		_expect(paths.size() == 6, "%s has six archetypes" % kind.display_name)
		var own: int = int(kind.attribute)
		for path: Archetype in paths:
			var bonus: Attributes = path.bonus
			var total: int = bonus.strength + bonus.dexterity + bonus.intellect + bonus.psyche
			_expect(total == 4 and bonus.value(own as Attributes.Kind) >= 2,
					"%s: +4 in all, led by its class's attribute (%s)" % [path.display_name,
					bonus.line()])
			_check_prices(path.display_name, [path.action, path.spell, path.defiance], 2)
			_expect((path.passive != null) == (path.display_name == "Oracle"),
					"%s passive: %s" % [path.display_name, path.passive.display_name
					if path.passive != null else "none"])
	for key: String in RACES:
		var race: Race = load("res://characters/races/%s.tres" % key) as Race
		_check_prices(race.display_name, [race.action, race.spell, race.defiance], 1)
	var mods: PackedStringArray = []
	for kind: Vocation in GameState.vocations():
		mods.append("%s %s" % [kind.display_name, kind.modifiers.line()])
	_expect(mods == PackedStringArray(["Warrior STR 2  DEX 2  INT 0  PSY 0",
			"Rogue STR 0  DEX 2  INT 2  PSY 0", "Wizard STR 0  DEX 0  INT 2  PSY 2",
			"Cleric STR 2  DEX 0  INT 0  PSY 2"]), "the classes add what GAME.md says: %s"
			% ", ".join(mods))
	pass

# That every deed's rules text reads as whole sentences with its numbers filled in: never empty,
# no slot left in braces, and an authored template naming only the values a deed has.
func _check_rules_text(folder: String) -> void:
	var read: int = 0
	var faults: PackedStringArray = []
	var sample: String = ""
	for file: String in _files_under(folder):
		var deed: Ability = load(file) as Ability
		if deed == null:
			continue
		read += 1
		var text: String = deed.summary()
		if text.is_empty() or text.contains("{") or text.contains("}"):
			faults.append("%s: %s" % [file.get_file(), text])
		var named: RegEx = RegEx.create_from_string("\\{(\\w+)\\}")
		for found: RegExMatch in named.search_all(deed.rules):
			if not Ability.RULE_VALUES.has(found.get_string(1)):
				faults.append("%s names {%s}" % [file.get_file(), found.get_string(1)])
		if sample.is_empty() and deed.kind == Action.Kind.DEFIANCE:
			sample = text
	print("rules text of %d deeds, e.g. %s" % [read, sample])
	_expect(read > 100 and faults.is_empty(), "every deed's rules read as whole sentences: %s"
			% ", ".join(faults.slice(0, 3)))
	pass

# Every resource file under a folder, its subfolders included.
func _files_under(folder: String) -> PackedStringArray:
	var found: PackedStringArray = []
	for sub: String in DirAccess.get_directories_at(folder):
		found.append_array(_files_under(folder.path_join(sub)))
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".tres"):
			found.append(folder.path_join(file))
	return found

# That three deeds are an Action, a Spell and a Defiance at one price.
func _check_prices(holder: String, trio: Array, price: int) -> void:
	var ok: bool = trio.size() == 3
	for index: int in range(trio.size()):
		var deed: Action = trio[index] as Action
		ok = ok and deed != null and int(deed.kind) == index and deed.cost == price
	_expect(ok, "%s: an Action, a Spell and a Defiance at %d each" % [holder, price])
	pass

# A fresh Character of a race and an archetype, under that archetype's class.
func _made(race: Race, path: Archetype) -> Character:
	var one: Character = Character.new()
	one.id = &"probe"
	one.display_name = "Probe"
	one.race = race
	one.vocation = path.vocation
	var paths: Array[Archetype] = [path]
	one.archetypes = paths
	return one

# Puts a Character in the first ally's place and runs each of its deeds.
func _try_kit(holder: String, one: Character, trio: Array) -> void:
	var unit: Entity = _battle.formation.line_of(Entity.Team.ALLY)[1]
	unit.character = one
	unit.stacks.clear()
	unit.release_hold()
	for condition: Condition in unit.worn():
		unit.lift(condition)
	unit.rebuild()
	for foe: Entity in _battle.formation.line_of(Entity.Team.FOE):
		foe.life = foe.vitals().life
		foe.stacks.clear()
		for condition: Condition in foe.worn():
			foe.lift(condition)
	for index: int in range(2):
		_try_deed(holder, unit, trio[index] as Action)
	_try_defiance(holder, unit, trio[2] as Action)
	pass

# That an Action or a Spell has a target, resolves to something, and applies without trouble.
func _try_deed(holder: String, unit: Entity, deed: Action) -> void:
	_refill(unit)
	unit.wound(8)
	unit.add_stacks(&"poison", 1)
	var orders: Array[Order] = deed.targets(unit, _battle)
	if orders.is_empty():
		_expect(false, "%s %s has something to aim at" % [holder, deed.display_name])
		return
	var made: Outcome = deed.outcome(orders[0], _battle)
	_expect(made.valid and not made.barren(), "%s %s: %s" % [holder, deed.display_name,
			"; ".join(made.lines())])
	_battle.runner.push(made)
	_battle.runner.resolve_all()
	_enacted += 1 if made.valid else 0
	unit.flow(Vitals.Pool.LIFE, 99)
	unit.stacks.clear()
	pass

# That a Defiance is held with the turn, answers the move it is made for, and does something.
func _try_defiance(holder: String, unit: Entity, deed: Action) -> void:
	var ability: Ability = deed as Ability
	_refill(unit)
	var held: Array[Order] = deed.targets(unit, _battle)
	_expect(held.size() == 1 and held[0].readying, "%s %s is held" % [holder, deed.display_name])
	unit.hold(deed)
	var foe: Entity = null
	for one: Entity in _battle.side(Entity.Team.FOE):
		if (ability.against_spells and one.title() == "Wraith") \
				or (not ability.against_spells and one.title() == "Husk"):
			foe = one
	var move: Action = null
	for one: Action in foe.deeds():
		if one.hostile() and one.target == Action.Target.FOE and (not ability.against_spells
				or one.kind == Action.Kind.SPELL) and (ability.against_spells or one.kind
				== Action.Kind.ACTION):
			move = one
	var mark: Entity = unit
	if ability.answer == Ability.Answer.INTERCEPT:
		mark = _battle.formation.line_of(Entity.Team.ALLY)[2]
	foe.energy = 99
	foe.power = 99
	var pending: Outcome = move.outcome(Order.on(foe, move, mark), _battle)
	var answers: bool = deed.answers(unit, pending, _battle)
	var reply: Outcome = deed.respond(unit, pending, _battle) if answers \
			else Outcome.refused(pending.order)
	_expect(answers and reply.valid and not reply.barren(), "%s %s answers %s: %s" % [holder,
			deed.display_name, move.display_name, "; ".join(reply.lines())])
	if reply.valid:
		_battle.runner.push(reply)
		_battle.runner.resolve_all()
		_enacted += 1
	unit.release_hold()
	pass

# Tops a unit's pools up, so a deed is never refused for want of them.
func _refill(unit: Entity) -> void:
	unit.energy = 99
	unit.power = 99
	unit.essence = 99
	pass

# Waits a number of physics frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
