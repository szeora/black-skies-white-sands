extends Node

# Every kit (GAME.md, Actions): each of the 7 races carries two Passives; each class two Skills,
# at 1 and 2 Power, and three stand-in Actions at 1, 2 and 3 for the characters whose own are not
# written yet; each of the 24 archetypes one Skill under its class with the right bonus; the four
# Humans their own three as CHARACTERS.md writes them; and nobody an Attack. Every one of those
# Actions and Skills, and the empowered form each of them has, actually does something through
# the real pipeline — aimed, resolved and applied — and every rules text reads as whole
# sentences.

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const RACES: Array[String] = ["dreamer", "human", "faerie", "daemon", "leshy", "drake",
		"colossus"]
const ACTIONS_TOTAL: int = 56
const BUILT: Dictionary[String, String] = {
	"Oracle": "Foresight", "Knight": "Mounted", "Hunter": "Companion", "Summoner": "Summon",
	"Druid": "Wild Shape",
}
const LEADS: Dictionary[String, Attributes.Kind] = {
	"Warrior": Attributes.Kind.STRENGTH, "Rogue": Attributes.Kind.DEXTERITY,
	"Wizard": Attributes.Kind.INTELLECT, "Cleric": Attributes.Kind.PSYCHE,
}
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
	_check_shape()
	var human: Race = load("res://characters/races/human.tres") as Race
	for path: Archetype in GameState.archetypes(null):
		_try_kit(path.display_name, _made(human, path), [path.skill])
	for kind: Vocation in GameState.vocations():
		var given: Array = kind.skills.duplicate()
		given.append_array(kind.stand_ins)
		_try_kit(kind.display_name, _made(human, GameState.archetypes(kind)[0]), given)
	var aeron: Character = Character.template(&"aeron").copied()
	_try_kit("Aeron", aeron, aeron.signature)
	for id: StringName in HUMANS:
		var one: Character = Character.template(id).copied()
		var names: PackedStringArray = []
		for action: Action in one.signature:
			names.append("%s %d" % [action.display_name, action.cost])
		_expect(", ".join(names) == HUMANS[id], "%s's own three: %s" % [one.display_name,
				", ".join(names)])
		var first: Entity = _battle.formation.line_of(Entity.Team.ALLY)[0]
		var opener: Action = first.menu(Entity.ACTION_GROUP)[0]
		_refill(first)
		_battle.runner.push(opener.outcome(opener.orders(first, _battle)[0], _battle))
		_battle.runner.resolve_all()
		_try_kit(one.display_name, one, one.signature)
	_expect(_enacted == ACTIONS_TOTAL and _empowered == ACTIONS_TOTAL,
			"all %d Actions and Skills did something, and the empowered form of each: %d, %d"
			% [ACTIONS_TOTAL, _enacted, _empowered])
	print("KITS done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That the catalogue is whole: six archetypes a class, each with the bonus GAME.md gives and one
# Skill with an empowered form; each class two Skills at 1 and 2 Power and stand-in Actions at 1,
# 2 and 3; each race two Passives; and Foresight on the Oracle, the one archetype Passive written.
func _check_catalogue() -> void:
	for kind: Vocation in GameState.vocations():
		var paths: Array[Archetype] = GameState.archetypes(kind)
		_expect(paths.size() == 6, "%s has six archetypes" % kind.display_name)
		for path: Archetype in paths:
			var bonus: Attributes = path.bonus
			var total: int = bonus.strength + bonus.dexterity + bonus.intellect + bonus.psyche
			_expect(total == 4 and bonus.value(LEADS[kind.display_name]) >= 2,
					"%s: +4 in all, led by its class's attribute (%s)" % [path.display_name,
					bonus.line()])
			_expect(path.skill != null and path.skill.empowerable(),
					"%s: one Skill, %s, with an empowered form" % [path.display_name,
					path.skill.display_name if path.skill != null else "none"])
			var given: String = path.passive.display_name if path.passive != null else ""
			_expect(given == BUILT.get(path.display_name, ""),
					"%s passive: %s" % [path.display_name, given if not given.is_empty()
					else "none yet"])
		var costs: Array[int] = []
		for one: Action in kind.stand_ins:
			costs.append(one.cost)
		var prices: Array[int] = []
		for one: Action in kind.skills:
			prices.append(one.cost if one.empowerable() else -1)
		_expect(prices == [1, 2] and costs == [1, 2, 3], "%s: two Skills at %s Power, each "
				% [kind.display_name, prices] + "with an empowered form, and stand-in Actions "
				+ "at %s" % [costs])
	for key: String in RACES:
		var race: Race = load("res://characters/races/%s.tres" % key) as Race
		var named: PackedStringArray = []
		for rule: Passive in race.passives:
			named.append(rule.display_name)
		_expect(race.passives.size() == Race.PASSIVES and not named.has(""),
				"%s: two Passives, %s" % [race.display_name, ", ".join(named)])
	var mods: PackedStringArray = []
	for kind: Vocation in GameState.vocations():
		mods.append("%s %s" % [kind.display_name, kind.modifiers.line()])
	_expect(mods == PackedStringArray(["Warrior STR 2  DEX 2  INT 0  PSY 0",
			"Rogue STR 0  DEX 2  INT 2  PSY 0", "Wizard STR 0  DEX 0  INT 2  PSY 2",
			"Cleric STR 2  DEX 0  INT 0  PSY 2"]), "the classes add what GAME.md says: %s"
			% ", ".join(mods))
	pass

# That a kit has the shape GAME.md gives it: a Character's own Actions on one page and their
# Skills on another, four of each at most, with no Attack anywhere; three Skills with one
# archetype (the class's two and the archetype's), four with a second; the race's two Passives
# among theirs; and a Nightmare's actions all Actions.
func _check_shape() -> void:
	var human: Race = load("res://characters/races/human.tres") as Race
	var knight: Archetype = load("res://characters/archetypes/knight.tres") as Archetype
	var oracle: Archetype = load("res://characters/archetypes/oracle.tres") as Archetype
	var one: Character = _made(human, knight)
	var plain: Array[Action] = one.skills()
	_expect(one.actions().size() == 3 and plain.size() == 3 and plain[0] == knight.vocation.skills[0]
			and plain[2] == knight.skill, "a Character with one archetype: three Actions (the "
			+ "class's stand-ins), and three Skills, the class's two and the archetype's")
	one.archetypes.append(oracle)
	var names: PackedStringArray = []
	for rule: Passive in one.passives():
		names.append(rule.display_name)
	_expect(one.skills().size() == Character.SLOTS and one.skills()[3] == oracle.skill
			and names == PackedStringArray(["Adaptable", "Resourceful", "Mounted", "Foresight"]),
			"with a second: four Skills, and the race's two Passives beside the archetypes': %s"
			% ", ".join(names))
	var listed: PackedStringArray = []
	for action: Action in one.all_actions():
		listed.append(action.display_name)
	_expect(not listed.has("Attack") and listed.size() == 8 and one.all_actions().back() is Use,
			"nobody has an Attack: %s" % ", ".join(listed))
	var unit: Entity = _battle.formation.line_of(Entity.Team.ALLY)[1]
	var kept: Character = unit.character
	unit.character = one
	unit.rebuild()
	var husk: Entity = _battle.formation.line_of(Entity.Team.FOE)[0]
	_expect(unit.menu(Entity.ACTION_GROUP).size() == 3 and unit.menu(Entity.SKILL_GROUP).size() == 4
			and unit.menu(Entity.ITEM_GROUP).size() == 1 and Entity.GROUPS.size() == 3
			and husk.menu(Entity.ACTION_GROUP).size() == husk.all_actions().size()
			and husk.menu(Entity.SKILL_GROUP).is_empty(),
			"in a fight: a page of Actions, a page of Skills and the Item; a Nightmare's actions "
			+ "are all Actions")
	unit.character = kept
	unit.rebuild()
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
			and (gwynt.empowered as Ability).gathers == Ability.EVERY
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

# That every action's rules text, and its empowered form's, reads as whole sentences with its
# numbers filled in: never empty, no slot left in braces, and an authored template naming only
# the values an action has.
func _check_rules_text(folder: String) -> void:
	var read: int = 0
	var faults: PackedStringArray = []
	var sample: String = ""
	for file: String in _files_under(folder):
		var action: Ability = load(file) as Ability
		if action == null:
			continue
		var forms: Array[Ability] = [action]
		if action.empowered is Ability:
			forms.append(action.empowered as Ability)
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
	print("rules text of %d actions, e.g. %s" % [read, sample])
	_expect(read > 100 and faults.is_empty(), "every action's rules read as whole sentences: %s"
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

# Puts a Character in the first ally's place and runs each of the given actions, and the empowered
# form of each that has one.
func _try_kit(holder: String, one: Character, kit: Array) -> void:
	var unit: Entity = _battle.formation.line_of(Entity.Team.ALLY)[1]
	unit.character = one
	unit.stacks.clear()
	for condition: Condition in unit.worn():
		unit.lift(condition)
	unit.rebuild()
	for action: Variant in kit:
		_try_action(holder, unit, action as Action, false)
		if (action as Action).empowerable():
			_try_action(holder, unit, action as Action, true)
	pass

# That an action, or its empowered form, has a target, resolves to something, and applies without
# trouble. Every enemy is made whole first and given a few stacks, so an action that needs them on
# its target has them; one that hunts a Condition is given a foe wearing it; and the user is
# hurt and carries a stack, so a mend and a cleansing have something to do.
func _try_action(holder: String, unit: Entity, action: Action, empower: bool) -> void:
	_refill(unit)
	unit.wound(8)
	unit.add_stacks(&"poison", 1)
	var hunted: Condition = (action as Ability).hunts if action is Ability else null
	for foe: Entity in _battle.formation.line_of(Entity.Team.FOE):
		foe.life = foe.vitals().life
		foe.poise = foe.poise_most()
		foe.stacks.clear()
		for condition: Condition in foe.worn():
			foe.lift(condition)
		foe.add_stacks(&"bramble", 2)
		foe.add_stacks(&"bolt", 1)
		if hunted != null:
			foe.adorn(hunted, 0, 2)
	var orders: Array[Order] = action.orders(unit, _battle, empower)
	var called: String = action.display_name + (" (empowered)" if empower else "")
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

# Tops a unit's pools up, so an action is never refused for want of them.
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
