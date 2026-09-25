extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")

var _fails: int = 0

# Runs the equipment, formula, save and world checks.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	_check_formulas()
	_check_slots()
	await _check_guard()
	_check_save()
	await _check_world()
	print("GEAR done fails=%d" % _fails)
	get_tree().quit()
	pass

# The named deed among a Character's own.
func _deed(one: Character, called: String) -> Action:
	for deed: Action in one.deeds():
		if deed.display_name == called:
			return deed
	return null

# A Character's deeds as one readable line.
func _names(one: Character) -> String:
	var bits: PackedStringArray = []
	for deed: Action in one.deeds():
		bits.append(deed.display_name)
	return ",".join(bits)

# That damage and guard come out of the authored formulas as expected.
func _check_formulas() -> void:
	var evan: Character = Character.template(&"evan").copied()
	var trev: Character = Character.template(&"trevelyan").copied()
	var gwen: Character = Character.template(&"sharona").copied()
	print("evan ", _names(evan), "   trevelyan ", _names(trev))
	_expect(_names(evan).begins_with("Heavy Blade,Move"), "Evan attacks with his one armament")
	_expect(_names(trev).begins_with("Light Bow,Light Blade,Move"), "one attack per armament")
	var heavy: Attack = _deed(evan, "Heavy Blade") as Attack
	_expect(heavy.harm == 21 and heavy.cost == 4 and heavy.reach == Action.Reach.MELEE,
			"heavy melee: 8 + (6 + 4 + 2 + 1) = 21 for 4 energy: %d" % heavy.harm)
	var bow: Attack = _deed(trev, "Light Bow") as Attack
	_expect(bow.harm == 8 and bow.cost == 2 and bow.reach == Action.Reach.RANGED,
			"light long: 2 + (5 + 0 + 0 + 1) = 8 for 2 energy: %d" % bow.harm)
	var blade: Attack = _deed(trev, "Light Blade") as Attack
	_expect(blade.harm == 10, "light melee adds the melee 2: %d" % blade.harm)
	evan.armaments[0].tier = 2
	_expect((_deed(evan, "Heavy Blade") as Attack).harm == 34, "tier multiplies the bonus: 34")
	evan.armaments[0].tier = 1
	evan.level = 3
	_expect((_deed(evan, "Heavy Blade") as Attack).harm == 23, "level adds to the bonus: 23")
	_expect(Character.template(&"evan").armaments[0].tier == 1, "the template's item is untouched")
	_expect(gwen.guard() == 8 and gwen.vitals().guard == 8, "medium armor: 2 + (5 + 1) = 8")
	_expect(trev.guard() == 8, "light armor reads Dexterity: 2 + (5 + 1) = 8")
	_expect(evan.guard() == 0, "no armor, no guard outside battle")
	var plate: Item = Item.of(load("res://items/library/heavy_armor.tres") as Article)
	gwen.equip(plate)
	_expect(gwen.guard() == 15, "heavy armor: 4 + (5 × 2 + 1) = 15: %d" % gwen.guard())
	_expect(gwen.skill(Skills.Kind.FINESSE) == -3 and gwen.skill(Skills.Kind.REFLEX) == 2,
			"heavy armor costs 5 Finesse and nothing else")
	var bare: Character = Character.template(&"evan").copied()
	bare.strip(bare.armaments[0])
	var fist: Attack = _deed(bare, "Unarmed") as Attack
	_expect(fist != null and fist.harm == 6 and fist.cost == 2, "unarmed hits for Strength")
	pass

# That equipping fills the right slot and bags whatever it displaces.
func _check_slots() -> void:
	var run: SaveData = GameState.new_run()
	var store: Inventory = run.inventory
	_expect(store.items.size() == 1 and store.items[0].count == 2,
			"the journey starts with 2 potions")
	var potion: Article = load("res://items/library/life_potion.tres") as Article
	store.add(potion, 1, 2)
	_expect(store.items.size() == 1 and store.holds(potion) == 4, "potions stack")
	var sip: Item = store.remove(store.items[0])
	_expect(sip.count == 1 and store.holds(potion) == 3, "taking one splits the stack")
	var fresh: SaveData = GameState.new_run()
	_expect(fresh.inventory.holds(potion) == 2, "the start journey is not written through")
	var bow: Article = load("res://items/library/medium_bow.tres") as Article
	store.add(bow, 1, 2)
	_expect(store.fitting(Article.Slot.ARMAMENT).size() == 2, "gear never stacks")
	var trev: Character = run.member(&"trevelyan")
	var third: Item = store.fitting(Article.Slot.ARMAMENT)[0]
	_expect(run.equip(trev, third), "equip from the inventory")
	_expect(trev.armaments.size() == 2 and trev.armaments.has(third), "two armaments at most")
	_expect(store.holds(load("res://items/library/light_blade.tres") as Article) == 1,
			"the displaced armament returns to the inventory")
	var armor: Item = trev.armor
	_expect(run.unequip(trev, armor) and trev.armor == null and store.items.has(armor),
			"unequip returns the armor")
	_expect(run.bearer_of(third) == trev and run.bearer_of(armor) == null, "bearer lookup")
	_expect(not run.equip(trev, store.items[0]) or store.items[0].slot() != Article.Slot.NONE,
			"a potion cannot be equipped")
	pass

# That armor weight, penalties and tiers all reach the final Guard number.
func _check_guard() -> void:
	GameState.save_data = null
	GameState.battle_request = null
	var battle: Battle = BATTLE.instantiate() as Battle
	get_tree().root.add_child(battle)
	await _frames(4)
	var husk: Entity = null
	var evan: Entity = null
	var gwen: Entity = null
	var mage: Entity = null
	for unit: Entity in battle.units():
		if unit.nightmare != null and unit.nightmare.display_name == "Husk":
			husk = unit
		elif unit.character != null and unit.character.id == &"evan":
			evan = unit
		elif unit.character != null and unit.character.id == &"sharona":
			gwen = unit
		elif unit.character != null and unit.character.id == &"dreamer":
			mage = unit
	var heavy: OffensiveAction = null
	for deed: Action in evan.deeds():
		if deed.display_name == "Heavy Blade":
			heavy = deed as OffensiveAction
	var blow: Hit = heavy.blow_on(evan, husk)
	_expect(husk.guard() == 2 and blow.amount == 19, "a husk's 2 guard takes 21 to 19: %d" %
			blow.amount)
	_expect(blow.crit_amount() == 30, "a crit scales the hit, then guard: %d" % blow.crit_amount())
	var claw: OffensiveAction = husk.deeds()[0] as OffensiveAction
	_expect(claw.blow_on(husk, gwen).amount == 0, "a husk's claw of 6 breaks on 8 guard: %d" %
			claw.blow_on(husk, gwen).amount)
	_expect(claw.blow_on(husk, evan).amount == 1, "Fortress: no armor, still 5 guard")
	var tiny: Hit = Hit.upon(gwen, husk, 4, gwen.guard())
	_expect(tiny.amount == 0, "guard above the hit leaves 0, never healing")
	var before: int = gwen.life
	gwen.wound(tiny.amount)
	_expect(gwen.life == before, "and nothing is lost")
	_expect(evan.deeds() == evan.deeds() and evan.deeds()[0] is Attack,
			"a unit's deeds are stable across calls")
	_expect(mage.guard() == 4, "the Mage's light armor: 2 + (1 + 1) = 4")
	get_tree().root.remove_child(battle)
	battle.queue_free()
	await _frames(2)
	pass

# That a run round-trips through a save and back unchanged.
func _check_save() -> void:
	GameState.start_run(GameState.new_run())
	var run: SaveData = GameState.save_data
	run.inventory.currency = 72
	run.inventory.add(load("res://items/library/grenade.tres") as Article, 1, 3)
	var evan: Character = run.member(&"evan")
	evan.armaments[0].tier = 3
	run.inventory.add(load("res://items/library/charm.tres") as Article)
	var charm: Item = run.inventory.fitting(Article.Slot.AMULET)[0]
	run.equip(evan, charm)
	var before: String = _sketch(run)
	GameState.slot = 3
	GameState.save()
	GameState.save_data = null
	_expect(GameState.load_slot(3), "recalled")
	print("before ", before)
	print("after  ", _sketch(GameState.save_data))
	_expect(_sketch(GameState.save_data) == before, "sora, stacks, tiers and slots round-trip")
	SaveManager.delete(3)
	pass

# A run flattened to one string, so two runs can be compared for equality.
func _sketch(run: SaveData) -> String:
	var bits: PackedStringArray = ["s%d" % run.inventory.currency]
	for item: Item in run.inventory.items:
		bits.append(item.title())
	for one: Character in run.roster:
		var worn: PackedStringArray = []
		for item: Item in one.equipped():
			worn.append(item.title())
		bits.append("%s[%s]" % [one.display_name, ",".join(worn)])
	return " ".join(bits)

# That a fight met in the world stages, resolves and hands the sands back.
func _check_world() -> void:
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(8)
	var world: Overworld = get_tree().current_scene as Overworld
	var hero: PlayerBody = world.player
	var relic: Pickup = world.actors.get_node("Relic2") as Pickup
	hero.global_position = relic.global_position
	await _frames(6)
	var store: Inventory = GameState.save_data.inventory
	_expect(store.fitting(Article.Slot.ARMOR).size() == 1 and store.currency == 0,
			"a relic goes into the inventory, not the purse")
	PauseMenu.open()
	await _frames(2)
	_expect(PauseMenu.active and get_tree().paused, "pause holds the game")
	PauseMenu._show_tab(&"party")
	await _frames(1)
	var sheet: SheetTab = PauseMenu._find(&"party") as SheetTab
	_expect(sheet.grid.get_child_count() == GameState.save_data.roster.size() - 1,
			"the party page grids the whole roster")
	PauseMenu._show_tab(&"stores")
	await _frames(1)
	var page: InventoryTab = PauseMenu._find(&"stores") as InventoryTab
	var borne: int = 0
	for one: Character in GameState.save_data.party():
		borne += one.equipped().size()
	_expect(page.rows.get_child_count() == store.items.size() + borne,
			"the inventory lists what is kept and what is worn: %d of %d" % [
			page.rows.get_child_count(), store.items.size() + borne])
	_expect(page.tabs.get_child_count() == InventoryTab.FILTER_NAMES.size() and page.filter
			== InventoryTab.Filter.ALL, "under pockets to sort it by")
	page.cycle(1)
	await _frames(1)
	var arms: int = 0
	for item: Item in store.items:
		if item.article is Armament:
			arms += 1
	for one: Character in GameState.save_data.party():
		for item: Item in one.equipped():
			if item.article is Armament:
				arms += 1
	_expect(page.filter == InventoryTab.Filter.ARMAMENT and page.rows.get_child_count() == arms,
			"and turning a pocket shows only those: %d" % page.rows.get_child_count())
	page.cycle(-1)
	await _frames(1)
	var gwen: Character = GameState.save_data.member(&"sharona")
	page._shown = gwen
	page.refresh(GameState.save_data)
	await _frames(1)
	_expect(page.bust.sitting == gwen and page.worn.get_child_count() == gwen.equipped().size(),
			"the chosen marcher stands beside it in what they wear")
	var plate: Item = store.fitting(Article.Slot.ARMOR)[0]
	GameState.save_data.equip(gwen, plate)
	page.refresh(GameState.save_data)
	await _frames(1)
	_expect(gwen.armor == plate and store.fitting(Article.Slot.ARMOR).size() == 1,
			"handing plate to Sharona swaps her medium armor into the inventory")
	GameState.save_data.unequip(gwen, plate)
	page.refresh(GameState.save_data)
	await _frames(1)
	_expect(gwen.armor == null and store.fitting(Article.Slot.ARMOR).size() == 2,
			"and back again")
	PauseMenu._show_tab(&"journal")
	await _frames(1)
	var journal: JournalTab = PauseMenu._find(&"journal") as JournalTab
	_expect(journal.note.text.contains("Day 1") and journal.rows.get_child_count() == 1,
			"the journal waits for its first quest")
	PauseMenu.close()
	await _frames(2)
	var pack: EnemyGroup = world.actors.get_node("Pack1") as EnemyGroup
	hero.global_position = world.terrain.ground_at(pack.global_position
			- Vector3(pack.trigger_range - 1.0, 0.0, 0.0))
	var waited: int = 0
	while world.battle == null and waited < 600:
		await _frames(1)
		waited += 1
	await _frames(30)
	var battle: Battle = world.battle
	PauseMenu.open()
	await _frames(2)
	PauseMenu._show_tab(&"system")
	await _frames(1)
	var system: SystemTab = PauseMenu._find(&"system") as SystemTab
	var slot_row: HBoxContainer = system.files.get_child(0) as HBoxContainer
	_expect((slot_row.get_child(1) as Button).disabled
			and (slot_row.get_child(2) as Button).disabled,
			"a battle can be neither saved nor loaded over")
	PauseMenu.close()
	await _frames(2)
	await _autoplay(battle)
	print("won %s sora %d rounds %d" % [GameState.result.won, GameState.result.currency,
			GameState.result.rounds])
	_expect(GameState.result.won and GameState.result.currency == 16,
			"victory pays the pack's 8 Sora and 4 from each husk: %d" % GameState.result.currency)
	_expect(store.currency == GameState.result.currency, "the journey banks it")
	_expect(GameState.save_data.raise_cost() == 32, "raising the tower costs 32 Sora")
	pass

# Plays a battle out headlessly, to prove nothing errors mid-fight.
func _autoplay(battle: Battle) -> void:
	battle.cycle.rush()
	var tactics: Tactics = load("res://battle/tactics/brute.tres") as Tactics
	var frames: int = 0
	while not battle.cycle.current_state is PhaseFinish and frames < 30000:
		await _frames(1)
		frames += 1
		if battle.hud.prompt.visible and battle.reply < 0:
			battle.answer(true)
			continue
		if not battle.cycle.current_state is PhasePlayer or battle.runner.busy():
			continue
		var plan: Outcome = tactics.plan(battle.cycle.current, battle)
		if plan == null:
			battle.controller.passed.emit()
		else:
			battle.runner.push(plan)
	pass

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
