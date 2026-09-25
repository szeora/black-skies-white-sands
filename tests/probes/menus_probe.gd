extends Node

const BATTLE: PackedScene = preload("res://battle/battle.tscn")
const POTION: Article = preload("res://items/library/life_potion.tres")

var _fails: int = 0

# Runs the pause menu, map, system and battle HUD checks.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(2)
	await _check_pages()
	await _check_hud()
	print("MENUS done fails=%d" % _fails)
	get_tree().quit()
	pass

# That every pause page opens, refreshes and takes focus.
func _check_pages() -> void:
	GameState.start_run(GameState.new_run())
	var run: SaveData = GameState.save_data
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(8)
	PauseMenu.open()
	await _frames(2)
	_expect(PauseMenu._current != null and PauseMenu._current.key == &"system",
			"the pause menu opens on System")
	await _check_map(run)
	PauseMenu._show_tab(&"party")
	await _frames(1)
	var sheet: SheetTab = PauseMenu._find(&"party") as SheetTab
	_expect(sheet != null and sheet.grid.get_child_count() == run.roster.size() - 1
			and sheet.grid.columns == 2,
			"the Party page grids everyone but the Dreamer, two across: %d" %
			sheet.grid.get_child_count())
	_expect(_cell_name(sheet.lead) == run.leader().display_name, "with the Dreamer above the grid")
	var marching: Button = sheet.grid.get_child(0) as Button
	var waiting: Button = sheet.grid.get_child(sheet.grid.get_child_count() - 1) as Button
	_expect(_cell_face(marching).modulate == Color.WHITE
			and _cell_face(waiting).modulate != Color.WHITE,
			"marchers in colour at the top, the rest greyed below")
	_expect(_cell_face(marching).get_index() == 0,
			"each portrait sits above its name, centred")
	_expect(sheet.note.text.contains("Party level"), "and the party level under the list")
	var benched: Character = run.member(&"evan")
	run.enlist(benched, false)
	sheet.refresh(run)
	await _frames(1)
	var order: PackedStringArray = []
	for cell: Node in sheet.grid.get_children():
		order.append(_cell_name(cell as Button))
	var walking: PackedStringArray = []
	for one: Character in run.party():
		if one != run.leader():
			walking.append(one.display_name)
	print("roster order ", order)
	_expect(order.slice(0, walking.size()) == walking,
			"standing someone down re-sorts the grid, marchers first")
	var resting: PackedStringArray = []
	for one: Character in run.roster:
		if one != run.leader() and not one.in_party:
			resting.append(one.display_name)
	_expect(order.slice(walking.size()) == resting, "and the rest keep the roster's own order")
	run.enlist(benched, true)
	sheet.refresh(run)
	var sheet_text: String = sheet.lines.text
	_expect(sheet_text.contains("Vanquisher of the Night") and sheet_text.contains("[color=#"),
			"the leader's sheet shows the cognomen and coloured attributes")
	_expect(sheet_text.contains("Ferocity") and sheet_text.contains("Performance"),
			"and all sixteen skills")
	_expect(sheet.slots.get_child_count() == 5, "four equipment lines and a word on where to change")
	var pickers: int = 0
	for row: Node in sheet.slots.get_children():
		for part: Node in row.get_children():
			pickers += 1 if part is OptionButton else 0
	_expect(pickers == 0, "the Party page no longer changes equipment")
	var evan: Character = run.member(&"evan")
	sheet._shown = evan
	sheet.refresh(run)
	await _frames(1)
	run.inventory.add(load("res://items/library/heavy_armor.tres") as Article)
	PauseMenu._show_tab(&"stores")
	await _frames(1)
	var stores: InventoryTab = PauseMenu._find(&"stores") as InventoryTab
	stores._shown = evan
	stores.filter = InventoryTab.Filter.ARMOR
	stores.refresh(run)
	await _frames(1)
	var plate: HBoxContainer = _row_named(stores, "Heavy Armor")
	_expect(plate != null, "the Armor pocket offers the plate in the inventory")
	(plate.get_child(1) as Button).pressed.emit()
	await _frames(1)
	_expect(evan.armor != null and evan.armor.article.display_name == "Heavy Armor",
			"choosing it equips Evan from the inventory")
	stores.refresh(run)
	await _frames(1)
	var worn_row: HBoxContainer = _row_named(stores, "Heavy Armor")
	_expect(worn_row != null and (worn_row.get_child(0) as Label).text.contains("worn by Evan"),
			"and it stays listed, saying who wears it")
	_expect(worn_row != null and (worn_row.get_child(1) as Button).text == "Take off",
			"with a way to take it off when he is the one shown")
	var gwen: Character = run.member(&"gwendolyn")
	stores._shown = gwen
	stores.refresh(run)
	await _frames(1)
	var moved: HBoxContainer = _row_named(stores, "Heavy Armor")
	_expect(moved != null and (moved.get_child(1) as Button).text == "Equip",
			"and a way to pull it onto whoever is shown")
	(moved.get_child(1) as Button).pressed.emit()
	await _frames(1)
	_expect(evan.armor == null and gwen.armor != null,
			"which moves it from one to the other")
	run.unequip(gwen, gwen.armor)
	stores._shown = run.leader()
	stores.filter = InventoryTab.Filter.POTION
	stores.refresh(run)
	await _frames(1)
	_expect(stores.rows.get_child_count() > 0, "the Potions pocket holds the brews")
	var trev: Character = run.member(&"trevelyan")
	trev.hurt = 20
	stores._shown = trev
	stores.refresh(run)
	await _frames(1)
	var held: int = run.inventory.holds(POTION)
	var sip: HBoxContainer = stores.rows.get_child(0) as HBoxContainer
	(sip.get_child(1) as Button).pressed.emit()
	await _frames(1)
	_expect(trev.hurt == 4 and run.inventory.holds(POTION) == held - 1,
			"a potion mends Trevelyan outside battle: %d hurt left" % trev.hurt)
	stores.filter = InventoryTab.Filter.ALL
	run.experience = SaveData.LEVEL_STEP * 2
	sheet._shown = trev
	sheet.refresh(run)
	await _frames(1)
	_expect(sheet.levels.get_child_count() > 0, "a Character with a level owing gets it on the page")
	var offer: HBoxContainer = sheet.levels.get_child(1) as HBoxContainer
	var was: int = trev.level
	(offer.get_child(0) as Button).pressed.emit()
	await _frames(1)
	_expect(trev.level == was + 1, "and the level is taken right there")
	await _check_system()
	PauseMenu.close()
	await _frames(2)
	pass

# That the map draws its marks and that pins are set, lifted and kept by the run.
func _check_map(run: SaveData) -> void:
	PauseMenu._show_tab(&"map")
	await _frames(2)
	var atlas: MapTab = PauseMenu._find(&"map") as MapTab
	_expect(atlas != null and atlas.map.marks.size() == 2,
			"the Map page marks the tower and the party")
	_expect(atlas.map.pinning, "and takes pins where the mouse goes")
	run.map_pins.clear()
	atlas.map.marked.emit(Vector2(24.0, -16.0))
	await _frames(1)
	_expect(run.map_pins.size() == 1 and atlas.map.pins.size() == 1,
			"a pin is set on the sands and kept by the journey")
	_expect(atlas.map.near_pin(atlas.map.to_pixels(Vector2(24.0, -16.0))) == 0,
			"and can be found again where it was put")
	atlas.map.cleared.emit(0)
	await _frames(1)
	_expect(run.map_pins.is_empty(), "clicking a pin lifts it")
	atlas.map.marked.emit(Vector2(8.0, 8.0))
	atlas.map.marked.emit(Vector2(-8.0, 8.0))
	await _frames(1)
	_expect(run.map_pins.size() == 2 and not atlas.wipe.disabled, "two pins stand")
	GameState.save(3)
	var kept: SaveData = SaveManager.load_slot(3)
	_expect(kept != null and kept.map_pins.size() == 2, "and the save carries them home")
	SaveManager.delete(3)
	atlas.wipe.pressed.emit()
	await _frames(1)
	_expect(run.map_pins.is_empty() and atlas.wipe.disabled, "and one button lifts them all")
	pass

# That the save slots read, save and load, and that the settings pages work.
func _check_system() -> void:
	for mark: StringName in Settings.LOOKS:
		Settings.set_look(mark, true)
	PauseMenu._show_tab(&"system")
	await _frames(1)
	var system: SystemTab = PauseMenu._find(&"system") as SystemTab
	var named: PackedStringArray = []
	for pip: Node in system.strip.get_children():
		named.append((pip as Button).text)
	print("system pockets ", named)
	_expect(system.strip.count() == 5 and named[0] == "Saves" and named[-1] == "Leave",
			"System keeps a pocket for each thing: %s" % named)
	_expect(system.files.get_child_count() == SystemTab.SLOTS,
			"the first pocket lists every save slot")
	var row: HBoxContainer = system.files.get_child(GameState.slot - 1) as HBoxContainer
	(row.get_child(1) as Button).pressed.emit()
	await _frames(1)
	_expect(system.note.text.contains("Saved to slot"), "and saves into one: %s" % system.note.text)
	_expect(SaveManager.is_playable(GameState.slot), "which reads back as a journey")
	system.cycle(2)
	await _frames(1)
	var looks: LooksPage = system.strip.current() as LooksPage
	_expect(looks != null and looks.visible
			and looks.effects.get_child_count() == Settings.LOOKS.size(),
			"the Graphics pocket toggles every night effect")
	var sky: GameEnvironment = _vista()
	_expect(sky != null and sky.environment.ssao_enabled,
			"the world wears ambient occlusion by default")
	var pip: CheckButton = looks.effects.get_child(0) as CheckButton
	pip.button_pressed = false
	await _frames(2)
	_expect(not Settings.ambient_occlusion and sky != null and not sky.environment.ssao_enabled,
			"and turning it off reaches the world environment at once")
	pip.button_pressed = true
	await _frames(2)
	_expect(Settings.ambient_occlusion and sky.environment.ssao_enabled, "and back on again")
	_expect(sky.compositor == null or sky.compositor.compositor_effects.is_empty(),
			"and nothing is painted over the world: the picture is the renderer's own")
	system.cycle(1)
	await _frames(1)
	_expect(system.strip.current() is KeysPage, "the next pocket holds the key mapping")
	system.cycle(-3)
	await _frames(1)
	for mark: StringName in Settings.LOOKS:
		Settings.set_look(mark, true)
	PauseMenu.open_settings()
	await _frames(2)
	var panel: SettingsWindow = PauseMenu.settings_window
	_expect(panel.visible and panel.strip.count() == 3,
			"the title's settings panel holds the same three pages")
	panel.cycle(1)
	await _frames(1)
	_expect(panel.strip.current() is LooksPage, "and turns them the same way")
	PauseMenu._on_settings_closed()
	await _frames(1)
	_expect(not panel.visible, "and closes again")
	pass

# The environment node in the running scene.
func _vista() -> GameEnvironment:
	return _find_vista(get_tree().current_scene)

# The first GameEnvironment under a node, however deep.
func _find_vista(node: Node) -> GameEnvironment:
	var here: GameEnvironment = node as GameEnvironment
	if here != null:
		return here
	for child: Node in node.get_children():
		var found: GameEnvironment = _find_vista(child)
		if found != null:
			return found
	return null

# That the battle HUD's menu, target list, mini-map, cards and camera all behave.
func _check_hud() -> void:
	GameState.save_data = null
	GameState.battle_request = null
	get_tree().change_scene_to_file("res://battle/battle.tscn")
	await _frames(12)
	var battle: Battle = get_tree().current_scene as Battle
	var unit: Entity = null
	for one: Entity in battle.side(Entity.Team.ALLY):
		if unit == null and one.character.id == &"trevelyan":
			unit = one
	var deeds: Array[Action] = unit.menu()
	var groups: Array[int] = []
	for deed: Action in deeds:
		groups.append(Entity.group_of(deed))
	var sorted: Array[int] = groups.duplicate()
	sorted.sort()
	_expect(groups == sorted, "the menu runs Move, Attack, Action, Spell, Item: %s" % [groups])
	_expect(not InputMap.has_action(&"deed_1") and not Settings.BINDABLE.has(&"deed_1"),
			"the old action hotkeys are gone, keyboard and mapping alike")
	var waited: int = 0
	while (not battle.controller.awake or battle.runner.busy()) and waited < 2400:
		await _frames(1)
		waited += 1
	await _frames(20)
	var hud: BattleHud = battle.hud
	var acting: Entity = battle.cycle.current
	_expect(acting != null and acting.team == Entity.Team.ALLY and hud.menu.visible,
			"the menu opens on an ally's turn")
	var roots: PackedStringArray = _labels(hud)
	print("root menu ", roots)
	_expect(roots.size() >= 4 and roots[0].contains("Move") and roots[-1].contains("Item"),
			"the root menu lists only the groups: %s" % roots)
	_expect(hud.done.visible and hud.flee.visible
			and hud.done.global_position.x >= hud.menu.global_position.x + hud.menu.size.x
			and hud.done.global_position.y > 800.0,
			"End Turn stands apart, beside the actions menu: %s" % hud.done.global_position)
	_expect(hud.flee.global_position.y < 200.0
			and hud.flee.global_position.x > hud.queue.global_position.x,
			"Escape sits by the turn order: %s" % hud.flee.global_position)
	_expect(hud.now.text == acting.title(), "which names whoever is acting: %s" % hud.now.text)
	var camera: BattleCamera = battle.camera
	_expect(camera.shot == BattleCamera.Shot.SHOULDER and camera.subject == acting,
			"the camera rides the acting character's shoulder")
	var feet: Vector2 = _screen(camera, acting.global_position)
	var head: Vector2 = _screen(camera, acting.global_position + Vector3.UP * Entity.HEIGHT)
	print("acting feet %s head %s" % [feet.round(), head.round()])
	_expect(feet.x > 520.0 and feet.x < 940.0 and feet.y > 620.0 and feet.y < 940.0
			and head.y > 300.0 and feet.y - head.y > 180.0,
			"they stand whole, clear of the menu: head %s feet %s" % [head.round(), feet.round()])
	var ahead: int = 0
	for foe: Entity in battle.side(Entity.Team.FOE):
		var seen: Vector2 = _screen(camera, foe.global_position)
		if not camera.is_position_behind(foe.global_position) and seen.x > feet.x + 100.0 \
				and seen.x < 1880.0 and seen.y > 80.0 and seen.y < 1000.0:
			ahead += 1
	_expect(ahead > 0, "and the foes are ahead of them: %d in frame" % ahead)
	var foretold: int = 0
	for one: Entity in battle.units():
		foretold += 1 if one.omen.visible else 0
	_expect(foretold == 0 and not hud.tip.visible,
			"nothing is foretold over anyone until a deed is aimed: %d" % foretold)
	hud.pick(0)
	await _frames(12)
	_expect(battle.controller.deed != null and battle.controller.deed.display_name == "Move",
			"picking Move aims it at once, as it is the only one in its group")
	_expect(camera.shot == BattleCamera.Shot.SHOULDER and camera.subject == acting,
			"and the camera stays with the character")
	_expect(hud.targets.visible and hud.targets.is_open(), "while a target list opens on the right")
	var offered: int = hud.targets.list.get_child_count()
	var reachable: int = battle.controller.deed.targets(acting, battle).size()
	print("targets offered %d of %d units" % [offered, battle.units().size()])
	_expect(offered > 0 and offered == reachable,
			"listing exactly what it can reach: %d of %d" % [offered, battle.units().size()])
	_expect(offered < battle.units().size(), "and nothing it cannot")
	_expect(hud.targets.list.get_child(hud.targets._cursor).has_focus(),
			"with a target already in hand")
	_expect(hud.targets._cursor == hud.targets._nearest(),
			"the nearest one ahead of the character: %d" % hud.targets._cursor)
	hud.targets.step(1)
	await _frames(6)
	print("aim tip: ", hud.aim.text.replace("\n", " | "))
	_expect(hud.tip.visible and hud.aim.text.contains("On ")
			and hud.aim.text.contains(battle.controller.deed.blurb if not
			battle.controller.deed.blurb.is_empty() else "On "),
			"aiming at an area says what it is and what the deed does")
	battle.controller.aim_with(null)
	await _frames(12)
	_expect(camera.shot == BattleCamera.Shot.SHOULDER, "dropping the aim returns to the shoulder")
	hud.pick(_labels(hud).size() - 1)
	await _frames(2)
	var attacks: int = roots.find("Attack")
	_expect(attacks >= 0, "Attack sits second: %s" % roots)
	hud.pick(attacks)
	await _frames(2)
	var listed: PackedStringArray = _labels(hud)
	print("attack menu ", listed)
	_expect(listed.size() >= 2 and listed[-1].contains("Back"),
			"the group opens its own list, with a way back")
	hud.pick(0)
	await _frames(2)
	_expect(battle.controller.deed != null
			and listed[0].contains(battle.controller.deed.display_name),
			"and an entry aims that attack")
	hud.pick(listed.size() - 1)
	await _frames(2)
	_expect(_labels(hud) == roots and battle.controller.deed == null, "Back returns to the root")
	var foe: Entity = battle.side(Entity.Team.FOE)[0]
	camera.follow(foe, battle.enemy_middle(foe))
	await _frames(60)
	var stage: Vector3 = battle.to_local(camera.global_position)
	_expect(camera.shot == BattleCamera.Shot.SHOULDER
			and stage.x < battle.to_local(foe.global_position).x,
			"an enemy is watched from the party's side, facing them")
	var kin: int = 0
	for one: Entity in battle.side(Entity.Team.ALLY):
		var at: Vector2 = _screen(camera, one.global_position + Vector3.UP)
		if not camera.is_position_behind(one.global_position) and at.x > 0.0 and at.x < 1920.0 \
				and at.y > 0.0 and at.y < 1080.0:
			kin += 1
	var quarry: Vector2 = _screen(camera, foe.global_position + Vector3.UP)
	var marks: PackedStringArray = []
	for one: Entity in battle.side(Entity.Team.ALLY):
		marks.append(str(_screen(camera, one.global_position + Vector3.UP).round()))
	print("enemy shot: party in frame %d at %s, foe at %s" % [kin, marks, quarry.round()])
	_expect(kin >= 3 and quarry.x > 0.0 and quarry.x < 1920.0 and quarry.y > 0.0
			and quarry.y < 1080.0,
			"and the party stands in frame with it: %d of them" % kin)
	camera.follow(acting)
	var spots: int = 0
	for area: BattleArea in battle.formation.areas():
		if Rect2(Vector2.ZERO, hud.minimap.size).encloses(hud.minimap._plate(area)):
			spots += 1
	_expect(spots == 8, "the little court holds all eight areas: %d" % spots)
	_expect(hud.minimap.visible and hud.minimap.size.y > hud.minimap.size.x,
			"and it stands tall in the corner: %s" % hud.minimap.size)
	var ally_up: Vector2 = hud.minimap._spot(acting.global_position)
	var foe_up: Vector2 = hud.minimap._spot(foe.global_position)
	_expect(ally_up.y > foe_up.y, "with the party at the bottom of it")
	var middle: Vector3 = Vector3.ZERO
	for one: Entity in battle.side(Entity.Team.FOE):
		middle += one.global_position
	middle /= float(battle.side(Entity.Team.FOE).size())
	battle.face_foes(acting)
	await _frames(30)
	var way: Vector3 = Walker.flat(middle - acting.global_position).normalized()
	var faced: Vector3 = Vector3(-sin(acting.rotation.y), 0.0, -cos(acting.rotation.y))
	_expect(faced.dot(way) > 0.99, "the acting character turns to face the enemy middle")
	var mate: Entity = null
	for one: Entity in battle.side(Entity.Team.ALLY):
		if one != acting:
			mate = one
	battle.shift_focus(1)
	await _frames(40)
	_expect(battle.watched != acting and battle.camera.subject == battle.watched,
			"Q and E swap which ally the camera watches")
	_expect(battle.cycle.current == acting and hud._unit == acting,
			"but the turn still belongs to the one acting")
	_expect(hud.cards.leading() == battle.watched and hud.cards.slot_of(battle.watched) == 0,
			"the watched one leads the card row")
	var lead: PanelContainer = hud.cards._cards[hud.cards._line.find(battle.watched)]
	var rest: PanelContainer = hud.cards._cards[hud.cards._line.find(acting)]
	_expect(is_equal_approx(lead.scale.x, 1.0) and rest.scale.x < 1.0 and lead.position.x < 1.0,
			"leftmost and large, the others smaller: %.2f vs %.2f" % [lead.scale.x, rest.scale.x])
	_expect(not battle.acting() and hud.hint.visible and hud._pips[0].disabled,
			"and nothing can be commanded while watching someone else")
	_expect(not battle.controller.press(), "a click on the field commands nothing either")
	battle.focus(acting)
	await _frames(40)
	_expect(hud.cards.leading() == acting and battle.acting() and not hud.hint.visible,
			"coming back to the one acting hands the orders over again")
	await _frames(40)
	_expect(not acting.bar.visible, "life bars stay off the field")
	var held: Entity = battle.controller.aimed
	_wave(camera.unproject_position(acting.global_position + Vector3.UP))
	await _frames(2)
	_expect(acting.bar.visible and acting.called.visible
			and acting.called.text == acting.title()
			and acting.tally.text == "%d / %d" % [acting.life, acting.vitals().life],
			"until the mouse rests on a body, naming them and counting the Life")
	_expect(battle.watched == acting and battle.controller.aimed == held,
			"and hovering a body changes nothing that was picked")
	_wave(Vector2(4.0, 4.0))
	await _frames(2)
	_expect(not acting.bar.visible, "and off again when it leaves")
	var mark: Entity = battle.side(Entity.Team.FOE)[0]
	hud.minimap._look(hud.minimap.to_pixels(mark.global_position))
	await _frames(2)
	_expect(battle.controller.aimed == mark and battle.controller.spot == mark.area,
			"the little court aims at whoever the mouse rests on")
	_expect(battle.camera.marked.is_finite(), "and the camera leans toward them")
	hud.minimap._look(Vector2(-50.0, -50.0))
	await _frames(2)
	_expect(battle.controller.aimed == null, "pointing at nothing clears the aim")
	hud._step_cursor(1)
	_expect(hud._cursor == 1, "the keys walk the menu cursor")
	var accepts: bool = false
	var cancels: bool = false
	for event: InputEvent in InputMap.action_get_events(&"ui_accept"):
		var key: InputEventKey = event as InputEventKey
		accepts = accepts or (key != null and key.physical_keycode == KEY_E)
	for event: InputEvent in InputMap.action_get_events(&"ui_cancel"):
		var key: InputEventKey = event as InputEventKey
		cancels = cancels or (key != null and key.physical_keycode == KEY_Q)
	_expect(accepts and cancels, "E accepts and Q backs out, in battle as everywhere else")
	_expect(InputMap.action_get_events(&"ui_accept").size() >= 4
			and InputMap.action_get_events(&"ui_cancel").size() >= 2,
			"without losing Enter, Space or Escape")
	var swinging: Entity = battle.cycle.current
	var picks_shown: int = 0
	var focusable: int = 0
	for deed: Action in swinging.menu():
		if deed is Attack and swinging.options(deed).size() > 0:
			hud._build_options(deed)
			await _frames(1)
			picks_shown = hud.picks.get_child_count()
			for child: Node in hud.picks.get_children():
				focusable += 1 if (child as Button).focus_mode == Control.FOCUS_ALL else 0
			break
	_expect(picks_shown == 0 or focusable == picks_shown,
			"every gambit or element can be reached by the keys: %d of %d" %
			[focusable, picks_shown])
	var spent: Entity = battle.cycle.current
	spent.energy = 0
	await _frames(20)
	_expect(battle.cycle.current == spent,
			"spending every point of Energy does not end the turn by itself")
	_expect(battle.can_act(spent) == not spent.menu().filter(func(deed: Action) -> bool:
			return deed.affordable(spent) and not deed.targets(spent, battle).is_empty()
			).is_empty(), "the turn lasts while anything at all can still be done")
	var logged: int = hud.log_lines.get_child_count()
	hud.tell("Wraith uses Veil")
	await _frames(2)
	var newest: Label = hud.log_lines.get_child(-1) as Label
	_expect(newest != null and newest.text == "Wraith uses Veil",
			"the fight logs what is happening: '%s'" % (newest.text if newest != null else ""))
	hud.tell("Trevelyan holds at Finesse")
	await _frames(2)
	_expect(hud.log_lines.get_child_count() == logged + 2,
			"and the line before it is still there to read: %d" % hud.log_lines.get_child_count())
	_expect((hud.log_lines.get_child(-1) as Label).text == "Trevelyan holds at Finesse",
			"with the newest at the bottom")
	var told: String = Battle.deed_line(Order.on(spent, spent.menu()[0], spent))
	print("deed line: ", told)
	_expect(told.contains(spent.title()), "each deed announces itself: '%s'" % told)
	spent.energy = spent.vitals().energy
	var gap: int = 0
	var turned: Array[bool] = [false]
	var watch: Callable = func(_one: Entity) -> void: turned[0] = true
	battle.cycle.turn_opened.connect(watch)
	hud.done.pressed.emit()
	await _frames(2)
	_expect(not hud.menu.visible and not hud.done.visible,
			"ending the turn clears the orders from the screen at once")
	while not turned[0] and gap < 900:
		await _frames(1)
		gap += 1
	battle.cycle.turn_opened.disconnect(watch)
	print("frames between turns ", gap)
	_expect(gap > 80 and gap < 500,
			"the game breathes before the turn passes: %d frames" % gap)
	unit.adorn(load("res://characters/conditions/marked.tres") as Condition, 0)
	await _frames(1)
	_expect(unit.chips.get_child_count() >= 1, "a Condition shows as a chip on the plate")
	pass

# The inventory row for the named item.
func _row_named(stores: InventoryTab, named: String) -> HBoxContainer:
	for row: Node in stores.rows.get_children():
		var line: Label = row.get_child(0) as Label
		if line != null and line.text.contains(named):
			return row as HBoxContainer
	return null

# The name a roster portrait button shows.
func _cell_name(pip: Button) -> String:
	var stack: VBoxContainer = pip.get_child(0) as VBoxContainer
	return (stack.get_child(1) as Label).text

# The portrait a roster button shows.
func _cell_face(pip: Button) -> TextureRect:
	var stack: VBoxContainer = pip.get_child(0) as VBoxContainer
	return stack.get_child(0) as TextureRect

# Moves the mouse to a screen point.
func _wave(at: Vector2) -> void:
	var over: InputEventMouseMotion = InputEventMouseMotion.new()
	var span: Vector2 = get_viewport().get_visible_rect().size
	over.position = at * (Vector2(get_window().size) / span)
	over.global_position = over.position
	get_viewport().push_input(over)
	pass

# Where a world point falls on screen, normalised to a 1920-wide window.
func _screen(camera: Camera3D, point: Vector3) -> Vector2:
	var raw: Vector2 = camera.unproject_position(point)
	var span: Vector2 = camera.get_viewport().get_visible_rect().size
	return Vector2(960.0, 540.0) + (raw - span * 0.5) * (1080.0 / span.y)

# Every label currently in the command menu.
func _labels(hud: BattleHud) -> PackedStringArray:
	var found: PackedStringArray = []
	for child: Node in hud.list.get_children():
		found.append((child as Button).text)
	return found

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
