extends Node

# The roster and the Nightmares as they are authored: the twenty and the Dreamer, two of each
# race, each race starting on its Olrún's principium; every Character with starting attributes
# of eight points over a base of 1; and every Nightmare with Life and a temper to fight by.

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
	_check_sheets()
	_check_races()
	_check_nightmares()
	_check_faces()
	await _check_unmet()
	print("ROSTER done fails=%d" % _fails)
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

# That every sheet is whole: its race, and starting attributes of eight points over a base of
# 1.
func _check_sheets() -> void:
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
		_expect(one.race != null and one.race.resource_path.get_file().get_basename()
				== ROSTER[key] and spread == SPREAD_TOTAL and lowest >= 1
				and one.vitals().life > 0
				and one.vitals().energy == 1 + one.attributes().dexterity,
				"%s's sheet: %s, attributes %d (least %d), %d Life, %d Energy" % [key,
				ROSTER[key], spread, lowest, one.vitals().life, one.vitals().energy])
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
			and SkillTree.start_of(Character.template(&"dreamer")) == SkillTree.DREAM,
			"the Dreamer starts at the Dream, and cannot die")
	pass

# That every Nightmare has Life to lose and a temper of its own to fight by, with blows in it.
func _check_nightmares() -> void:
	for key: String in NIGHTMARES:
		var made: Nightmare = load("res://characters/nightmares/%s.tres" % key) as Nightmare
		_expect(made.life > 0 and made.temper != null and not made.temper.blows.is_empty()
				and FoeTemper.of(made) == made.temper,
				"%s has %d Life and a temper of its own, with %d blows" % [key, made.life,
				made.temper.blows.size() if made.temper != null else 0])
	pass

# A face is asked of the studio, which draws it from the model: the same picture for the
# same Character however often it is asked, another for another, each waiting to be drawn
# once (headless, none ever is), and asked for again when the look changes; someone not met
# is shown as a shape alone.
func _check_faces() -> void:
	var run: SaveData = GameState.new_run()
	var first: Character = run.roster[0]
	var second: Character = run.roster[1]
	var studio: PortraitStudio = PortraitStudio.standing()
	var waiting: int = studio.pending()
	var once: Texture2D = PortraitStudio.face_of(first)
	var again: Texture2D = PortraitStudio.face_of(first)
	var other: Texture2D = PortraitStudio.face_of(second)
	_expect(once != null and once == again and other != once
			and studio.pending() == waiting + 2 and once.get_size() == Vector2(
			PortraitStudio.SIDE, PortraitStudio.SIDE),
			"a face is one picture a Character, asked for once however often it is shown: "
			+ "%d waiting to be drawn" % studio.pending())
	first.look_changed.emit()
	_expect(studio.pending() == waiting + 2 and PortraitStudio.face_of(first) == once,
			"a look that changes asks for the same picture to be drawn again, not another")
	var known: Face = Face.of(first, 40.0)
	var hidden: Face = Face.of(second, 40.0, false)
	_expect(known.who == first and known.met and hidden.who == second and not hidden.met
			and known.custom_minimum_size == Vector2(40.0, 40.0),
			"a face shows who it is of, and someone not met as their shape alone")
	known.free()
	hidden.free()
	pass

# A fresh journey has met the three who set out; the Tower's roster lists them, to march or
# to stand down, and after them the eighteen still to meet, each a shape with nothing to
# press and nothing the focus can land on. Whoever joins leaves that list for the other.
func _check_unmet() -> void:
	var run: SaveData = GameState.new_run()
	var panel: PartyPanel = (load("res://interface/panels/party.tscn") as PackedScene) \
			.instantiate() as PartyPanel
	add_child(panel)
	await get_tree().process_frame
	panel.open(run)
	await get_tree().process_frame
	var unmet: int = 0
	var inert: bool = true
	for row: Node in panel.rows.get_children():
		if not row.name.begins_with("Unmet"):
			continue
		unmet += 1
		var face: Face = row.get_child(0) as Face
		inert = inert and face != null and not face.met \
				and row.find_children("*", "BaseButton", true, false).is_empty()
		for part: Node in row.find_children("*", "Control", true, false):
			inert = inert and (part as Control).focus_mode == Control.FOCUS_NONE
	_expect(run.roster.size() == SaveData.PARTY_SIZE and panel.rows.get_child_count() == 21
			and unmet == 18 and inert,
			"the roster lists the three met and, as shapes that cannot be chosen, the "
			+ "eighteen still to meet: %d rows, %d unmet" % [panel.rows.get_child_count(),
			unmet])
	var stranger: Character = GameState.cast()[5]
	var room: bool = run.recruit(stranger)
	var joined: Character = run.member(stranger.id)
	var other: Character = GameState.cast()[6]
	var swapped: bool = run.recruit(other, run.party()[1])
	panel.open(run)
	await get_tree().process_frame
	var left: int = 0
	for row: Node in panel.rows.get_children():
		left += 1 if row.name.begins_with("Unmet") else 0
	_expect(room and joined != null and not joined.in_party and swapped
			and run.member(other.id).in_party and run.party().size() == SaveData.PARTY_SIZE
			and not run.recruit(stranger) and left == 16 and joined.level == run.leader().level,
			"someone met with the party full waits at the Tower; one who takes a "
			+ "companion's place marches, that companion standing down; neither is met twice")
	panel.queue_free()
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
