extends Node

# Every kit (GAME.md, Actions): each of the 24 archetypes and 7 races carries one Action, at 2 and
# 1 Power, each archetype under its class with the right bonus; each class its basic Attack at 1
# and three stand-ins at 1, 2 and 3 for the characters whose own are not written yet; Aeron his
# own three as CHARACTERS.md writes them. Every one of those deeds, and every empowered form among
# them, actually does something through the real pipeline — aimed, resolved and applied — and
# every rules text reads as whole sentences.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const RACES: Array[String] = ["dreamer", "human", "faerie", "daemon", "leshy", "drake",
		"colossus"]
const DEEDS_TOTAL: int = 59
const EMPOWERED_TOTAL: int = 24
const HUMANS: Dictionary[StringName, String] = {
	&"elinor": "Arogl 1, Helfa 2, Neidio 3",
	&"gwendolyn": "Llewyrch 1, Cysgodion 2, Drych 3",
	&"idris": "Penillion 1, Galar 2, Campwaith 3",
}

var _fails: int = 0
var _battle: Battle = null
var _enacted: int = 0
var _empowered: int = 0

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
	_check_aeron()
	_check_rules_text("res://actions/library")
	var human: Race = load("res://characters/races/human.tres") as Race
	for path: Archetype in GameState.archetypes(null):
		_try_kit(path.display_name, _made(human, path), [path.action])
	var mage: Archetype = load("res://characters/archetypes/mage.tres") as Archetype
	for key: String in RACES:
		var race: Race = load("res://characters/races/%s.tres" % key) as Race
		_try_kit(race.display_name, _made(race, mage), [race.action])
	for kind: Vocation in GameState.vocations():
		var trio: Array = [kind.attack]
		trio.append_array(kind.stand_ins)
		_try_kit(kind.display_name, _made(human, GameState.archetypes(kind)[0]), trio)
	var aeron: Character = Character.template(&"aeron").copied()
	_try_kit("Aeron", aeron, aeron.signature)
	for id: StringName in HUMANS:
		var one: Character = Character.template(id).copied()
		var names: PackedStringArray = []
		for deed: Action in one.signature:
			names.append("%s %d" % [deed.display_name, deed.cost])
		_expect(", ".join(names) == HUMANS[id], "%s's own three: %s" % [one.display_name,
				", ".join(names)])
		var first: Entity = _battle.formation.line_of(Entity.Team.ALLY)[0]
		_battle.runner.push(first.attack().outcome(first.attack().orders(first, _battle)[0],
				_battle))
		_battle.runner.resolve_all()
		_try_kit(one.display_name, one, one.signature)
	_expect(_enacted == DEEDS_TOTAL and _empowered == EMPOWERED_TOTAL,
			"all %d deeds did something, and all %d empowered forms: %d, %d" % [DEEDS_TOTAL,
			EMPOWERED_TOTAL, _enacted, _empowered])
	print("KITS done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That the catalogue is whole: six archetypes a class, each with its Action at 2, each race's at
# 1, each class's Attack at 1 and its stand-ins at 1, 2 and 3, the bonuses GAME.md gives, and
# Foresight on the Oracle alone.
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
			_expect(path.action != null and path.action.cost == 2,
					"%s: one Action at 2 Power" % path.display_name)
			_expect((path.passive != null) == (path.display_name == "Oracle"),
					"%s passive: %s" % [path.display_name, path.passive.display_name
					if path.passive != null else "none"])
		var costs: Array[int] = []
		for one: Action in kind.stand_ins:
			costs.append(one.cost)
		_expect(Entity.is_attack(kind.attack) and kind.attack.cost == 1 and costs == [1, 2, 3],
				"%s: an Attack at 1 Power and stand-ins at %s" % [kind.display_name, costs])
	for key: String in RACES:
		var race: Race = load("res://characters/races/%s.tres" % key) as Race
		_expect(race.action != null and race.action.cost == 1,
				"%s: one Action at 1 Power" % race.display_name)
	var mods: PackedStringArray = []
	for kind: Vocation in GameState.vocations():
		mods.append("%s %s" % [kind.display_name, kind.modifiers.line()])
	_expect(mods == PackedStringArray(["Warrior STR 2  DEX 2  INT 0  PSY 0",
			"Rogue STR 0  DEX 2  INT 2  PSY 0", "Wizard STR 0  DEX 0  INT 2  PSY 2",
			"Cleric STR 2  DEX 0  INT 0  PSY 2"]), "the classes add what GAME.md says: %s"
			% ", ".join(mods))
	pass

# That Aeron carries his own three as CHARACTERS.md writes them: Toriad strikes one, lays an Air
# and draws its intents onto him, Gwynt blows the last harmful stack off every ally onto one
# enemy (every stack, empowered), Berlewyg strikes every enemy, lays an Air and a Bolt and grows
# with every intent naming him, at 1, 2 and 3 Power; and that his attributes come from his class
# and archetype alone.
func _check_aeron() -> void:
	var aeron: Character = Character.template(&"aeron").copied()
	var own: Array[Action] = aeron.signature
	var names: PackedStringArray = []
	for one: Action in own:
		names.append("%s %d" % [one.display_name, one.cost])
	_expect(names == PackedStringArray(["Toriad 1", "Gwynt 2", "Berlewyg 3"]),
			"Aeron's own three: %s" % ", ".join(names))
	var toriad: Ability = own[0] as Ability
	var gwynt: Ability = own[1] as Ability
	var berlewyg: Ability = own[2] as Ability
	_expect(toriad.target == Action.Target.FOE and toriad.harm > 0 and toriad.doses.size() == 1
			and toriad.doses[0].element.key == &"air" and toriad.doses[0].stacks == 1
			and toriad.grants.size() == 1 and toriad.grants[0].condition.draws
			and toriad.delivered() == Action.Delivery.MELEE,
			"Toriad strikes one enemy in melee, lays one Air and draws its intents")
	_expect(gwynt.target == Action.Target.FOE and gwynt.gathers == 1 and gwynt.harm == 0
			and (gwynt.empowered as Ability).gathers == Ability.GATHER_ALL
			and gwynt.delivered() == Action.Delivery.RANGED,
			"Gwynt blows the last harmful stack off every ally onto one enemy, every stack "
			+ "empowered")
	_expect(berlewyg.target == Action.Target.FOES and berlewyg.harm > 0
			and berlewyg.doses.size() == 2 and berlewyg.doses[0].element.key == &"air"
			and berlewyg.doses[1].element.key == &"bolt"
			and is_equal_approx(berlewyg.intent_bonus, 0.5), "Berlewyg strikes every enemy, "
			+ "lays an Air and a Bolt and grows by half for every intent naming him")
	_expect(aeron.attributes().line() == "STR 6  DEX 3  INT 2  PSY 1",
			"a Warrior Knight from a base of 1: %s" % aeron.attributes().line())
	pass

# That every deed's rules text, and its empowered form's, reads as whole sentences with its
# numbers filled in: never empty, no slot left in braces, and an authored template naming only
# the values a deed has.
func _check_rules_text(folder: String) -> void:
	var read: int = 0
	var faults: PackedStringArray = []
	var sample: String = ""
	for file: String in _files_under(folder):
		var deed: Ability = load(file) as Ability
		if deed == null:
			continue
		var forms: Array[Ability] = [deed]
		if deed.empowered is Ability:
			forms.append(deed.empowered as Ability)
		for form: Ability in forms:
			read += 1
			var text: String = form.summary()
			if text.is_empty() or text.contains("{") or text.contains("}"):
				faults.append("%s: %s" % [file.get_file(), text])
			var named: RegEx = RegEx.create_from_string("\\{(\\w+)\\}")
			for found: RegExMatch in named.search_all(form.rules):
				if not Ability.RULE_VALUES.has(found.get_string(1)):
					faults.append("%s names {%s}" % [file.get_file(), found.get_string(1)])
			if sample.is_empty() and form.doses.size() > 1:
				sample = text
	print("rules text of %d deeds, e.g. %s" % [read, sample])
	_expect(read > 60 and faults.is_empty(), "every deed's rules read as whole sentences: %s"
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

# Puts a Character in the first ally's place and runs each of the given deeds, and the empowered
# form of each that has one.
func _try_kit(holder: String, one: Character, deeds: Array) -> void:
	var unit: Entity = _battle.formation.line_of(Entity.Team.ALLY)[1]
	unit.character = one
	unit.stacks.clear()
	for condition: Condition in unit.worn():
		unit.lift(condition)
	unit.rebuild()
	for foe: Entity in _battle.formation.line_of(Entity.Team.FOE):
		foe.life = foe.vitals().life
		foe.stacks.clear()
		for condition: Condition in foe.worn():
			foe.lift(condition)
	for deed: Variant in deeds:
		_try_deed(holder, unit, deed as Action, false)
		if (deed as Action).empowerable():
			_try_deed(holder, unit, deed as Action, true)
	pass

# That a deed, or its empowered form, has a target, resolves to something, and applies without
# trouble; one that hunts a Condition is given a foe wearing it first.
func _try_deed(holder: String, unit: Entity, deed: Action, empower: bool) -> void:
	_refill(unit)
	unit.wound(8)
	unit.add_stacks(&"poison", 1)
	var hunted: Condition = (deed as Ability).hunts if deed is Ability else null
	for foe: Entity in _battle.formation.line_of(Entity.Team.FOE):
		if hunted != null and foe.alive():
			foe.adorn(hunted, 0, 2)
			break
	var orders: Array[Order] = deed.orders(unit, _battle, empower)
	var called: String = deed.display_name + (" (empowered)" if empower else "")
	if orders.is_empty():
		_expect(false, "%s %s has something to aim at" % [holder, called])
		return
	var made: Outcome = orders[0].action.outcome(orders[0], _battle)
	_expect(made.valid and not made.barren() and (not empower or made.essence > 0),
			"%s %s: %s" % [holder, called, "; ".join(made.lines())])
	_battle.runner.push(made)
	_battle.runner.resolve_all()
	if made.valid:
		if empower:
			_empowered += 1
		else:
			_enacted += 1
	unit.flow(Vitals.Pool.LIFE, 99)
	unit.stacks.clear()
	pass

# Tops a unit's pools up, so a deed is never refused for want of them.
func _refill(unit: Entity) -> void:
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
