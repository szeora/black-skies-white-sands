extends Node

const RING: Article = preload("res://items/library/ring_of_might.tres")

var _fails: int = 0

# Walks the tower hall and the loft, opening every station and panel in turn.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	GameState.start_run(GameState.new_run())
	_expect(GameState.save_data.party().size() == 4 and GameState.save_data.roster.size() == 25,
			"a new run marches four, and every other companion waits at the tower")
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(6)
	var world: Overworld = get_tree().current_scene as Overworld
	world.player.global_position = world.gate.global_position
	await _frames(6)
	_expect(world.hud.cue.visible and world.hud.prompt_text().contains("Enter the tower"),
			"the tower door prompts: '%s'" % world.hud.prompt_text())
	world.player.interacted.emit()
	await _frames(60)
	var tower: Tower = get_tree().current_scene as Tower
	_expect(tower != null, "interact enters the tower")
	var aloft: float = 0.0
	for one: Follower in tower.followers.walkers():
		aloft = maxf(aloft, absf(one.global_position.y))
	_expect(aloft < 0.5,
			"entering the tower musters the party on the hall floor, never on the deck above: %.2f"
			% aloft)
	var afoot: bool = not tower.player.riding() and tower.followers.companions().is_empty() \
			and tower.followers.summoned().is_empty()
	for one: Follower in tower.followers.walkers():
		afoot = afoot and not one.riding() and not one.body.riding()
	_expect(afoot, "and indoors the party is only its people, on foot: no mount, no animal")
	var waits: int = GameState.save_data.roster.size() - GameState.save_data.party().size()
	_expect(waits == 21 and tower.folk.get_child_count() == waits,
			"everyone who does not march waits at the tower: %d" % tower.folk.get_child_count())
	var muster: TowerStation = tower.actors.get_node("Muster") as TowerStation
	tower.player.global_position = muster.global_position
	await _frames(6)
	_expect(tower.hud.prompt_text().contains("Choose who marches"), "station prompts")
	tower.player.interacted.emit()
	await _frames(2)
	_expect(tower.party_panel.visible and tower.player.is_frozen(),
			"muster opens and holds the commander")
	_expect(tower.player.footing() == &"stone",
			"the hall floor sounds like stone underfoot: %s" % tower.player.footing())
	_expect(tower.party_panel.rows.get_child_count() == GameState.save_data.roster.size(),
			"muster lists the whole roster")
	var save_data: SaveData = GameState.save_data
	var guard: Character = save_data.roster[2]
	_expect(save_data.enlist(guard, false), "a marcher may stand down")
	_expect(save_data.enlist(guard, true) and save_data.party().size() == 4, "and fall back in")
	_expect(save_data.enlist(guard, false), "stand the guardian down again")
	_expect(not save_data.enlist(save_data.roster[0], false), "the commander cannot stand down")
	tower.party_panel.changed.emit()
	await _frames(2)
	var waiting: Resident = null
	for child: Node in tower.folk.get_children():
		if (child as Resident).record == guard:
			waiting = child as Resident
	_expect(tower.folk.get_child_count() == 22 and waiting != null,
			"the stood-down guardian now waits at the tower")
	_expect(tower.followers.walkers().size() == 2, "and no longer walks with the party")
	_expect(waiting.body.tint == guard.tint(), "a resident wears its Character's colour")
	var posted: int = 0
	var roamers: int = 0
	var spots: Dictionary[Vector2i, bool] = {}
	for child: Node in tower.folk.get_children():
		var one: Resident = child as Resident
		posted += 1 if TowerGrid.snap(one.home) == one.home and TowerGrid.within(one.home) else 0
		roamers += 1 if one.roaming else 0
		spots[TowerGrid.cell_of(one.home)] = true
	print("posts %d of %d, %d roam today, %d cells" % [posted, tower.folk.get_child_count(),
			roamers, spots.size()])
	_expect(posted == tower.folk.get_child_count(),
			"every resident keeps a post on the tower's grid: %d" % posted)
	var off_cell: PackedStringArray = []
	for station: TowerStation in tower._stations():
		if TowerGrid.snap(station.position) != station.position:
			off_cell.append("%s %s" % [station.name, station.position])
	if TowerGrid.snap(tower.player.position) != tower.player.position:
		off_cell.append("Commander %s" % tower.player.position)
	_expect(off_cell.is_empty(), "and every plinth stands on a whole cell: %s" % off_cell)
	var painted: int = 0
	for spot: String in ["Hall/Floor/Tiles", "Hall/Annex/Ground/Tiles", "Hall/Upper/Slab/Deck"]:
		var slab: MeshInstance3D = tower.get_node(spot) as MeshInstance3D
		painted += 1 if slab != null and slab.get_surface_override_material(0) \
				is ShaderMaterial else 0
	_expect(painted == 0, "the grid rules the placing but is never drawn: %d floors ruled" %
			painted)
	_expect(spots.size() >= mini(tower.folk.get_child_count(), 8),
			"and they do not share one: %d cells for %d" % [spots.size(),
			tower.folk.get_child_count()])
	_expect(roamers > 0 and roamers < tower.folk.get_child_count(),
			"some walk about today and some stay put: %d roam" % roamers)
	_expect(tower.camera.current and tower.camera.target == tower.player, "the eye follows indoors")
	var bearing: float = tower.camera.bearing
	var stood: Vector3 = tower.player.global_position
	tower.player.global_position = Vector3(8.0, 0.0, 4.0)
	var shortest: float = INF
	for turn: float in [30.0, 45.0, 60.0]:
		tower.camera.face(turn)
		tower.camera.jump_to_target()
		await _frames(4)
		shortest = minf(shortest, tower.camera.arm_length())
	tower.camera.face(bearing)
	tower.player.global_position = stood
	_expect(shortest > tower.camera.full_reach() - 0.5,
			"the camera's arm is never stopped short over the low near walls, looking in over them: "
			+ "%.1f of %.1f m" % [shortest, tower.camera.full_reach()])
	tower.party_panel.closed.emit()
	await _frames(2)
	_expect(not tower.party_panel.visible and not tower.player.is_frozen(),
			"closing frees the commander")
	waiting.set_process(false)
	for child: Node in tower.folk.get_children():
		if child != waiting:
			(child as Resident).set_process(false)
			(child as Resident).global_position += Vector3(0.0, 0.0, 400.0)
	_expect(not get_viewport().physics_object_picking,
			"nothing in the hall answers the mouse: no card comes up over a resident")
	tower.player.global_position = waiting.global_position + Vector3(1.2, 0.0, 0.0)
	await _frames(6)
	_expect(tower.hud.prompt_text().contains("Talk to %s" % guard.display_name),
			"walking up to a resident offers a talk: '%s'" % tower.hud.prompt_text())
	_press(&"interact")
	await _frames(2)
	var talk: Conversation = tower.conversation
	_expect(talk.active() and tower.player.is_frozen(), "talking opens the conversation")
	_expect(talk.left.sitting == save_data.leader() and talk.right.sitting == guard,
			"the Dreamer sits on the left and the guest on the right")
	_expect(talk.called.text == guard.display_name and talk.words.text.contains(guard.display_name)
			and talk.plates.alignment == BoxContainer.ALIGNMENT_END,
			"the guest speaks first, named on the right: '%s'" % talk.words.text)
	var plate: Control = talk.called.get_parent().get_parent() as Control
	_expect(talk.plates.find_children("*", "TextureRect", true, false).is_empty()
			and talk.called.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
			and talk.epithet.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER
			and is_equal_approx(talk.called.size.x, talk.epithet.size.x)
			and talk.called.size.x <= plate.size.x,
			"the plate carries no portrait, the name and the cognomen centred on it")
	_expect(talk.keys.get_child_count() == 4, "and the keys that turn the talk are named below")
	_press(&"interact")
	await _frames(2)
	_expect(talk.called.text == save_data.leader().display_name
			and talk.plates.alignment == BoxContainer.ALIGNMENT_BEGIN
			and talk.left.modulate == Color.WHITE and talk.right.modulate != Color.WHITE,
			"then the Dreamer answers, named on the left")
	_press(&"interact")
	await _frames(2)
	_press(&"interact")
	await _frames(2)
	_expect(not talk.active() and not tower.player.is_frozen(),
			"the last line ends the talk and frees the commander")
	await _check_healer(tower)
	waiting.set_process(true)
	tower.player.global_position = Vector3(19.0, 0.0, 9.0)
	await _frames(90)
	_expect(tower.camera.focus.x <= tower.camera.bounds.end.x + 0.01
			and tower.camera.focus.z <= tower.camera.bounds.end.y + 0.01,
			"the eye stays inside the hall: %s" % tower.camera.focus)
	var forge: TowerStation = tower.actors.get_node("Forge") as TowerStation
	tower.player.global_position = forge.global_position
	await _frames(6)
	tower.player.interacted.emit()
	await _frames(2)
	_expect(tower.tower_panel.visible and tower.tower_panel.lift.disabled, "no Sora, no raising")
	save_data.inventory.currency = 40
	tower.tower_panel.open(save_data)
	await _frames(2)
	_expect(not tower.tower_panel.lift.disabled, "32 Sora unlock the raise")
	tower.tower_panel.lift.pressed.emit()
	await _frames(2)
	_expect(save_data.tower_level == 2 and save_data.inventory.currency == 8,
			"raising spends 32 and lifts a level")
	_expect(tower.tower_panel.rooms.text.contains("Second Floor"), "the new floor is listed")
	_expect(tower.tower_panel.lift.disabled, "next level costs more than is held")
	tower.tower_panel.closed.emit()
	await _frames(2)
	_expect(tower.stair.display_name.contains("Climb"),
			"raising the tower opens the stair: '%s'" % tower.stair.display_name)
	var berth_spot: TowerStation = tower.actors.get_node("Berth") as TowerStation
	var clear: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			berth_spot.global_position + Vector3(0.0, 1.0, 4.0),
			berth_spot.global_position + Vector3(0.0, 1.0, -4.0))
	clear.collision_mask = 1
	_expect(tower.get_world_3d().direct_space_state.intersect_ray(clear).is_empty(),
			"and nothing stands in front of the Rest plinth")
	tower.player.global_position = tower.stair.global_position
	await _frames(8)
	tower.player.interacted.emit()
	await _frames(60)
	var loft: TowerLoft = get_tree().current_scene as TowerLoft
	_expect(loft != null, "the stair is a door: it opens onto the floor above")
	_expect(loft != null and loft.followers.walkers().size() == save_data.party().size() - 1,
			"the party comes up with you")
	var upstairs: float = 0.0
	for one: Follower in loft.followers.walkers():
		upstairs = maxf(upstairs, absf(one.global_position.y))
	_expect(upstairs < 0.5, "and stands on the floor, not in the air: %.2f" % upstairs)
	await _check_loft_folk(loft, save_data)
	loft.player.global_position = loft.stair.global_position
	await _frames(8)
	loft.player.interacted.emit()
	await _frames(60)
	tower = get_tree().current_scene as Tower
	_expect(tower != null and tower.player.global_position.distance_to(
			tower.stair.global_position) < 6.0,
			"and the way down puts you back beside the stair")
	tower.player.global_position = Vector3(0.0, 0.0, 6.0)
	await _frames(4)
	var berth: TowerStation = tower.actors.get_node("Berth") as TowerStation
	tower.player.global_position = berth.global_position
	await _frames(6)
	tower.player.interacted.emit()
	await _frames(2)
	save_data.roster[1].hurt = 8
	var roster_before: int = save_data.roster.size()
	tower.rest_panel.sleep.pressed.emit()
	await _frames(2)
	var savers: int = 0
	for child: Node in tower.rest_panel.get_node("Frame").get_children():
		var pip: Button = child as Button
		savers += 1 if pip != null and pip.text.to_lower().contains("save") else 0
	_expect(savers == 0, "the rest offers no save of its own — that lives on the System page")
	_expect(save_data.roster[1].hurt == 0, "rest heals fully")
	_expect(save_data.roster.size() == roster_before
			and tower.rest_panel.tidings.text.contains("rests"),
			"and brings nobody new, and no day turns: '%s'" % tower.rest_panel.tidings.text)
	tower.rest_panel.closed.emit()
	var gate: TowerStation = tower.actors.get_node("Gate") as TowerStation
	tower.player.global_position = gate.global_position
	await _frames(6)
	tower.player.interacted.emit()
	await _frames(60)
	await _settle_scene()
	world = get_tree().current_scene as Overworld
	_expect(world != null
			and world.player.global_position.distance_to(world.home.global_position) < 1.0,
			"leaving the tower puts the commander at the door")
	var journey: String = GameState.save_data.journey
	var autos: Array[SaveEntry] = SaveManager.entries(journey).filter(
			func(entry: SaveEntry) -> bool: return entry.kind == SaveEntry.Kind.AUTO)
	_expect(not journey.is_empty() and autos.size() >= 2,
			"resting saved the journey, and walking out of the tower saved it again: %d autosaves"
			% autos.size())
	_expect(not autos.is_empty() and autos[0].place == world.place(),
			"the newest named for where the party arrived: %s"
			% (autos[0].place if not autos.is_empty() else "nothing"))
	SaveManager.delete_journey(journey)
	print("TOWER done fails=%d" % _fails)
	get_tree().quit()
	pass

# That the Smith and the Merchant stand on the floor above, and each does its trade after a talk.
func _check_loft_folk(loft: TowerLoft, save_data: SaveData) -> void:
	var merchant: Npc = loft.actors.get_node("Merchant") as Npc
	var smith: Npc = loft.actors.get_node("Smith") as Npc
	_expect(merchant.role == Npc.Role.MERCHANT and smith.role == Npc.Role.SMITH,
			"the Merchant and the Smith stand on the floor above")
	save_data.inventory.currency = 100
	loft.player.global_position = merchant.global_position + Vector3(1.2, 0.0, 0.0)
	await _frames(8)
	_expect(loft.hud.prompt_text().contains("Talk to"), "walking up to the Merchant offers a talk")
	loft.player.interacted.emit()
	await _frames(2)
	_expect(loft.conversation.active(), "and talking opens the conversation")
	loft.conversation.closed.emit()
	await _frames(2)
	_expect(loft.service.visible and loft.player.is_frozen(), "then the shop opens")
	var potions: int = save_data.inventory.holds(merchant.stock[0])
	_expect(save_data.buy(merchant.stock[0]) and save_data.inventory.holds(merchant.stock[0])
			== potions + 1 and save_data.inventory.currency == 100 - merchant.stock[0].value,
			"buying spends Sora and fills the bag")
	loft.service.closed.emit()
	await _frames(2)
	_expect(not loft.service.visible and not loft.player.is_frozen(), "closing the shop frees you")
	save_data.inventory.add(RING)
	var ring: Item = save_data.inventory.fitting(Article.Slot.RING)[0]
	_expect(save_data.wear_ring(save_data.leader(), ring) and save_data.leader().rings.has(ring),
			"a ring goes on")
	var cost: int = save_data.raise_ring_cost(ring)
	var purse: int = save_data.inventory.currency
	_expect(save_data.raise_ring(ring) and ring.tier == 2
			and save_data.inventory.currency == purse - cost,
			"the Smith raises it a tier for %d Sora" % cost)
	_expect(save_data.leader().passives().back().bonus == 2, "and the ring's effect grows with it")
	loft.player.global_position = loft.stair.global_position + Vector3(0.0, 0.0, -2.0)
	await _frames(8)
	pass

# That the Healer waits in the hall, talks, then takes a scar away, and lets the party walk on.
func _check_healer(tower: Tower) -> void:
	var save_data: SaveData = GameState.save_data
	var healer: Npc = tower.actors.get_node_or_null("Healer") as Npc
	_expect(healer != null and healer.role == Npc.Role.HEALER, "the Healer waits in the hall")
	if healer == null:
		return
	save_data.leader().take_scar(Scar.taken("Probe", Attributes.Kind.STRENGTH))
	tower.player.global_position = healer.global_position + Vector3(1.0, 0.0, 0.0)
	await _frames(8)
	_expect(tower.hud.prompt_text().contains("Healer") or tower.hud.prompt_text().contains("Talk"),
			"walking up to her offers a talk: '%s'" % tower.hud.prompt_text())
	tower.player.interacted.emit()
	await _frames(2)
	_expect(tower.conversation.active(), "talking to her opens the conversation")
	tower.conversation.closed.emit()
	await _frames(2)
	_expect(tower.service.visible and tower.player.is_frozen(),
			"the Healer opens her service after the talk, the party held")
	_expect(save_data.heal(save_data.leader()) and save_data.leader().scars.is_empty(),
			"and takes the scar away")
	tower.service.closed.emit()
	await _frames(2)
	_expect(not tower.player.is_frozen(), "then the party walks on")
	pass

# Waits for a scene change under way to finish, however long its files take to load, for at most
# half a minute of wall time: headless frames are too cheap to count a load by.
func _settle_scene() -> void:
	var until: int = Time.get_ticks_msec() + 30000
	while SceneManager.busy() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Walks the player to a spot over a number of frames.
func _walk(tower: Tower, want: Vector3, frames: int) -> void:
	var right: Vector3 = Walker.flat(tower.camera.global_basis.x).normalized()
	var back: Vector3 = Walker.flat(tower.camera.global_basis.z).normalized()
	var steer: Vector2 = Vector2(want.dot(right), want.dot(back))
	Input.action_press(&"move_right" if steer.x > 0.0 else &"move_left", absf(steer.x))
	Input.action_press(&"move_down" if steer.y > 0.0 else &"move_up", absf(steer.y))
	await _frames(frames)
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	await _frames(4)
	pass

# Presses an input action for one frame.
func _press(action: StringName) -> void:
	var push: InputEventAction = InputEventAction.new()
	push.action = action
	push.pressed = true
	Input.parse_input_event(push)
	var lift: InputEventAction = InputEventAction.new()
	lift.action = action
	Input.parse_input_event(lift)
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
