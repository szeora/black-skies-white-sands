extends Node

# Progression (GAME.md, Progression and Attributes): experience is the party's, and every
# Character owes the levels it buys, taken when the player chooses; a level is a point put into
# one attribute, a trait when the tree offers one, and at the fifth any second archetype; the cap
# is ten; and the Tonic of Rebirth gives it all back to be chosen again, class included.

var _fails: int = 0

# Runs every levelling check on a fresh journey.
func _ready() -> void:
	await _frames(2)
	GameState.start_run(GameState.new_run())
	var run: SaveData = GameState.save_data
	for id: StringName in [&"aeron", &"wyn", &"mora", &"vedomar", &"veyrath"]:
		run.recruit(Character.template(id))
	_check_experience(run)
	_check_level_up(run)
	_check_second_path(run)
	_check_traits(run)
	_check_cap(run)
	_check_rebirth(run)
	await _check_page(run)
	print("LEVELS done fails=%d" % _fails)
	get_tree().quit()
	pass

# -------------------------------------------------------------------------------------------------

# That experience buys party levels, and every Character, marching or not, owes them.
func _check_experience(run: SaveData) -> void:
	_expect(run.party_level() == 1, "a journey starts at level 1")
	run.experience = 100
	_expect(run.party_level() == 2 and run.toward() == 0, "100 experience buys level 2")
	run.experience = 250
	_expect(run.party_level() == 2 and run.toward() == 150, "and 200 more the third: %d toward"
			% run.toward())
	run.experience = 300
	var bench: Character = run.member(&"veyrath")
	_expect(not bench.in_party and run.pending(bench) == 2 and run.pending(run.leader()) == 2,
			"levels are synchronised: the one at the tower owes them too")
	pass

# That a level is a point into the chosen attribute, and Life grows with it.
func _check_level_up(run: SaveData) -> void:
	var aeron: Character = run.member(&"aeron")
	var life: int = aeron.vitals().life
	var dex: int = aeron.attributes().dexterity
	aeron.level_up(Attributes.Kind.DEXTERITY)
	_expect(aeron.level == 2 and aeron.attributes().dexterity == dex + 1,
			"a level puts a point into the attribute chosen")
	_expect(aeron.vitals().life == life + 10 + aeron.attributes().strength,
			"and Life grows by 10 and Strength: %d" % aeron.vitals().life)
	_expect(run.pending(aeron) == 1, "one level still owed")
	pass

# That the fifth level brings a second archetype, chosen freely from all of them, kit and all.
func _check_second_path(run: SaveData) -> void:
	run.experience = 1000
	var aeron: Character = run.member(&"aeron")
	while aeron.level < 4:
		aeron.level_up(Attributes.Kind.STRENGTH)
	_expect(aeron.second_path_due(), "the fifth level brings a second archetype")
	var mage: Archetype = load("res://characters/archetypes/mage.tres") as Archetype
	var intellect: int = aeron.attributes().intellect
	aeron.level_up(Attributes.Kind.STRENGTH, null, mage)
	var names: PackedStringArray = []
	for action: Action in aeron.all_actions():
		names.append(action.display_name)
	_expect(aeron.archetypes.size() == 2 and aeron.archetypes[1] == mage,
			"a Warrior may take a Wizard's archetype")
	_expect(aeron.attributes().intellect == intellect + 4 and names.has("Prism")
			and aeron.skills().size() == Character.SLOTS,
			"with its bonus and its Skill, their fourth: %s" % names)
	pass

# That a trait tree, when it offers one, is chosen from at the level and kept.
func _check_traits(run: SaveData) -> void:
	var wyn: Character = run.member(&"wyn")
	_expect(wyn.choices().is_empty(), "the placeholder trees offer no traits yet")
	var tree: TraitTree = TraitTree.new()
	var gift: Trait = Trait.new()
	gift.key = &"probe"
	gift.display_name = "Probe Trait"
	gift.level = 2
	gift.boon = Attributes.rolled(0, 0, 0, 1)
	var roll: Array[Trait] = [gift]
	tree.traits = roll
	wyn.tree = tree
	_expect(wyn.choices() == roll, "a tree's trait is offered at its level")
	var psyche: int = wyn.attributes().psyche
	wyn.level_up(Attributes.Kind.PSYCHE, gift)
	_expect(wyn.traits.has(gift) and wyn.attributes().psyche == psyche + 2,
			"and taken with the level, the point and the trait both counting")
	pass

# That the cap holds at ten.
func _check_cap(run: SaveData) -> void:
	run.experience = 999999
	_expect(run.party_level() == Character.LEVEL_CAP, "the party level stops at ten")
	var mora: Character = run.member(&"mora")
	for index: int in range(20):
		mora.level_up(Attributes.Kind.DEXTERITY)
	_expect(mora.level == 10 and mora.points.dexterity == 9,
			"a Character stops at ten, with nine points taken")
	pass

# That the Tonic of Rebirth unmakes every level's choice and lets the class and archetype be
# chosen again, the levels owed once more.
func _check_rebirth(run: SaveData) -> void:
	var aeron: Character = run.member(&"aeron")
	aeron.rings.clear()
	var cleric: Vocation = load("res://characters/vocations/cleric.tres") as Vocation
	var monk: Archetype = load("res://characters/archetypes/monk.tres") as Archetype
	aeron.reborn(cleric, monk)
	_expect(aeron.level == 1 and aeron.points == null and aeron.archetypes == [monk]
			and aeron.vocation == cleric, "reborn: level 1, a Cleric Monk, every point returned")
	_expect(run.pending(aeron) == 9, "with nine levels to take again: %d" % run.pending(aeron))
	var names: PackedStringArray = []
	for one: Action in aeron.skills():
		names.append(one.display_name)
	_expect(names == PackedStringArray(["Mend", "Absolve", "Open Palm"]),
			"and the Cleric's Skills with the Monk's: %s" % names)
	pass

# That the Party page offers an owed level as a choice of attribute and takes it.
func _check_page(run: SaveData) -> void:
	get_tree().change_scene_to_file("res://world/tower/tower.tscn")
	await _frames(10)
	PauseMenu.open_page(&"party")
	await _frames(2)
	var sheet: SheetTab = PauseMenu.find_child("Sheet", true, false) as SheetTab
	if sheet == null:
		_expect(false, "the Party page is there")
		return
	PauseMenu._show_tab(&"party")
	sheet.show_member(run.member(&"vedomar"))
	await _frames(2)
	var take: Button = null
	var intellect: Button = null
	for child: Node in sheet.levels.find_children("*", "Button", true, false):
		var pip: Button = child as Button
		if pip.text.begins_with("Take level"):
			take = pip
		elif pip.text == "+1 Intellect":
			intellect = pip
	_expect(take != null and take.disabled and intellect != null,
			"an owed level waits on a point to be chosen")
	if take == null or intellect == null:
		return
	intellect.pressed.emit()
	await _frames(2)
	for child: Node in sheet.levels.find_children("*", "Button", true, false):
		if (child as Button).text.begins_with("Take level"):
			take = child as Button
	_expect(not take.disabled, "then it can be taken")
	var vedomar: Character = run.member(&"vedomar")
	take.pressed.emit()
	await _frames(2)
	_expect(vedomar.level == 2 and vedomar.points.intellect == 1, "and the page takes it")
	PauseMenu.close()
	pass

# -------------------------------------------------------------------------------------------------

# Waits a number of frames.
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
