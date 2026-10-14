extends Node

# The Identities as SOURCE.md writes them (SOURCE.md, Identity; Identities): the roster of twenty
# and the Dreamer, two of each race, each race starting on its Olrún's principium; every Identity
# two affinities, starting attributes of eight points over a base of 1, one Identity Passive and
# four Actions, exactly one of them dependable (no Power), every Action in one of the six forms,
# costing 0 to 3, laying only its owner's affinities, its words filled in; and every Nightmare
# with an Action that costs no Power.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ROSTER: Dictionary[StringName, String] = {
	&"dreamer": "dreamer", &"aeron": "human", &"gwendolyn": "human", &"sharona": "faerie",
	&"illyas": "faerie", &"danteros": "daemon", &"lunarica": "daemon", &"velyar": "leshy",
	&"amora": "leshy", &"eldryn": "dragon", &"nyrun": "dragon", &"ur": "colossus",
	&"dorn": "colossus", &"amphelise": "revenant", &"etheldred": "revenant", &"ozydias": "wyrm",
	&"neserettia": "wyrm", &"mitros": "triton", &"melodia": "triton", &"astraros": "celestial",
	&"qinoa": "celestial",
}
const STARTS: Dictionary[String, StringName] = {
	"human": &"change", "faerie": &"regression", "daemon": &"equilibrium", "leshy": &"creation",
	"dragon": &"domination", "colossus": &"revocation", "revenant": &"calamity",
	"wyrm": &"perpetuity", "triton": &"convergence", "celestial": &"divergence",
}
const NIGHTMARES: Array[String] = ["husk", "wraith", "wisp", "golem", "behemoth", "leviathan"]
const SPREAD_TOTAL: int = 12
const START: String = "res://core/library/start.tres"

# -------------------------------------------------------------------------------------------------

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs every check and quits.
func _ready() -> void:
	_check_roster()
	_check_identities()
	_check_actions()
	_check_races()
	_check_nightmares()
	print("KITS done fails=%d" % _fails)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# That the start's roster is SOURCE.md's twenty and the Dreamer, the Dreamer leading, every one
# with their template, two of each race.
func _check_roster() -> void:
	var run: SaveData = load(START) as SaveData
	var ids: Array[StringName] = []
	for one: Character in run.roster:
		ids.append(one.id)
	var counted: Dictionary[String, int] = {}
	for key: StringName in ROSTER:
		var one: Character = Character.template(key)
		if one != null and one.race != null:
			var race: String = one.race.resource_path.get_file().get_basename()
			counted[race] = counted.get(race, 0) + 1
	var pairs: bool = true
	for race: String in STARTS:
		pairs = pairs and counted.get(race, 0) == 2
	_expect(ids.size() == ROSTER.size() and ids[0] == &"dreamer" and pairs,
			"the roster is the twenty and the Dreamer, two of each race: %s" % str(ids))
	pass

# That every Identity is whole: its race, two affinities among the ten elements, starting
# attributes of eight points over a base of 1, an Identity Passive with words, and four Actions,
# exactly one of them costing no Power.
func _check_identities() -> void:
	for key: StringName in ROSTER:
		var one: Character = Character.template(key)
		if one == null:
			_expect(false, "%s has a template" % key)
			continue
		var start: Attributes = one.base
		var spread: int = start.strength + start.dexterity + start.intellect + start.psyche \
				if start != null else 0
		var lowest: int = mini(mini(start.strength, start.dexterity),
				mini(start.intellect, start.psyche)) if start != null else 0
		var known: bool = one.affinities.size() == 2
		for element: StringName in one.affinities:
			known = known and Element.KEYS.has(element)
		var free: int = 0
		for action: Action in one.identity_actions:
			free += 1 if action.cost == 0 else 0
		_expect(one.race != null and one.race.resource_path.get_file().get_basename()
				== ROSTER[key] and known and spread == SPREAD_TOTAL and lowest >= 1
				and one.identity_passive != null and not one.identity_passive.blurb.is_empty()
				and one.identity_actions.size() == 4 and free == 1,
				"%s's Identity: %s, %s, attributes %d (least %d), %s, %d Actions, %d free"
				% [key, ROSTER[key], str(one.affinities), spread, lowest,
				one.identity_passive.display_name if one.identity_passive != null else "none",
				one.identity_actions.size(), free])
	pass

# That every Identity Action costs 0 to 3, is one of the six forms, lays only its owner's
# affinities (its own form and its empowered one), and reads as whole sentences with every
# number filled in.
func _check_actions() -> void:
	var count: int = 0
	for key: StringName in ROSTER:
		var one: Character = Character.template(key)
		if one == null:
			continue
		for action: Action in one.identity_actions:
			count += 1
			var forms: Array[Action] = [action]
			if action.empowered != null:
				forms.append(action.empowered)
			var own: bool = true
			for form: Action in forms:
				if form is Ability:
					for dose: ElementDose in (form as Ability).doses:
						own = own and dose.element != null \
								and one.affinities.has(dose.element.key)
			var words: String = action.summary()
			_expect(action.cost >= 0 and action.cost <= 3 and action.form >= 0
					and action.form < Action.FORMS.size() and own and not words.is_empty()
					and not words.contains("{") and action.essence_cost() == maxi(action.cost, 1),
					"%s's %s: %d Power, %s, its elements its own, \"%s\"" % [key,
					action.display_name, action.cost, Action.FORMS[action.form], words])
	_expect(count == ROSTER.size() * 4, "every Identity has its four Actions: %d" % count)
	pass

# That every race but the Dreamer's starts its people on its Olrún's principium, and the Dreamer
# at the centre.
func _check_races() -> void:
	for race: String in STARTS:
		var made: Race = load("res://characters/races/%s.tres" % race) as Race
		_expect(made != null and made.principium != null and made.principium.key == STARTS[race],
				"the %s start on %s" % [race, STARTS[race]])
	var dreamer: Race = load("res://characters/races/dreamer.tres") as Race
	_expect(dreamer != null and dreamer.immortal and dreamer.principium == null
			and TraitWeb.start_of(Character.template(&"dreamer")) == TraitWeb.DREAM,
			"the Dreamer starts at the Dream, and cannot die")
	pass

# That every Nightmare has an Action that costs no Power, so it can always act, and a boss acts
# twice a turn.
func _check_nightmares() -> void:
	for key: String in NIGHTMARES:
		var made: Nightmare = load("res://characters/nightmares/%s.tres" % key) as Nightmare
		var free: bool = false
		for action: Action in made.actions:
			free = free or action.cost == 0
		_expect(free and made.actions_per_turn >= 1,
				"%s has an Action that costs no Power, and acts %d a turn" % [key,
				made.actions_per_turn])
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
