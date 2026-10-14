extends Node

const RING: Article = preload("res://items/library/ring_of_might.tres")

var _fails: int = 0
var _got_down_at: float = -1.0
var _walled_animals: int = 0

# Walks the Tower standing in the world, with no scene ever changing: a new journey starting
# inside it by its door, on foot; its residents on solid floor; its stations and their panels; a
# talk with a resident; the Healer; raising the tower; a night's rest; the lift ridden up and
# called; the floor above; a staircase walked up with the camera kept inside the walls; and out
# again by the doorway, the party as it is outside and the journey saved.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(2)
	var run: SaveData = GameState.new_run()
	run.member(&"aeron").taken.assign([&"domination/gift", &"domination/f_left"])
	run.member(&"gwendolyn").taken.assign([&"domination/gift"])
	GameState.start_run(run)
	_expect(GameState.save_data.party().size() == 4 and GameState.save_data.roster.size() == 21,
			"a new run marches four, and every other companion waits at the tower")
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(10)
	var world: Overworld = get_tree().current_scene as Overworld
	var tower: Tower = world.tower
	var hero: PlayerBody = world.player
	hero.shelter(9999.0)
	await _frames(10)
	_expect(world._indoors and tower.holds(hero.global_position)
			and tower.floor_of(hero.global_position) == 0 and hero.footing() == &"stone"
			and world.place() == GameState.TOWER_PLACE and not GameState.save_data.in_world,
			"a new journey starts inside the Tower by its door, on its stone floor: %s"
			% hero.footing())
	var riders: int = 1 if hero.riding() else 0
	var keepers: int = 0
	for one: Follower in world.followers.walkers():
		riders += 1 if one.riding() else 0
	for one: Character in GameState.save_data.party():
		keepers += 1 if one.kept() != null else 0
	_expect(riders == 0 and keepers > 0 and world.followers.companions().size() == keepers,
			"and indoors nobody rides, but a Hunter's animal is with them: %d riding, %d animals"
			% [riders, world.followers.companions().size()])
	_expect(tower.folk.get_child_count() == 17,
			"everyone who does not march waits in the tower: %d" % tower.folk.get_child_count())
	_expect(_astray(tower) == 0, "and every resident stands on solid floor: %d astray"
			% _astray(tower))
	_check_circles(tower)
	await _check_muster(world, tower)
	await _check_talk(world, tower)
	await _check_healer(world, tower)
	await _check_forge(world, tower)
	await _check_rest(world, tower)
	await _check_lift(world, tower)
	await _check_upstairs(world, tower)
	await _check_stairs(world, tower)
	await _check_leaving(world, tower)
	await _check_stable(world, tower)
	_expect(get_tree().current_scene == world, "and the whole visit never changed the scene")
	await _check_unstuck()
	await _check_continue()
	SaveManager.delete_journey(GameState.save_data.journey)
	print("TOWER done fails=%d" % _fails)
	get_tree().quit()
	pass

# That the residents stand in their circles on different floors, each on the floor of its own
# circle, nobody on another's post, and the two of one circle together.
func _check_circles(tower: Tower) -> void:
	var floors: Dictionary[int, bool] = {}
	var misplaced: PackedStringArray = []
	var posts: Dictionary[Vector3, bool] = {}
	var pair: Array[Resident] = []
	for child: Node in tower.folk.get_children():
		var one: Resident = child as Resident
		var index: int = TowerBuilding.floor_at(one.home.y)
		floors[index] = true
		posts[one.home] = true
		var circle: TowerGathering = tower.gathering_of(one.record)
		if circle == null or TowerBuilding.floor_at(circle.position.y) != index \
				or Walker.flat(circle.position - one.home).length() > 6.0:
			misplaced.append(String(one.record.id))
		if one.record.id in [&"amphelise", &"etheldred"]:
			pair.append(one)
	print("residents on floors %s" % [floors.keys()])
	_expect(floors.size() >= 6 and posts.size() == tower.folk.get_child_count(),
			"the residents stand on %d floors, nobody on another's post" % floors.size())
	_expect(misplaced.is_empty(), "each of them in their own circle, on its floor: %s astray"
			% misplaced)
	_expect(pair.size() == 2 and pair[0].home.y == pair[1].home.y
			and pair[0].home.distance_to(pair[1].home) <= 2.9,
			"and the two of a circle, Amphelise and Etheldred, stand side by side")
	pass

# That the muster station offers the party panel, which lists the roster, lets a marcher stand
# down and fall back in, never the commander, and seats whoever stands down in the tower.
func _check_muster(world: Overworld, tower: Tower) -> void:
	var hero: PlayerBody = world.player
	var muster: TowerStation = tower.stations.get_node("Muster") as TowerStation
	await _stand(hero, muster.global_position)
	_expect(world.hud.prompt_text().contains("Choose who marches"),
			"the muster station prompts: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(2)
	_expect(world.party_panel.visible and hero.is_frozen(), "and opens, holding the party")
	await _check_page(world.party_panel, "Who Marches")
	_expect(not world.party_panel.visible and not hero.is_frozen(),
			"and the party walks again once it is left")
	hero.interacted.emit()
	await _frames(2)
	_press(&"pause")
	await _frames(2)
	_expect(not world.party_panel.visible and not PauseMenu.active and not hero.is_frozen(),
			"the pause key leaves a page of the Tower too, and opens no pause menu over it")
	if PauseMenu.active:
		PauseMenu.close()
	hero.interacted.emit()
	await _frames(2)
	_expect(world.party_panel.rows.get_child_count() == GameState.save_data.roster.size(),
			"listing the whole roster")
	var save_data: SaveData = GameState.save_data
	var guard: Character = save_data.roster[2]
	_expect(save_data.enlist(guard, false), "a marcher may stand down")
	_expect(save_data.enlist(guard, true) and save_data.party().size() == 4, "and fall back in")
	_expect(save_data.enlist(guard, false), "stand them down again")
	_expect(not save_data.enlist(save_data.roster[0], false), "the commander cannot stand down")
	world.party_panel.changed.emit()
	await _frames(2)
	_expect(tower.folk.get_child_count() == 18 and world.followers.walkers().size() == 2,
			"and whoever stands down waits in the tower, no longer walking with the party")
	world.party_panel.closed.emit()
	await _frames(2)
	_expect(not world.party_panel.visible and not hero.is_frozen(), "closing frees the party")
	pass

# That a resident wears their colour and talks: the Dreamer on the left and the guest on the
# right, the guest first, the last line ending it and freeing the party.
func _check_talk(world: Overworld, tower: Tower) -> void:
	var save_data: SaveData = GameState.save_data
	var guard: Character = save_data.roster[2]
	var waiting: Resident = null
	for child: Node in tower.folk.get_children():
		var one: Resident = child as Resident
		one.set_process(false)
		if one.record == guard:
			waiting = one
		else:
			one.position += Vector3(0.0, 400.0, 0.0)
	_expect(waiting != null and waiting.body.tint == guard.tint(),
			"a resident wears its Character's colour")
	if waiting == null:
		return
	var hero: PlayerBody = world.player
	await _stand(hero, waiting.global_position + Vector3(1.2, 0.0, 0.0))
	_expect(world.hud.prompt_text().contains("Talk to %s" % guard.display_name),
			"walking up to a resident offers a talk: '%s'" % world.hud.prompt_text())
	_press(&"interact")
	await _frames(2)
	var talk: Conversation = world.conversation
	_expect(talk.active() and hero.is_frozen(), "talking opens the conversation")
	_expect(talk.left.sitting == save_data.leader() and talk.right.sitting == guard
			and talk.horizon.backwards and talk.called.words == guard.display_name
			and talk.called.size_flags_horizontal == Control.SIZE_SHRINK_END,
			"the Dreamer sits on the left and the guest on the right, who speaks first: their "
			+ "name on their side, the horizon setting out from it")
	_press(&"interact")
	await _frames(2)
	_expect(not talk.horizon.backwards and talk.called.words == save_data.leader().display_name
			and talk.called.size_flags_horizontal == Control.SIZE_SHRINK_BEGIN
			and talk.epithet.text == save_data.leader().epithet()
			and talk.called.points() <= talk.called.most and talk.words.text.length() > 0,
			"the Dreamer answers, name and horizon turned to the left, the cognomen under the "
			+ "name: %s, %s" % [talk.called.words, talk.epithet.text])
	for line: int in range(2):
		_press(&"interact")
		await _frames(2)
	_expect(not talk.active() and not hero.is_frozen(),
			"the last line ends the talk and frees the party")
	tower.settle_folk()
	await _frames(2)
	pass

# That a panel of the Tower stands as a page does: named large over a rule drawn across the
# page, what it holds in a column under it with its facts as figures under small words, and the
# key that leaves it named on a button along the foot; and that Back leaves it (the caller
# opens it again when it needs it still).
func _check_page(page: PageFrame, named: String) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var figures: int = 0
	for column: Node in page.find_children("Figure", "Label", true, false):
		figures += 1 if (column as Label).theme_type_variation == &"Count" else 0
	_expect(page.heading.text == named and page.heading.theme_type_variation == &"Display"
			and page.rule.get_global_rect().size.x > screen.x * 0.8
			and page.rule.global_position.y > page.heading.global_position.y
			and page.body.global_position.y > page.rule.global_position.y and figures > 0
			and absf(page.body.get_global_rect().get_center().x - screen.x * 0.5) < 1.0
			and page.back.words == "Back" and page.back.global_position.y
			> page.body.get_global_rect().end.y - 1.0,
			"the panel stands as a page does: %s over a rule across the page, %d facts as "
			% [named, figures] + "figures, its column down the middle, Back along the foot")
	var left: Array[bool] = [false]
	var note: Callable = func() -> void: left[0] = true
	page.closed.connect(note)
	var press: InputEventAction = InputEventAction.new()
	press.action = &"cancel"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(2)
	page.closed.disconnect(note)
	_expect(left[0], "and Back leaves it")
	pass

# That the Healer keeps a room of Floor 1, talks, then takes a scar away and lets the party on.
func _check_healer(world: Overworld, tower: Tower) -> void:
	var save_data: SaveData = GameState.save_data
	var healer: Npc = tower.keepers.get_node_or_null("Healer") as Npc
	_expect(healer != null and healer.role == Npc.Role.HEALER
			and tower.floor_of(healer.global_position) == 1, "the Healer keeps Floor 1")
	if healer == null:
		return
	save_data.leader().take_scar(Scar.taken("Probe", Attributes.Kind.STRENGTH))
	var hero: PlayerBody = world.player
	await _stand(hero, healer.global_position + Vector3(1.0, 0.0, 0.0))
	_expect(world.hud.prompt_text().contains("Talk"),
			"walking up to her offers a talk: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(2)
	_expect(world.conversation.active(), "talking to her opens the conversation")
	world.conversation.closed.emit()
	await _frames(2)
	_expect(world.service.visible and hero.is_frozen(),
			"she opens her service after the talk, the party held")
	_expect(save_data.heal(save_data.leader()) and save_data.leader().scars.is_empty(),
			"and takes the scar away")
	world.service.closed.emit()
	await _frames(2)
	_expect(not hero.is_frozen(), "then the party walks on")
	pass

# That the forge raises the tower for Sora, and lists the floor it opens.
func _check_forge(world: Overworld, tower: Tower) -> void:
	var save_data: SaveData = GameState.save_data
	var hero: PlayerBody = world.player
	var forge: TowerStation = tower.stations.get_node("Forge") as TowerStation
	await _stand(hero, forge.global_position)
	_expect(world.hud.prompt_text().contains("Raise the Tower"),
			"the forge prompts: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(2)
	_expect(world.tower_panel.visible and world.tower_panel.lift.disabled, "no Sora, no raising")
	save_data.inventory.currency = 40
	world.tower_panel.open(save_data)
	await _frames(2)
	world.tower_panel.lift.pressed.emit()
	await _frames(2)
	_expect(save_data.tower_level == 2 and save_data.inventory.currency == 8
			and world.tower_panel.rooms.text.contains("Second Floor"),
			"raising spends 32 Sora, lifts a level and lists the floor it opens")
	world.tower_panel.closed.emit()
	await _frames(2)
	_expect(not world.tower_panel.visible and not hero.is_frozen(), "and closing frees the party")
	pass

# That a night's rest heals everyone and offers no save of its own.
func _check_rest(world: Overworld, tower: Tower) -> void:
	var save_data: SaveData = GameState.save_data
	var hero: PlayerBody = world.player
	var berth: TowerStation = tower.stations.get_node("Berth") as TowerStation
	await _stand(hero, berth.global_position)
	hero.interacted.emit()
	await _frames(2)
	_expect(world.rest_panel.visible, "the berth opens the rest")
	save_data.roster[1].life_lost = 8
	world.rest_panel.sleep.pressed.emit()
	await _frames(2)
	var savers: int = 0
	for child: Node in world.rest_panel.find_children("*", "Button", true, false):
		savers += 1 if (child as Button).text.to_lower().contains("save") else 0
	_expect(savers == 0 and save_data.roster[1].life_lost == 0
			and world.rest_panel.tidings.text.contains("rests"),
			"the rest heals fully and offers no save of its own")
	_expect(tower.folk.get_child_count() == 18 and _astray(tower) == 0,
			"and the residents are seated again on solid floor")
	world.rest_panel.closed.emit()
	await _frames(2)
	pass

# That the lift is ridden from its deck to a floor picked from its panel, the party walking onto
# it to a seat each round its rim and riding up with the leader, the Hunter (stood down at the
# muster, and back) and her animal too; that its shaft walls the ride in so the camera holds
# steady; that by the lever beside the shaft's doorway on another floor it is called; and that
# riding it, the party lingers at its seats to be talked to, in elevator talk.
func _check_lift(world: Overworld, tower: Tower) -> void:
	var hero: PlayerBody = world.player
	GameState.save_data.enlist(GameState.save_data.roster[2], true)
	world.party_panel.changed.emit()
	await _stand(hero, tower.spot_on(0, Vector2.ZERO))
	await _frames(240)
	_expect(world.hud.prompt_text().contains("Ride the Lift"),
			"standing on the lift offers a ride: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(2)
	_expect(world.lift_panel.visible and hero.is_frozen()
			and world.lift_panel.floors.get_child_count() == TowerBuilding.FLOORS + 1,
			"its panel lists every floor and the roof: %d"
			% world.lift_panel.floors.get_child_count())
	for child: Node in world.lift_panel.floors.get_children():
		if (child as Button).text == LiftPanel.floor_name(1):
			(child as Button).pressed.emit()
	_expect(not world.lift_panel.visible and hero.is_frozen() and not tower.lift.moving(),
			"picking a floor shuts the panel and holds the leader while the party boards")
	var walkers: Array[Follower] = world.followers.walkers()
	var last: PackedVector3Array = PackedVector3Array()
	for one: Follower in walkers:
		last.append(one.global_position)
	var boarded: int = 0
	var jumped: float = 0.0
	while not tower.lift.moving() and boarded < 600:
		await _frames(1)
		boarded += 1
		for index: int in range(walkers.size()):
			jumped = maxf(jumped, Walker.flat(walkers[index].global_position - last[index])
					.length())
			last[index] = walkers[index].global_position
		_note_walled_animals(world, tower)
	var aboard: int = _aboard(world, tower)
	_expect(boarded < roundi(Overworld.BOARD_WAIT * 60.0) and not hero.is_frozen()
			and tower.shaft.open_floor() == -1 and aboard == walkers.size() and jumped < 0.5,
			"the party walks onto the deck in through its doorway, nobody set there, each to a "
			+ "seat well in from its wall, and the lift sets off with them, its gates shut: %d of "
			% aboard + "%d aboard after %.1f s, the longest step %.2f m" % [walkers.size(),
			float(boarded) / 60.0, jumped])
	var up: Vector2 = await _ride_play(world, tower, 0, 1)
	_expect(up.x < 0.5 and up.y < 0.3, "riding up, walled in by the shaft, the camera holds "
			+ "steady at the leader's head: %.2f m of play in its arm, %.2f in its height" % [up.x,
			up.y])
	await _frames(10)
	var risen: float = hero.global_position.y - tower.spot_on(1, Vector2.ZERO).y
	_expect(tower.floor_of(hero.global_position) == 1 and absf(risen) < 0.5
			and tower.shaft.open_floor() == 1,
			"the lift carries the leader up to the floor picked, its gate there opening: %.2f m "
			% risen + "off it")
	var upstairs: int = 0
	for one: Follower in world.followers.walkers():
		upstairs += 1 if tower.floor_of(one.global_position) == 1 else 0
	var let_go: int = 0
	for one: Follower in world.followers.walkers():
		let_go += 0 if one.at_seat() else 1
	_expect(upstairs == world.followers.walkers().size() and _stuck(world).is_empty()
			and let_go == upstairs,
			"and the party rode up with them and gets off, nobody set down in the shaft's wall: "
			+ "%d of %d %s" % [upstairs, world.followers.walkers().size(), _stuck(world)])
	await _frames(10)
	var animals: int = 0
	for one: Companion in world.followers.companions():
		animals += 1 if tower.floor_of(one.global_position) == 1 else 0
	_expect(animals == world.followers.companions().size() and animals > 0
			and _walled_animals == 0, "and the Hunter's animal with them, on that floor, never in "
			+ "the shaft's wall on the way: %d, %d frames walled" % [animals, _walled_animals])
	await _stand(hero, tower.spot_on(1, Vector2.ZERO))
	await _frames(240)
	tower.send_lift(0)
	var down: Vector2 = await _ride_play(world, tower, 1, 0)
	await _await_lift(tower)
	_expect(down.x < 0.5 and down.y < 0.3, "and riding down it stays at their head, never "
			+ "hanging over it: %.2f m of play in its arm, %.2f in its height" % [down.x, down.y])
	world.followers.regroup()
	var lever: Vector2 = TowerShaft.lever_spot()
	await _stand(hero, tower.spot_on(1, lever + lever.normalized() * 0.8))
	tower.send_lift(0)
	await _await_lift(tower)
	await _frames(6)
	_expect(world.hud.prompt_text().contains("Call the Lift"),
			"by the lever beside the shaft's doorway on another floor, the lift can be called: "
			+ "'%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _await_lift(tower)
	_expect(tower.lift.stop == 1, "and it comes: it stands at %s" % LiftPanel.floor_name(
			tower.lift.stop))
	await _check_lift_talk(world, tower)
	pass

# That riding the lift, the party lingers at its seats round the rim, facing in, and a member
# walked up to offers small talk rather than a talk: elevator talk, its own lines, with the floor
# the lift passes shown over it while it rides on; and that at the floor picked everyone gets
# off with the leader.
func _check_lift_talk(world: Overworld, tower: Tower) -> void:
	var hero: PlayerBody = world.player
	await _stand(hero, tower.spot_on(1, Vector2.ZERO))
	hero.interacted.emit()
	await _frames(2)
	for child: Node in world.lift_panel.floors.get_children():
		if (child as Button).text == LiftPanel.floor_name(5):
			(child as Button).pressed.emit()
	await _until(func() -> bool: return tower.lift.moving(), 600)
	await _frames(90)
	var facing_in: int = 0
	for one: Follower in world.followers.walkers():
		var inward: Vector3 = Walker.flat(tower.lift.global_position - one.global_position)
		facing_in += 1 if one.lingering and Walker.flat(-one.global_basis.z).normalized() \
				.dot(inward.normalized()) > 0.5 else 0
	var chosen: Follower = world.followers.walkers()[0]
	var toward: Vector3 = Walker.flat(tower.lift.global_position - chosen.global_position)
	hero.global_position = chosen.global_position + toward.normalized() * 1.5
	hero.reset_physics_interpolation()
	await _frames(6)
	var offer: String = world.hud.prompt_text()
	hero.interacted.emit()
	await _frames(2)
	var talk: Conversation = world.conversation
	var caption: String = talk.passing.text
	var lift_lines: bool = talk.talk != null and talk.talk.display_name.contains("Lift Talk")
	_expect(facing_in == world.followers.walkers().size() and offer.contains("Small Talk"),
			"riding the lift, the party lingers at its seats facing in, and offers small talk: "
			+ "%d facing in, '%s'" % [facing_in, offer])
	_expect(talk.active() and lift_lines and talk.ride.visible and caption.contains(
			LiftPanel.floor_name(tower.floor_of(hero.global_position))) and tower.lift.moving(),
			"elevator talk opens with its own lines, the floor passed shown over it, the lift "
			+ "riding on: '%s'" % caption)
	talk.close()
	await _await_lift(tower)
	await _frames(30)
	var off: int = 0
	for one: Follower in world.followers.walkers():
		off += 1 if tower.floor_of(one.global_position) == 5 and not one.at_seat() else 0
	_expect(tower.lift.stop == 5 and off == world.followers.walkers().size(),
			"and at the floor picked they all get off with the leader: %d of %d" % [off,
			world.followers.walkers().size()])
	world.followers.regroup()
	pass

# How many of the party stand on the lift's deck at its seats, at least 2 m in from its wall,
# riding it.
func _aboard(world: Overworld, tower: Tower) -> int:
	var found: int = 0
	for one: Follower in world.followers.walkers():
		var local: Vector3 = tower.lift.to_local(one.global_position)
		found += 1 if one.at_seat() and Vector2(local.x, local.z).length() \
				< TowerBuilding.SHAFT_RADIUS - 2.0 + 0.3 \
				and absf(local.y) < 0.5 else 0
	return found

# Counts every frame a Hunter's animal stands in the lift shaft's wall (anywhere round it but its
# doorway).
func _note_walled_animals(world: Overworld, tower: Tower) -> void:
	for one: Companion in world.followers.companions():
		var local: Vector3 = tower.lift.to_local(one.global_position)
		var plan: Vector2 = Vector2(local.x, local.z)
		if plan.length() > TowerBuilding.SHAFT_RADIUS - 0.3 \
				and plan.length() < TowerBuilding.SHAFT_OUTER + 0.3 \
				and absf(atan2(plan.x, plan.y)) > TowerBuilding.SHAFT_DOOR:
			_walled_animals += 1
	pass

# That Floor 1 is the keepers' alone, the Smith, the Merchant and the Healer each in a room of
# their own, the mirror in the Healer's, nobody else standing there; that the mirror only says
# nothing happens; and that the Merchant trades after a talk and the Smith raises a ring.
func _check_upstairs(world: Overworld, tower: Tower) -> void:
	var save_data: SaveData = GameState.save_data
	var hero: PlayerBody = world.player
	var merchant: Npc = tower.keepers.get_node("Merchant") as Npc
	var smith: Npc = tower.keepers.get_node("Smith") as Npc
	var mirror: TowerStation = tower.stations.get_node("Mirror") as TowerStation
	_expect(merchant.role == Npc.Role.MERCHANT and smith.role == Npc.Role.SMITH
			and tower.floor_of(merchant.global_position) == 1
			and tower.floor_of(smith.global_position) == 1,
			"the Merchant and the Smith keep Floor 1")
	var rooms: PackedStringArray = []
	var healer: Npc = tower.keepers.get_node("Healer") as Npc
	for thing: Node3D in [smith, merchant, healer, mirror]:
		rooms.append(String(TowerBuilding.room_of(tower.floor_of(thing.global_position),
				_plan(tower, thing.global_position))))
	_expect(rooms == PackedStringArray(["smith", "merchant", "healer", "healer"]),
			"each in a room of their own, the mirror in the Healer's: %s" % [rooms])
	var crowd: int = 0
	for child: Node in tower.folk.get_children():
		crowd += 1 if TowerBuilding.floor_at((child as Resident).home.y) == 1 else 0
	_expect(crowd == 0, "and nobody else waits on Floor 1: %d" % crowd)
	await _stand(hero, mirror.global_position)
	_expect(world.hud.prompt_text().contains("Look in the mirror"),
			"the mirror offers a look: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(2)
	_expect(world.hud._news.words() == "Nothing happens." and not hero.is_frozen(),
			"and looking in it, nothing happens yet: '%s'" % world.hud._news.words())
	save_data.inventory.currency = 100
	await _stand(hero, merchant.global_position + Vector3(1.2, 0.0, 0.0))
	_expect(world.hud.prompt_text().contains("Talk to"),
			"walking up to the Merchant offers a talk: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(2)
	world.conversation.closed.emit()
	await _frames(2)
	_expect(world.service.visible and hero.is_frozen(), "then the shop opens")
	var potions: int = save_data.inventory.holds(merchant.stock[0])
	_expect(save_data.buy(merchant.stock[0]) and save_data.inventory.holds(merchant.stock[0])
			== potions + 1, "buying fills the bag")
	world.service.closed.emit()
	await _frames(2)
	save_data.inventory.add(RING)
	var ring: Item = save_data.inventory.fitting(Article.Slot.RING)[0]
	_expect(save_data.wear_ring(save_data.leader(), ring) and save_data.raise_ring(ring)
			and ring.tier == 2, "and the Smith raises a ring a tier")
	pass

# That the ground floor's flight is walked up round the wall to Floor 1, the walker turning with
# it as a player would, and that the camera stays inside the walls on the way.
func _check_stairs(world: Overworld, tower: Tower) -> void:
	var hero: PlayerBody = world.player
	var span: Vector2 = TowerBuilding.stair_span(0)
	var middle: float = (TowerBuilding.STAIR_INNER + TowerBuilding.INNER) * 0.5
	await _stand(hero, tower.spot_on(0, TowerBuilding.plan_at(span.x - 0.15, middle)))
	world.followers.regroup()
	var outside: int = 0
	var walked: int = 0
	Input.action_press(&"move_up")
	while walked < 1200:
		var plan: Vector2 = _plan(tower, hero.global_position)
		var turn: float = TowerBuilding.angle_of(plan)
		var drift: float = clampf((plan.length() - middle) * 0.1, -0.3, 0.3)
		world.camera.face(rad_to_deg(turn + drift) - 90.0)
		await _frames(1)
		walked += 1
		outside += 0 if tower.holds(world.camera.global_position) else 1
		if tower.floor_of(hero.global_position) == 1 \
				and not TowerBuilding.within_span(turn, span):
			break
	Input.action_release(&"move_up")
	await _frames(10)
	_expect(tower.floor_of(hero.global_position) == 1 and walked < 360,
			"walking up the ground floor's flight round the wall reaches Floor 1 in %.1f s, at "
			% (float(walked) / 60.0) + "a walk's full pace: %s" % tower.to_local(
			hero.global_position))
	_expect(outside == 0, "and the camera never left the walls on the way: %d frames out"
			% outside)
	await _stand(hero, tower.to_global(TowerBuilding.stair_point(0, 0.6)))
	await _frames(60)
	var on_flight: float = lerpf(span.x, span.y, 0.6)
	var stood: bool = hero.on_stairs()
	var dashed: bool = hero.dash(-Vector3(cos(on_flight), 0.0, -sin(on_flight)))
	await _frames(2)
	_expect(stood and dashed and not hero.sliding and hero.dashing(),
			"dashing down the stairs from a standstill dashes, and never slides: stairs are run "
			+ "and dashed")
	var slid: PackedStringArray = []
	for share: float in [0.1, 0.35, 0.6, 0.85]:
		for across: float in [-1.4, 0.0, 1.4]:
			var turn: float = lerpf(span.x, span.y, share)
			var plan: Vector2 = TowerBuilding.plan_at(turn, middle + across)
			var spot: Vector3 = tower.to_global(Vector3(plan.x, TowerBuilding.floor_height(0)
					+ TowerBuilding.storey_height(0) * share + 0.3, plan.y))
			await _stand(hero, spot)
			await _frames(30)
			hero.dash(-Vector3(cos(turn), 0.0, -sin(turn)))
			await _frames(3)
			if hero.sliding:
				slid.append("%.2f/%.1f" % [share, across])
			await _frames(30)
	var base: Vector2 = TowerBuilding.plan_at(PI * 0.25, TowerBuilding.PLATFORM + 1.0)
	await _stand(hero, tower.to_global(Vector3(base.x, TowerBuilding.PLINTH - 0.3, base.y)))
	await _frames(30)
	hero.dash(Vector3(base.x, 0.0, base.y).normalized())
	await _frames(3)
	if hero.sliding:
		slid.append("the base's steps")
	_expect(slid.is_empty(), "and nowhere on the flight, nor down the base's steps, does a dash "
			+ "slide: %s" % [slid])
	await _frames(30)
	pass

# How much the camera plays while the lift carries the leader from one floor to another: how far
# its arm's length and its focus's height over their head stray, over the middle of the ride.
func _ride_play(world: Overworld, tower: Tower, from: int, to: int) -> Vector2:
	var arms: PackedFloat32Array = []
	var heights: PackedFloat32Array = []
	var low: float = TowerBuilding.floor_height(mini(from, to))
	var rise: float = absf(TowerBuilding.floor_height(to) - TowerBuilding.floor_height(from))
	await _frames(2)
	while tower.lift.moving():
		var height: float = tower.lift.position.y - low
		if height > rise * 0.2 and height < rise * 0.8:
			arms.append(world.camera.arm_length())
			heights.append(world.camera.focus.y - world.player.global_position.y)
		_note_walled_animals(world, tower)
		await _frames(1)
	if arms.is_empty():
		return Vector2(INF, INF)
	return Vector2(Array(arms).max() - Array(arms).min(),
			Array(heights).max() - Array(heights).min())

# A point of the world on the building's own plan.
func _plan(tower: Tower, point: Vector3) -> Vector2:
	var local: Vector3 = tower.to_local(point)
	return Vector2(local.x, local.z)

# That walking out of the doorway puts the party outside, as it is outside, the place named for
# the region and the journey saved on its own.
func _check_leaving(world: Overworld, tower: Tower) -> void:
	var hero: PlayerBody = world.player
	var journey: String = GameState.save_data.journey
	var autos: int = _autosaves(journey)
	await _stand(hero, tower.spot_on(0, Vector2(0.0, TowerBuilding.INNER - 2.0)))
	world.followers.regroup()
	world.camera.face(180.0)
	world.camera.jump_to_target()
	GameState._last_autosave = -1
	await _frames(4)
	Input.action_press(&"move_up")
	await _frames(90)
	Input.action_release(&"move_up")
	await _frames(10)
	var outside: Vector3 = tower.to_local(hero.global_position)
	_expect(not world._indoors and GameState.save_data.in_world
			and world.place() != GameState.TOWER_PLACE,
			"out through the doorway the party is outside: %s, '%s'" % [outside, world.place()])
	var given: bool = false
	for one: Character in GameState.save_data.party():
		given = given or one.ridden() != null or one.kept() != null or one.summoned() != null
	var waited: int = 0
	while _shows_ways(world) != given and waited < 900:
		await _frames(1)
		waited += 1
	_expect(_shows_ways(world) == given,
			"and has its mounts, animals and summons back: %s, in %.1f s" % [given,
			float(waited) / 60.0])
	_expect(_autosaves(journey) > autos, "and walking out saved the journey on its own")
	pass

# That a rider's mount waits outside the Tower for them: brought to them as they come out and
# climbed onto; left at a hitching spot to one side of the door as they go back in, getting down
# at the doorway, and walking in on foot; and brought round the outside of the tower to them when
# they come out of another door, never through the building.
func _check_stable(world: Overworld, tower: Tower) -> void:
	var aeron: Follower = null
	for one: Follower in world.followers.walkers():
		aeron = one if one.record.id == &"aeron" else aeron
	if aeron == null or aeron.mount_kept == null:
		_expect(false, "Aeron marches, and keeps a mount")
		return
	await _walk_to(world, tower, Vector2(0.0, MountStable.HITCH_REACH + 4.0))
	var waited: int = await _until(func() -> bool: return aeron.riding(), 900)
	_expect(aeron.riding(), "coming out, Aeron has his mount brought and climbs on: in %.1f s"
			% (float(waited) / 60.0))
	_note_getting_down(aeron, tower)
	await _walk_to(world, tower, Vector2(0.0, TowerBuilding.INNER - 4.0))
	waited = await _until(func() -> bool: return tower.holds(aeron.global_position), 600)
	_expect(_got_down_at > MountStable.ALIGHT_REACH - 1.5,
			"riding up to the Tower, he gets down out at the foot of its base, %.1f m from its "
			% _got_down_at + "middle, not at the door")
	var horse: Creature = tower.stable.mount_of(aeron)
	_expect(not aeron.riding() and tower.holds(aeron.global_position) and horse != null,
			"going back in, he gets down at the foot of the base and walks in on foot")
	await _frames(600)
	var hitched: Vector2 = _plan(tower, horse.global_position) if horse != null else Vector2.ZERO
	var aside: float = rad_to_deg(absf(angle_difference(TowerBuilding.angle_of(hitched), 0.0)))
	_expect(hitched.length() > MountStable.HITCH_REACH - 1.0 and aside > 10.0,
			"and his mount waits outside, %.1f m out and %.0f° to one side of the door, clear of "
			% [hitched.length(), aside] + "the way in")
	var nearest: float = INF
	await _walk_to(world, tower, Vector2(8.0, 0.0))
	await _walk_to(world, tower, Vector2(MountStable.HITCH_REACH + 4.0, 0.0))
	waited = 0
	var flicks: int = 0
	var last: float = horse.global_rotation.y if is_instance_valid(horse) else 0.0
	var turned: float = 0.0
	while not aeron.riding() and waited < 900:
		if is_instance_valid(horse):
			nearest = minf(nearest, _plan(tower, horse.global_position).length())
			var change: float = rad_to_deg(angle_difference(last, horse.global_rotation.y))
			if absf(change) > 1.0 and absf(turned) > 1.0 and signf(change) != signf(turned):
				flicks += 1
			turned = change
			last = horse.global_rotation.y
		await _frames(1)
		waited += 1
	_expect(aeron.riding() and nearest > TowerBuilding.RADIUS + 2.0,
			"out of the east door, it comes round the outside of the tower to him (never nearer "
			+ "than %.1f m) and he climbs on: in %.1f s" % [nearest, float(waited) / 60.0])
	_expect(flicks <= 1, "turning smoothly the whole way, never twitching back and forth: %d"
			% flicks)
	await _walk_to(world, tower, Vector2(8.0, 0.0))
	var walked_in: Callable = func() -> bool:
		return not aeron.riding() and tower.holds(aeron.global_position)
	await _until(walked_in, 600)
	horse = tower.stable.mount_of(aeron)
	var hitched_there: bool = horse != null
	var save_data: SaveData = GameState.save_data
	save_data.enlist(aeron.record, false)
	world.party_panel.changed.emit()
	await _frames(30)
	_expect(hitched_there and not is_instance_valid(horse) and not is_instance_valid(aeron),
			"standing a rider down while his mount waits outside lets the mount go")
	pass

# Notes how far from the Tower's middle a rider is when they get down from their mount, watching
# alongside whatever else runs (called without waiting on it).
func _note_getting_down(rider: Walker, tower: Tower) -> void:
	_got_down_at = -1.0
	for step: int in range(1200):
		if not is_instance_valid(rider) or not rider.riding():
			break
		await _frames(1)
	if is_instance_valid(rider):
		_got_down_at = _plan(tower, rider.global_position).length()
	pass

# Walks the leader to a spot of the Tower's plan as a player would, steering toward it.
func _walk_to(world: Overworld, tower: Tower, goal: Vector2) -> void:
	Input.action_press(&"move_up")
	for step: int in range(1200):
		var toward: Vector2 = goal - _plan(tower, world.player.global_position)
		if toward.length() < 1.0:
			break
		world.camera.face(rad_to_deg(atan2(-toward.x, -toward.y)))
		await _frames(1)
	Input.action_release(&"move_up")
	await _frames(10)
	pass

# Waits until a test holds, for at most a number of frames, and says how many it waited.
func _until(test: Callable, most: int) -> int:
	var waited: int = 0
	while not test.call() and waited < most:
		await _frames(1)
		waited += 1
	return waited

# That followers left far behind, catching up with a leader who stands with the Tower's wall at
# their back, come to stand inside the hall beside them rather than in the wall where their
# places behind the leader fall.
func _check_unstuck() -> void:
	var world: Overworld = get_tree().current_scene as Overworld
	var tower: Tower = world.tower
	var hero: PlayerBody = world.player
	await _stand(hero, world.terrain.ground_at(tower.to_global(Vector3(0.0, 0.0, 70.0))))
	await _frames(30)
	var turn: float = PI * 0.25
	var plan: Vector2 = TowerBuilding.plan_at(turn, TowerBuilding.INNER - 1.0)
	hero.global_position = tower.spot_on(0, plan) + Vector3.UP * 0.1
	hero.rotation.y = turn
	hero.reset_physics_interpolation()
	await _frames(30)
	var inside: int = 0
	for one: Follower in world.followers.walkers():
		inside += 1 if tower.holds(one.global_position) else 0
	_expect(_stuck(world).is_empty() and inside == world.followers.walkers().size(),
			"followers catching up with a leader backed against the Tower's wall stand in the "
			+ "hall, not in the wall: %d inside, %s stuck" % [inside, _stuck(world)])
	pass

# The followers whose bodies stand in the Tower's stone: touching a wall, or inside one (the
# Tower's tower wall or the lift shaft's, read off its plan, since a body wholly inside a wall's
# shell touches nothing).
func _stuck(world: Overworld) -> PackedStringArray:
	var found: PackedStringArray = []
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for one: Follower in world.followers.walkers():
		var feet: CollisionShape3D = one.get_node(^"Feet") as CollisionShape3D
		var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		query.shape = feet.shape
		query.collision_mask = PhysicsLayers.WORLD
		query.exclude = [one.get_rid()]
		query.transform = Transform3D(Basis.IDENTITY, one.global_position + feet.position
				+ Vector3.UP * 0.1)
		var reach: float = _plan(world.tower, one.global_position).length()
		var in_wall: bool = reach > TowerBuilding.INNER and reach < TowerBuilding.RADIUS \
				or reach > TowerBuilding.SHAFT_RADIUS and reach < TowerBuilding.SHAFT_OUTER
		if not space.intersect_shape(query, 1).is_empty() or in_wall:
			found.append(String(one.record.id))
	return found

# That a journey continued from a spot on the Tower's base, in its doorway, under its colonnade,
# inside its walls, or even in its wall (as a save from the first, smaller tower may hold) stands
# the party on the stone there, not in it, and lets them walk.
func _check_continue() -> void:
	var stood: PackedStringArray = []
	for spot: Vector2 in [Vector2(0.0, TowerBuilding.INNER + 0.5), Vector2(0.0, 6.0),
			Vector2(15.2, 15.2), Vector2(14.0, 14.0)]:
		GameState.save_data.in_world = true
		GameState.save_data.world_position = spot
		get_tree().change_scene_to_file("res://world/overworld.tscn")
		await _frames(10)
		var world: Overworld = get_tree().current_scene as Overworld
		var hero: PlayerBody = world.player
		hero.shelter(9999.0)
		var height: float = world.tower.to_local(hero.global_position).y
		var start: Vector3 = hero.global_position
		Input.action_press(&"move_up")
		await _frames(40)
		Input.action_release(&"move_up")
		var moved: float = Walker.flat(hero.global_position - start).length()
		if absf(height - TowerBuilding.PLINTH) > 0.2 or moved < 1.0:
			stood.append("%s at %.2f m, moved %.1f m" % [spot, height, moved])
	_expect(stood.is_empty(), "a journey continued on the Tower's base, in its doorway or "
			+ "inside it stands on the stone and walks on: %s" % [stood])
	pass

# Whether the party shows anything but its people on foot: a mount, an animal or a summon.
func _shows_ways(world: Overworld) -> bool:
	var shown: bool = world.player.riding() or not world.followers.companions().is_empty() \
			or not world.followers.summoned().is_empty()
	for one: Follower in world.followers.walkers():
		shown = shown or one.riding()
	return shown

# How many residents stand off solid floor.
func _astray(tower: Tower) -> int:
	var count: int = 0
	for child: Node in tower.folk.get_children():
		var one: Resident = child as Resident
		var floor_index: int = TowerBuilding.floor_at(one.position.y)
		count += 0 if TowerBuilding.walkable(floor_index, Vector2(one.position.x,
				one.position.z), 0.5) else 1
	return count

# How many saves a journey has that the game made on its own.
func _autosaves(journey: String) -> int:
	return SaveManager.entries(journey).filter(
			func(entry: SaveEntry) -> bool: return entry.kind == SaveEntry.Kind.AUTO).size()

# Sets the leader down at a spot and lets the prompts catch up.
func _stand(hero: PlayerBody, at: Vector3) -> void:
	hero.global_position = at + Vector3.UP * 0.1
	hero.reset_physics_interpolation()
	await _frames(8)
	pass

# Waits until the lift has stopped, for at most a minute of game time.
func _await_lift(tower: Tower) -> void:
	await _frames(2)
	var waited: int = 0
	while tower.lift.moving() and waited < 3600:
		await _frames(1)
		waited += 1
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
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
