extends Node

var _fails: int = 0
var _left_lying_in: Node = null
var _lock_changes: int = 0

# Walks the sands: the camera, the trail, the map, a recruit, and the packs —
# wandering, seeing in a cone, running the party down — and the fights met where they touch.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	var first_run: SaveData = GameState.new_run()
	first_run.member(&"aeron").taken.assign([&"domination/gift", &"domination/f_left"])
	first_run.member(&"gwendolyn").taken.assign([&"domination/gift"])
	GameState.start_run(first_run)
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(4)
	var world: Overworld = get_tree().current_scene as Overworld
	world.turn_based = true
	var hero: PlayerBody = world.player
	var camera: WorldCamera = world.camera
	_expect(hero.global_position.distance_to(world.tower.arrival().origin) < 1.0,
			"commander starts at home, inside the Tower's south door")
	_expect(camera.current and camera.target == hero, "the fixed eye follows the commander")
	var framing: CameraFraming = WorldCamera.FRAMING
	_expect(camera.angle == framing.angle and camera.distance == framing.distance
			and camera.fov == framing.fov,
			"the sands are seen through the shared framing: %.0f° down, %.0f m back" % [
			camera.angle, camera.distance])
	var mustered: Array[Follower] = world.followers.walkers()
	var high: float = 0.0
	var apart: float = 0.0
	var tight: float = 99.0
	for one: Follower in mustered:
		high = maxf(high, absf(one.global_position.y - hero.global_position.y))
		apart = maxf(apart, one.global_position.distance_to(hero.global_position))
		tight = minf(tight, one.global_position.distance_to(hero.global_position))
		for other: Follower in mustered:
			if other != one:
				tight = minf(tight, one.global_position.distance_to(other.global_position))
	print("muster: high %.2f apart %.2f tight %.2f, leader at %s, followers at %s" % [high, apart,
			tight, hero.global_position, mustered.map(func(one: Follower) -> Vector3:
			return one.global_position)])
	_expect(high < 0.2, "the party musters on the ground, not in the air: %.2f m up" % high)
	_expect(apart < 6.0 and mustered.size() == GameState.save_data.party().size() - 1,
			"standing behind the leader from the first frame: %d of them, %.1f m back" %
			[mustered.size(), apart])
	_expect(tight > 0.7, "and not inside each other: %.2f m apart" % tight)
	var facing: Vector3 = Vector3(-sin(hero.rotation.y), 0.0, -cos(hero.rotation.y))
	var flank: Vector3 = facing.cross(Vector3.UP).normalized()
	var sides: Array[float] = []
	var depths: Array[float] = []
	for one: Follower in mustered:
		var offset: Vector3 = one.global_position - hero.global_position
		sides.append(offset.dot(flank))
		depths.append(offset.dot(facing))
	print("diamond sides %s depths %s" % [sides, depths])
	_expect(depths.min() < -0.5, "the party rides behind the leader, never ahead")
	_expect(sides.min() < -1.0 and sides.max() > 1.0,
			"two of them hold the flanks of a diamond: %.1f and %.1f" % [sides.min(), sides.max()])
	var tail: int = 0
	for index: int in range(mustered.size()):
		if absf(sides[index]) < 0.5 and depths[index] < -2.5:
			tail += 1
	_expect(tail == 0 and mustered.size() == SaveData.PARTY_SIZE - 1,
			"and nobody holds its tail, a party being three: %d behind the leader"
			% mustered.size())
	await _frames(30)
	var drifted: float = 0.0
	for one: Follower in mustered:
		drifted = maxf(drifted, absf(one.global_position.y - hero.global_position.y))
	_expect(drifted < 0.2, "and they stay grounded while nobody walks: %.2f m" % drifted)
	var right: Vector3 = Walker.flat(camera.global_basis.x).normalized()
	var back: Vector3 = Walker.flat(camera.global_basis.z).normalized()
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0, 45.0))
	await _frames(20)
	var start: Vector3 = hero.global_position
	Input.action_press(&"move_right")
	await _frames(60)
	Input.action_release(&"move_right")
	await _frames(20)
	var moved: Vector3 = hero.global_position - start
	_expect(moved.dot(right) > 4.0 and absf(moved.dot(back)) < 0.25,
			"right moves along the screen's right: %s" % moved)
	_expect(hero.heading.dot(right) > 0.9, "and turns the commander to face it")
	start = hero.global_position
	Input.action_press(&"move_up")
	await _frames(30)
	Input.action_release(&"move_up")
	await _frames(20)
	moved = hero.global_position - start
	_expect(moved.dot(back) < -1.5 and absf(moved.dot(right)) < 0.25, "up moves up the screen")
	await _check_models(world, hero)
	var seen: Vector2 = camera.unproject_position(hero.global_position + Vector3.UP)
	var screen: Vector2 = get_viewport().get_visible_rect().size
	_expect(absf(seen.x - screen.x * 0.5) < 160.0 and seen.y > screen.y * 0.5
			and seen.y < screen.y * 0.85,
			"the eye keeps the leader in the middle and low, the world ahead of them: %s" % seen)
	var bearing: float = rad_to_deg(atan2(-camera.global_basis.z.x, -camera.global_basis.z.z))
	_expect(absf(angle_difference(deg_to_rad(bearing), deg_to_rad(camera.bearing + 180.0))) < 0.01,
			"the eye looks along its bearing: %.1f" % bearing)
	var tower: Tower = world.tower
	var looked: float = camera.bearing
	camera.face(45.0)
	right = Walker.flat(camera.global_basis.x).normalized()
	hero.global_position = world.terrain.ground_at(tower.global_position - right * 30.0)
	await _frames(2)
	Input.action_press(&"move_right")
	await _frames(240)
	Input.action_release(&"move_right")
	var short: float = (hero.global_position - tower.global_position).dot(right)
	camera.face(looked)
	right = Walker.flat(camera.global_basis.x).normalized()
	_expect(short < -TowerBuilding.RADIUS and short > -TowerBuilding.COLONNADE
			and not tower.holds(hero.global_position),
			"up the Tower's steps and between its columns, its wall stops the commander: %.2f"
			% short)
	var shore: Vector3 = _waterline(world, right)
	hero.global_position = world.terrain.ground_at(shore - right * 8.0)
	await _frames(2)
	Input.action_press(&"move_right")
	var wading: float = 0.0
	var dry: float = 0.0
	var swam: bool = false
	for step: int in range(720):
		await _frames(1)
		var pace: float = Walker.flat(hero.velocity).length()
		if hero.water.y <= 0.0:
			dry = maxf(dry, pace)
		elif hero.water.y > 0.3 and not hero.swimming:
			wading = maxf(wading, pace)
		swam = swam or hero.swimming
		if hero.swimming and hero.water.y > Walker.SWIM_FROM + 1.0:
			break
	Input.action_release(&"move_right")
	var afloat: float = hero.water.x - hero.global_position.y
	print("shore: %.1f m/s on sand, %.1f wading, swimming %s in %.1f m, %.2f m under the surface" % [
			dry, wading, swam, hero.water.y, afloat])
	_expect(wading > 0.0 and wading < dry * 0.95,
			"no wall holds the commander at the sea: he wades in, slower the deeper it gets")
	_expect(swam and hero.body.is_swimming() and absf(afloat - Walker.FLOAT_DEPTH) < 0.3,
			"and past chest deep he swims, afloat at the surface: %.2f m under" % afloat)
	await _frames(roundi((Follower.LINGER_AFTER + 1.0) * 60.0))
	var over: float = _shoulders_over(hero)
	var swimmers: int = 0
	var idle: int = 0
	for one: Follower in world.followers.walkers():
		swimmers += 1 if one.swimming else 0
		idle += 1 if one.swimming and one.lingering else 0
	print("swim: treading water, the shoulders %.2f m over the surface; %d swimming, %d lingering"
			% [over, swimmers, idle])
	_expect(over > 0.0, "treading water, the shoulders stay over the surface: %.2f m" % over)
	_expect(swimmers > 0 and idle == 0,
			"and a companion swimming never lingers, however long the leader waits: %d of %d"
			% [idle, swimmers])
	for one: Follower in world.followers.walkers():
		one._still = 0.0
	hero.global_position = world.terrain.ground_at(shore - right * 8.0)
	await _frames(20)
	_expect(not hero.swimming and not hero.body.is_swimming(),
			"and he stands again on dry land")
	world.deep_guard.calm()
	var at_sea: Vector3 = shore + right * 80.0
	var kept: Vector3 = world.site.clearing(at_sea, camera.yaw())
	_expect(Walker.flat(kept - at_sea).length() < 0.01,
			"a spot with no dry ground in reach keeps its own spot: %s" % kept)
	var named: Array[Node3D] = world.site.blockers(tower.global_position, camera.yaw())
	_expect(named.has(tower.building.body) and tower.building.body.is_ancestor_of(
			tower.building.body.find_children("*", "MultiMeshInstance3D", false, false)[0]),
			"and names what stands on the field, to hide it, the Tower's stone with all that is "
			+ "drawn of it: %s" % [named])
	await _frames(2)
	_expect(GameState.save_data.in_world and GameState.save_data.world_position.distance_to(
			Vector2(hero.global_position.x, hero.global_position.z)) < 0.01,
			"the journey tracks where the leader stands")
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0, 45.0))
	await _frames(40)
	var line: Array[Follower] = world.followers.walkers()
	var closest: float = 99.0
	for one: Follower in line:
		closest = minf(closest, one.global_position.distance_to(hero.global_position))
		for other: Follower in line:
			if other != one:
				closest = minf(closest, one.global_position.distance_to(other.global_position))
	print("party spacing %.2f m" % closest)
	_expect(closest > 0.7, "the party never stands inside itself: %.2f m apart" % closest)
	var mate: Follower = line[0]
	hero.freeze(PlayerBody.Hold.PANEL)
	mate.global_position = hero.global_position
	await _frames(2)
	_expect(mate.crowd_push().length() > 0.0,
			"a marcher pressed against the leader feels the push")
	await _frames(40)
	_expect(mate.global_position.distance_to(hero.global_position) > 0.6
			and mate.crowd_push().is_zero_approx(),
			"and steps out of them: %.2f m" %
			mate.global_position.distance_to(hero.global_position))
	hero.freeze(PlayerBody.Hold.BANTER)
	hero.thaw(PlayerBody.Hold.PANEL)
	_expect(hero.is_frozen() and hero.holds().size() == 1
			and hero.holds()[0] == PlayerBody.Hold.BANTER,
			"one hold let go leaves the player held by the other")
	hero.thaw(PlayerBody.Hold.BANTER)
	_expect(not hero.is_frozen(), "and the last one let go frees them")
	var faced: Vector3 = mate.heading
	Input.action_press(&"move_up")
	await _frames(40)
	Input.action_release(&"move_up")
	await _frames(10)
	_expect(mate.heading.distance_to(faced) > 0.1 and mate.heading.dot(
			Walker.flat(mate.velocity).normalized()) > 0.5,
			"and everyone faces the way they walk")
	var walkers: float = float(Performance.get_custom_monitor(&"game/walkers"))
	var grass: float = float(Performance.get_custom_monitor(&"game/grass_tiles"))
	_expect(Performance.has_custom_monitor(&"game/scatter_instances") and walkers > 0.0
			and grass > 0.0, "the world graphs what it carries in the debugger: %d walkers, %d grass "
			% [walkers, grass] + "tiles")
	await _check_turning(world, hero)
	var faded: float = 0.0
	for drawn: Node in tower.building.body.find_children("*", "GeometryInstance3D", false, false):
		faded = maxf(faded, (drawn as GeometryInstance3D).transparency)
	var aside: Vector2 = TowerBuilding.plan_at(PI * 0.25, TowerBuilding.RADIUS + 1.5)
	hero.global_position = tower.spot_on(0, aside) + Vector3.UP * 0.1
	hero.reset_physics_interpolation()
	camera.face(225.0)
	camera.jump_to_target()
	await _frames(2)
	var held: float = camera.arm_length()
	var sight: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			camera.global_position, camera.focus)
	sight.collision_mask = WorldCamera.ARM_MASK
	var blocked: bool = not world.get_world_3d().direct_space_state.intersect_ray(sight).is_empty()
	var asked: World3D = world.get_world_3d()
	var above: Vector3 = hero.global_position + Vector3.UP * 4.0
	var below: Vector3 = above + Vector3.DOWN * 8.0
	var first: PhysicsIntersectRayResult3D = SpaceQuery.ray(asked, above, below,
			SpaceQuery.EVERYTHING, hero.get_rid())
	var stood: float = first.get_position().y if first != null else INF
	var second: PhysicsIntersectRayResult3D = SpaceQuery.ray(asked, above, below,
			SpaceQuery.EVERYTHING, hero.get_rid())
	_expect(first != null and first == second and absf(stood - hero.global_position.y) < 0.5
			and SpaceQuery.blocked(asked, above, below)
			and not SpaceQuery.blocked(asked, above, above + Vector3.UP * 8.0),
			"the game's physics queries (SpaceQuery, Godot 4.8's into-a-result queries) find the "
			+ "floor under the leader past their own body and write every answer into one "
			+ "reused result")
	print("arm %.1f of %.1f" % [held, camera.full_reach()])
	_expect(held < camera.full_reach() - 2.0 and not blocked and faded == 0.0,
			"with the tower behind the leader the camera comes in on its arm, in front of the "
			+ "wall, which is never faded: %.1f of %.1f m" % [held, camera.full_reach()])
	_expect(hero.body.faded() < 1.0 if held < WorldCamera.NEAR_FADE else true,
			"and the leader is faded only once the camera is all but inside their head: %.2f"
			% hero.body.faded())
	var against: Vector2 = TowerBuilding.plan_at(PI * 0.25, TowerBuilding.RADIUS + 0.45)
	hero.global_position = tower.spot_on(0, against) + Vector3.UP * 0.1
	hero.reset_physics_interpolation()
	camera.face(225.0)
	camera.jump_to_target()
	await _frames(2)
	var head: Vector3 = hero.global_position + Vector3.UP * WorldCamera.FRAMING.pivot
	var on_screen: Vector2 = camera.unproject_position(head)
	_expect(not camera.is_position_behind(head)
			and get_viewport().get_visible_rect().has_point(on_screen)
			and camera.global_position.y < head.y + 0.3 and hero.body.faded() == 1.0,
			"pressed against the tower with the camera on its side, the camera comes in to the "
			+ "leader's face and looks at it, never over their head: %.2f m out, %.2f over it"
			% [camera.arm_length(), camera.global_position.y - head.y])
	_expect(WorldCamera.ARM_MASK & PhysicsLayers.BARRIERS == 0
			and WorldCamera.ARM_MASK & PhysicsLayers.GROUND != 0,
			"the arm stops at the ground and at anything solid, and passes the trees")
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0, 45.0))
	await _frames(4)
	var early: float = camera.arm_length()
	await _frames(150)
	_expect(early < camera.full_reach() - 1.0 and camera.arm_length() > early + 1.0,
			"and once the way is clear it lets the arm back out slowly, not at once: %.1f, then "
			% early + "%.1f of %.1f m" % [camera.arm_length(), camera.full_reach()])
	_expect(hero.body.faded() == 1.0, "and the leader is whole again: %.2f" % hero.body.faded())
	var shard: Pickup = world.actors.get_node("Relic1") as Pickup
	var potion: Article = load("res://items/library/life_potion.tres") as Article
	shard.extras.assign([potion, potion])
	var charm: Article = load("res://items/library/ring_of_might.tres") as Article
	var potions: int = GameState.save_data.inventory.holds(potion)
	hero.global_position = shard.global_position
	for one: Follower in world.followers.walkers():
		one._still = 0.0
	await _frames(6)
	_expect(GameState.save_data.inventory.holds(charm) == 0
			and not GameState.save_data.relics_found.has(&"shard_dune")
			and world.hud.cue.visible and world.hud.prompt_text() == "Take Ring of Might and 1 More"
			and world.hud.cue_row.get_child(0).theme_type_variation == &"KeyCap"
			and world.hud.cue_rule.over_world
			and (world.hud.cue_rule.material as ShaderMaterial).shader == Hairline.WORLD_INK
			and is_equal_approx(world.hud.cue_rule.size.x, world.hud.cue_row.size.x),
			"walking onto a relic takes nothing: it offers itself on the interact key, the key "
			+ "on its pill and the words outlined over a hairline as wide as they are, with no "
			+ "box: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(6)
	var notes: Array[Node] = world.hud.notices.get_children()
	var noted: PackedStringArray = []
	for note: Node in notes:
		for label: Node in note.find_children("*", "Label", true, false):
			noted.append((label as Label).text)
	_expect(GameState.save_data.inventory.holds(charm) == 1
			and GameState.save_data.inventory.holds(potion) == potions + 2
			and GameState.save_data.relics_found.has(&"shard_dune") and not world.hud.cue.visible,
			"the interact key takes everything it holds, once")
	_expect(notes.size() == 2 and noted.has("Ring of Might") and noted.has("Life Potion")
			and noted.has("×2") and (notes[1] as Control).position.y
			> (notes[0] as Control).position.y and world.hud.taken_head.visible
			and (notes[0] as Control).theme_type_variation == &"Clear",
			"and a notice for each thing taken, one under the other, under the small word that "
			+ "heads them, in no box: %s" % ", ".join(noted))
	var first_note: Control = notes[0] as Control if notes.size() > 0 else null
	var second_note: Control = notes[1] as Control if notes.size() > 1 else null
	var widest: float = 0.0
	for note: Node in notes:
		widest = maxf(widest, (note as Control).get_combined_minimum_size().x)
	_expect(first_note != null and second_note != null
			and is_equal_approx(first_note.size.x, second_note.size.x)
			and is_equal_approx(first_note.size.x, widest)
			and is_equal_approx(world.hud.taken_rule.get_global_rect().end.x,
			first_note.get_global_rect().end.x)
			and first_note.get_child(0).get_child_count() == 3
			and first_note.get_global_rect().position.x < 100.0
			and first_note.get_global_rect().end.y > world.hud.notices.get_global_rect().end.y
			- first_note.size.y * 2.5,
			"the notices stand at the bottom left, every one as wide as the widest, the count "
			+ "on the name's line, the rule over them running exactly as far: %.0f px"
			% (first_note.size.x if first_note != null else 0.0))
	hero.global_position += Vector3(0.5, 0.0, 0.0)
	hero.interacted.emit()
	await _frames(6)
	_expect(GameState.save_data.inventory.holds(charm) == 1, "no double count")
	world.hud.notice_item(charm, 1)
	PauseMenu.open()
	await _frames(4)
	_expect(world.hud.notices.get_child_count() == 0,
			"opening the pause menu puts the notices of what was taken away")
	PauseMenu.close()
	await _frames(4)
	await _frames(roundi((WorldHud.NOTICE_IN + WorldHud.NOTICE_HOLD + WorldHud.NOTICE_FADE)
			* 60.0) + 20)
	_expect(world.hud.notices.get_child_count() == 0 and not world.hud.taken_head.visible,
			"and the notices fade away after a while, the word over them with the last")
	await _check_recruits(world)
	var pack: EnemyGroup = world.actors.get_node("Pack1") as EnemyGroup
	_expect(pack.figures.size() == pack.encounter.foes.size(),
			"every foe of the pack walks the sands: %d" % pack.figures.size())
	hero.global_position = world.terrain.ground_at(pack.home + Vector3(0.0, 0.0, 60.0))
	await _frames(20)
	var placed: Vector3 = pack.where()
	var roamed: float = 0.0
	var strayed: float = 0.0
	for tick: int in range(900):
		await _frames(1)
		roamed = maxf(roamed, Walker.flat(pack.where() - placed).length())
		strayed = maxf(strayed, Walker.flat(pack.where() - pack.home).length())
	_expect(roamed > 1.0 and strayed <= pack.wander_radius + 1.0
			and pack.mood == EnemyGroup.Mood.CALM,
			"a pack wanders round its home while it has not seen anyone: %.1f m, never past %.1f"
			% [roamed, strayed])
	var faint: int = 0
	for figure: Avatar in pack.figures:
		faint += 1 if figure.faded() < 1.0 else 0
	_expect(faint == 0, "and is seen whole from %.0f m off, as from anywhere: %d faded"
			% [Walker.flat(pack.where() - hero.global_position).length(), faint])
	var ahead: Vector3 = pack.facing()
	hero.global_position = world.terrain.ground_at(pack.where() - ahead * 6.0)
	await _frames(10)
	_expect(pack.mood == EnemyGroup.Mood.CALM and world.battle == null,
			"it does not see what is behind it")
	pack.set_physics_process(false)
	hero.global_position = world.terrain.ground_at(pack.where() + ahead * 8.0)
	await _frames(2)
	pack.set_physics_process(true)
	await _frames(4)
	_expect(pack.mood == EnemyGroup.Mood.ALERT, "but notices the party in front of it")
	await _frames(roundi(pack.alert_time * 60.0) + 4)
	_expect(pack.mood == EnemyGroup.Mood.CHASE, "and runs at them")
	await _frames(20)
	var chasing: String = String(pack.figures[0]._player.current_animation)
	_expect(chasing.ends_with("run") or chasing.ends_with("walk"),
			"on its legs, not gliding in the pose it noticed them with: %s" % chasing)
	hero.freeze(PlayerBody.Hold.PANEL)
	hero.thaw(PlayerBody.Hold.PANEL)
	var waited: int = 0
	while world.battle == null and waited < 600:
		await _frames(1)
		waited += 1
	var push_gap: float = world.battle.camera.global_position.distance_to(camera.global_position) \
			if world.battle != null else 99.0
	await _frames(30)
	var battle: Battle = world.battle
	_expect(battle != null and battle.hosted and get_tree().current_scene == world,
			"touching starts the battle in place: %d ticks" % waited)
	_expect(battle.camera.current, "the battle camera takes over")
	_expect(push_gap < 4.0,
			"and pushes in from where the eye stood rather than cutting: %.1f m" % push_gap)
	_expect(not hero.visible and not world.followers.visible and not pack.visible,
			"the walkers and the pack step aside for the units")
	_expect(world.actors.process_mode == Node.PROCESS_MODE_DISABLED and not world.hud.visible,
			"the sands hold still")
	var at: Vector2 = GameState.save_data.world_position
	var spot: Vector3 = Vector3(at.x, 0.0, at.y)
	var toward: float = Walker.flat(battle.global_basis.x).normalized().dot(
			Walker.flat(pack.where() - hero.global_position).normalized())
	_expect(toward > cos(PI / 4.0) - 0.01,
			"turned so the party's side faces the way it came: %.2f" % toward)
	var clashing: PackedStringArray = []
	for child: Node in world.actors.get_children():
		var prop: Node3D = child as Node3D
		if prop == null or not prop.visible \
				or not (prop is StaticBody3D or prop is EnemyGroup or prop is Pickup):
			continue
		var local: Vector3 = battle.to_local(prop.global_position)
		if absf(local.x) < Battle.FOOTPRINT.x * 0.5 and absf(local.z) < Battle.FOOTPRINT.z * 0.5:
			clashing.append(prop.name)
	_expect(clashing.is_empty(), "nothing solid stands on the battlefield: %s" % clashing)
	var space: World3D = world.get_world_3d()
	var reshaped: float = 0.0
	for across: float in [-0.5, -0.25, 0.0, 0.25, 0.5]:
		for deep: float in [-0.5, 0.0, 0.5]:
			var under: Vector3 = battle.to_global(Vector3(Battle.FOOTPRINT.x * across, 0.0,
					Battle.FOOTPRINT.z * deep))
			reshaped = maxf(reshaped, absf(GroundRay.point_below(space, under).y
					- world.terrain.height_at(under.x, under.z)))
	_expect(reshaped < 0.08,
			"the fight leaves the ground as it is: %.3f m from the heightmap" % reshaped)
	_expect(battle.camera.shot == BattleCamera.Shot.FIELD and battle.cycle.current == null,
			"the party walks on under a wide shot")
	var marched: int = 0
	var gaps: PackedStringArray = []
	for unit: Entity in battle.units():
		var gap: float = _seat_gap(battle, unit)
		gaps.append("%.1f" % gap)
		if gap > 0.5:
			marched += 1
	_expect(marched == battle.units().size(),
			"everyone is still walking on from where they stood: %s" % ", ".join(gaps))
	var opening: int = 0
	while battle.cycle.round_number < 1 and opening < 600:
		await _frames(1)
		opening += 1
	await _frames(20)
	var seated: int = 0
	for unit: Entity in battle.units():
		if _seat_gap(battle, unit) < 0.5:
			seated += 1
	_expect(seated == battle.units().size(), "and stands in its seat once the march is done: %d"
			% seated)
	var turned: int = 0
	for unit: Entity in battle.units():
		var their_way: Vector3 = Walker.flat(battle.enemy_middle(unit) - unit.global_position)
		if Walker.flat(-unit.global_basis.z).normalized().dot(their_way.normalized()) > 0.9:
			turned += 1
	_expect(turned == battle.units().size(),
			"everyone facing their enemies from the moment the fight starts: %d of %d"
			% [turned, battle.units().size()])
	var floating: float = 0.0
	for unit: Entity in battle.units():
		floating = maxf(floating, absf(unit.global_position.y
				- GroundRay.point_below(space, unit.global_position).y))
	_expect(floating < 0.02, "every unit stands on the ground under it: %.3f m off" % floating)
	var lineup: Array[Entity] = battle.formation.line_of(Entity.Team.ALLY)
	var foes: Array[Entity] = battle.formation.line_of(Entity.Team.FOE)
	var foeward: Vector3 = battle.global_basis.x.normalized()
	var drawn: Array[float] = []
	for unit: Entity in lineup:
		drawn.append(snappedf((unit.global_position - battle.global_position).dot(foeward),
				0.01))
	var line_across: float = (lineup.back().global_position - lineup[0].global_position).dot(
			battle.global_basis.z.normalized())
	_expect(lineup.size() == SaveData.PARTY_SIZE and absf(line_across) > 8.0
			and drawn[1] < drawn[0] - 0.4 and drawn[1] < drawn[2] - 0.4
			and drawn.max() - drawn.min() < 2.5,
			"the party stands across the battlefield in a gentle arc, its middle drawn back: %s"
			% [drawn])
	var foes_off: float = (foes[0].global_position - lineup[0].global_position).dot(foeward)
	_expect(foes_off > 11.0, "and the enemies stand well off from it: %.1f m" % foes_off)
	var ally: Entity = battle.side(Entity.Team.ALLY)[0]
	var foe: Entity = battle.side(Entity.Team.FOE)[0]
	battle.camera.frame_field()
	battle.camera.snap()
	_expect(_screen(battle.camera, ally.global_position).x
			< _screen(battle.camera, foe.global_position).x,
			"the party stands on the screen's left")
	battle.camera._eye = Vector3(-9.0, -4.0, 0.0)
	battle.camera._place()
	var seat: Vector3 = battle.camera.global_position
	_expect(seat.y >= GroundRay.point_below(space, seat).y + BattleCamera.GROUND_CLEARANCE - 0.01,
			"a camera seat sunk in a rise is lifted clear of the ground")
	var xp_before: int = GameState.save_data.experience
	await _autoplay(battle, true)
	_expect(battle.result_screen.visible and GameState.result.won, "battle won")
	await _check_result(battle, true)
	battle.result_screen.moved_on.emit()
	await _frames(60)
	_expect(get_tree().current_scene == world and world.battle == null,
			"the debrief returns to exploring, in place")
	_expect(not world.actors.has_node("Pack1"), "the beaten pack is gone")
	_expect(world.camera.current and hero.visible and not hero.is_frozen() and world.hud.visible,
			"the commander walks again under the eye")
	_expect(Walker.flat(hero.global_position - spot).length() < 1.0
			and absf(hero.global_position.y - world.terrain.height_at(spot.x, spot.z)) < 0.2,
			"he stands where he fought, on the sand: %s" % hero.global_position)
	_expect(hero.footing() == &"sand", "and his footfalls read the sand under him: %s"
			% hero.footing())
	_expect(world.followers.walkers().size() == SaveData.PARTY_SIZE - 1
			and world.followers.visible, "the parade re-forms")
	_expect(GameState.save_data.experience > xp_before, "the party gains experience")
	_expect(not world.actors.has_node("Relic1"), "gathered relic stays gone")
	var other: EnemyGroup = world.actors.get_node("Pack2") as EnemyGroup
	await _frames(roundi(Overworld.RESPITE * 60.0) + 10)
	other.set_physics_process(false)
	var other_ahead: Vector3 = other.facing()
	hero.global_position = world.terrain.ground_at(other.where() - other_ahead * 1.0)
	other.mood = EnemyGroup.Mood.CALM
	other.set_physics_process(true)
	waited = 0
	while world.battle == null and waited < 300:
		await _frames(1)
		waited += 1
	await _frames(30)
	battle = world.battle
	_expect(battle != null, "a pack touched from behind, unaware, is fought all the same")
	var rout: Outcome = Outcome.natural()
	var striker: Entity = battle.side(Entity.Team.FOE)[0]
	for unit: Entity in battle.side(Entity.Team.ALLY):
		unit.guard = 0
		rout.blows.append(Hit.upon(unit, striker, 999))
	battle.runner.react(rout)
	battle.runner.resolve_all()
	await _frames(20)
	await _autoplay(battle, false)
	_expect(not GameState.result.won and not GameState.save_data.in_world,
			"defeat sends the party home")
	await _check_result(battle, false)
	battle.result_screen.moved_on.emit()
	var before_reload: int = world.get_instance_id()
	var reload_by: int = Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < reload_by:
		await get_tree().process_frame
		var arrived: Overworld = get_tree().current_scene as Overworld
		if arrived != null and arrived.get_instance_id() != before_reload \
				and arrived.is_node_ready() and not SceneManager.busy():
			break
	world = get_tree().current_scene as Overworld
	world.turn_based = true
	_expect(world != null and world.battle == null
			and world.player.global_position.distance_to(world.tower.arrival().origin) < 1.0,
			"commander wakes at home")
	_expect(world.actors.has_node("Pack2"), "the unbeaten pack remains")
	var scarred: int = 0
	for one: Character in GameState.save_data.party():
		scarred += one.scars.size()
	_expect(scarred >= SaveData.PARTY_SIZE, "the fallen carry scars: %d" % scarred)
	await _check_prints(world)
	await _check_formation(world)
	await _check_moves(world)
	await _check_ways(world)
	await _check_steady_turns(world)
	await _check_wildlife(world)
	await _check_golems(world)
	await _check_overlay_hold(world)
	await _check_deep_sea(world)
	await _check_blows(world)
	print("WORLD done fails=%d" % _fails)
	get_tree().quit()
	pass

# That the party wears the Mixamo mannequins and moves them: a walk or a run while going, idle
# once stopped, and the Nightmares the same mannequin in black; a man wears X Bot until Y Bot is
# dropped in.
func _check_models(world: Overworld, hero: PlayerBody) -> void:
	var body: Avatar = hero.body
	_expect(body.model != null and not body.shape.visible,
			"the leader wears a mannequin, not the capsule")
	Input.action_press(&"move_right")
	await _frames(30)
	var going: String = String(body._player.current_animation) if body._player != null else ""
	Input.action_release(&"move_right")
	await _frames(40)
	var resting: String = String(body._player.current_animation) if body._player != null else ""
	print("moving: %s, then %s" % [going, resting])
	_expect(going.ends_with("run") or going.ends_with("walk"),
			"and runs while going: %s" % going)
	_expect(resting.ends_with("idle"), "then stands idle once stopped: %s" % resting)
	var pack: EnemyGroup = world.actors.get_node("Pack1") as EnemyGroup
	var beast: Avatar = pack.figures[0]
	_expect(beast.model != null and not beast.shape.visible and beast.shadowed
			and beast._paints[0].albedo_color.get_luminance() < 0.1,
			"a pack of Nightmares wears the mannequin too, drawn in black: %s %s %s %s"
			% [beast.model, beast.shape.visible, beast.shadowed,
			beast._paints[0].albedo_color if not beast._paints.is_empty() else Color.WHITE])
	var man: Character = Character.template(&"aeron")
	var mannequin: PackedScene = Avatar.model_for(man)
	_expect(man.gender == Character.Gender.MALE and mannequin != null
			and mannequin.resource_path == (Avatar.MALE_MODEL
			if ResourceLoader.exists(Avatar.MALE_MODEL) else Avatar.FEMALE_MODEL),
			"a man wears Y Bot, or X Bot until Y Bot is here: %s" % mannequin.resource_path)
	pass

# That feet coming down on dry sand press prints the sand keeps for a while, and none in water.
func _check_prints(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	hero.shelter(9999.0)
	hero.global_position = world.terrain.ground_at(Vector3(20.0, 0.0, 40.0))
	await _frames(20)
	var marks: SandMarks = world.sand_marks
	marks.pending().clear()
	marks.footprints = 0
	marks.hoofprints = 0
	Input.action_press(&"move_right")
	await _frames(90)
	Input.action_release(&"move_right")
	var on_sand: int = floori(float(marks.pending().size()) / float(SandMarks.PRINT_FLOATS))
	var walked: Vector2i = Vector2i(marks.footprints, marks.hoofprints)
	marks.pending().clear()
	hero.global_position = world.terrain.ground_at(Vector3(20.0, 0.0, 40.0))
	await _frames(20)
	marks.pending().clear()
	Input.action_press(&"dash")
	Input.action_press(&"move_right")
	await _frames(30)
	var counted: Vector2i = Vector2i(marks.footprints, marks.hoofprints)
	await _frames(90)
	Input.action_release(&"move_right")
	Input.action_release(&"dash")
	var ran: Vector2i = Vector2i(marks.footprints, marks.hoofprints) - counted
	marks.pending().clear()
	print("prints walking %s, running %s (people, beasts)" % [walked, ran])
	_expect(float(ran.x) >= float(walked.x) * 0.75 and ran.x >= 8,
			"running leaves a print at every footfall as walking does: %d running, "
			% ran.x + "%d walking" % walked.x)
	_expect(walked.y >= 4 and ran.y >= 4,
			"and the mounts and the animals beside the party press hoof and paw prints too: %d, %d"
			% [walked.y, ran.y])
	var pool: WaterBody = world.sea
	var shallow: Vector3 = _waterline(world, Vector3.RIGHT)
	while pool.depth_at(shallow.x, shallow.z) < 0.4:
		shallow += Vector3.RIGHT * 0.5
	hero.global_position = world.terrain.ground_at(shallow)
	await _frames(10)
	marks.pending().clear()
	Input.action_press(&"move_down")
	await _frames(40)
	Input.action_release(&"move_down")
	var in_water: int = 0
	var pending: PackedFloat32Array = marks.pending()
	for index: int in range(0, pending.size(), SandMarks.PRINT_FLOATS):
		if pool.depth_at(pending[index], pending[index + 1]) > SandMarks.DRY_BELOW:
			in_water += 1
	print("prints: %d walking on sand, %d in the water" % [on_sand, in_water])
	_expect(on_sand >= 4, "walking on sand presses prints where the feet land: %d" % on_sand)
	_expect(in_water == 0, "and none where they land in water")
	_expect(is_equal_approx(marks.cell_size(), SandMarks.SPAN / float(SandMarks.CELLS))
			and SandMarks.FADE > 10.0, "and the sand keeps them a while before they fill in")
	await _check_wetness(world, marks)
	pass

# That wading soaks a body up past the waterline, that it carries the wet out onto the sand as
# wet prints and drips, and that it dries in time.
func _check_wetness(world: Overworld, marks: SandMarks) -> void:
	var hero: PlayerBody = world.player
	print("wet to %.2f m, wetness %.2f" % [hero.body.wet_line, hero.body.wetness])
	_expect(hero.body.wetness > 0.99 and hero.body.wet_line > Walker.WET_SPLASH,
			"wading soaks the body up past the waterline: %.2f m" % hero.body.wet_line)
	hero.global_position = world.terrain.ground_at(Vector3(20.0, 0.0, 40.0))
	await _frames(10)
	marks.pending().clear()
	var dripped: int = marks.drips
	Input.action_press(&"move_right")
	await _frames(60)
	Input.action_release(&"move_right")
	var wet_prints: int = 0
	var pending: PackedFloat32Array = marks.pending()
	for index: int in range(0, pending.size(), SandMarks.PRINT_FLOATS):
		wet_prints += 1 if pending[index + 4] > SandMarks.PRINT_LENGTH * 0.9 \
				and pending[index + 8] > 0.5 else 0
	print("wet prints %d, drips %d" % [wet_prints, marks.drips - dripped])
	_expect(wet_prints >= 2 and marks.drips > dripped,
			"walking on, it leaves wet prints and drips on the sand: %d prints, %d drips"
			% [wet_prints, marks.drips - dripped])
	_expect(hero.body.wetness < 1.0 and hero.body.wetness > 0.9, "and begins to dry out: %.3f"
			% hero.body.wetness)
	hero._soak(Walker.DRY_TIME)
	_expect(hero.body.wetness == 0.0 and hero.body.wet_line == 0.0, "until it is dry again")
	marks.pending().clear()
	pass

# The game's own way since November 2026, the fight of turns switched off. A pack that reaches
# the party starts nothing: it stands off and its foes leave the wedge to close on the party
# and strike, a few at a time, each blow shown winding up; a blow takes the leader's Life and
# sets them reeling; the leader locks on a foe; the companions fight of themselves; the Base
# Attack fells the foes one by one; and the pack's fall is a fight won: its experience and Sora
# are the run's, it is recorded as cleared, and the HUD says so. The deep sea's guard only
# carries a swimmer back to the shallows.
func _check_blows(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var run: SaveData = GameState.save_data
	var pack: EnemyGroup = null
	for child: Node in world.actors.get_children():
		var group: EnemyGroup = child as EnemyGroup
		if group != null and not group.dormant and group.encounter != null \
				and (pack == null or group.foes.size() > pack.foes.size()):
			pack = group
	_expect(pack != null and not pack.hittable and not pack.foes[0].hurt_box.active,
			"while a touch means a fight of turns, no blow finds a pack's foes")
	if pack == null:
		return
	world.turn_based = false
	for one: Follower in world.followers.walkers():
		one.fights = false
		one.safe_for(99999.0)
	hero.safe_for(99999.0)
	var unhurt: int = hero.record.life_lost
	var key: StringName = pack.key
	var ahead: Vector3 = pack.facing()
	hero.global_position = world.terrain.ground_at(pack.where() + ahead * 6.0)
	hero.reset_physics_interpolation()
	world.followers.regroup()
	hero.shelter(0.0)
	var waited: int = 0
	while not pack.fighting() and waited < 900:
		await get_tree().physics_frame
		waited += 1
	var stood: Vector3 = pack.global_position
	var reach: float = maxf(pack.foes[0].longest_reach(), pack.foes[0].temper.ring)
	var tokens: int = 0
	var winding: bool = false
	for tick: int in range(480):
		await get_tree().physics_frame
		tokens = maxi(tokens, AttackTokens.out())
		for foe: Foe in pack.foes:
			winding = winding or foe.machine.current_state.name == &"Strike"
	var gap: float = _nearest_foe(pack, hero)
	print("blows: the pack came to blows in %d ticks; its nearest foe stands %.2f m off, %d "
			% [waited, gap, tokens] + "tokens out at most, %s" % EnemyGroup.Mood.find_key(
			pack.mood))
	_expect(world.battle == null and not hero.is_frozen() and not world._engaged,
			"a pack that reaches the party starts no fight of turns")
	_expect(pack.fighting() and pack.global_position.is_equal_approx(stood)
			and gap < reach + 1.0 and winding and tokens > 0 and tokens <= AttackTokens.MOST,
			"its foes close on the party each on its own and strike, %d at a time at most: "
			% tokens + "the nearest %.2f m off" % gap)
	_expect(hero.record.life_lost == unhurt,
			"a leader out of reach of blows loses nothing to them")
	hero._safe_left = 0.0
	var reeled: bool = false
	waited = 0
	while hero.record.life_lost == unhurt and waited < 600:
		await get_tree().physics_frame
		waited += 1
	for tick: int in range(4):
		reeled = reeled or hero.actions.current_state.name == &"Stagger"
		await get_tree().physics_frame
	var lost: int = hero.record.life_lost - unhurt
	var row: PartyRow = world.hud.party.get_child(0) as PartyRow
	hero.safe_for(99999.0)
	_expect(lost > 0 and reeled and is_equal_approx(row.life.value,
			float(hero.record.pool_left(Vitals.Pool.LIFE))),
			"a foe's blow takes the leader's Life (%d), sets them reeling, and the HUD reads "
			% lost + "it")
	await _frames(40)
	var toward: Vector3 = Walker.flat(pack.where() - hero.global_position).normalized()
	world.camera.face(rad_to_deg(atan2(-toward.x, -toward.z)) + 20.0)
	await _frames(4)
	hero.locked.connect(func(_point: Node3D) -> void:
			_lock_changes += 1)
	Input.action_press(&"lock")
	await _frames(2)
	Input.action_release(&"lock")
	var held: Foe = hero.lock.target
	await _frames(60)
	var to_foe: Vector3 = Walker.flat(held.hurt_box.global_position - hero.global_position) \
			.normalized() if held != null else Vector3.ZERO
	var looks: float = Walker.flat(-world.camera.global_basis.z).normalized().dot(to_foe)
	_expect(held != null and pack.foes.has(held) and hero.quarry == held.hurt_box
			and world.camera.quarry == held.hurt_box and looks > 0.95
			and world.hud.lock_mark.marked() == held.hurt_box
			and world.hud.lock_mark.is_visible_in_tree(),
			"the lock key takes a foe in view: the camera comes round to keep it ahead "
			+ "(%.2f) and the HUD marks it" % looks)
	world.camera.turn(40.0)
	var from: Vector3 = hero.global_position
	_hold(Vector2.RIGHT)
	await _frames(45)
	_hold(Vector2.ZERO)
	to_foe = Walker.flat(held.hurt_box.global_position - hero.global_position).normalized() \
			if is_instance_valid(held) else Vector3.ZERO
	var facing: float = hero.heading.dot(to_foe)
	var walked: float = Walker.flat(hero.global_position - from).length()
	_expect(facing > 0.9 and walked > 1.5 and hero.lock.target == held,
			"walking aside, the leader keeps facing the foe it is locked on (%.2f), and the "
			% facing + "camera is not turned off it")
	var whole_pack: int = 0
	for foe: Foe in pack.foes:
		whole_pack += foe.life
	for one: Follower in world.followers.walkers():
		one.fights = true
	var swung: bool = false
	waited = 0
	var left_of_pack: int = whole_pack
	while left_of_pack == whole_pack and waited < 900 and is_instance_valid(pack):
		await get_tree().physics_frame
		waited += 1
		swung = swung or hero.actions.current_state is ActionAttack
		left_of_pack = 0
		for foe: Foe in pack.foes:
			left_of_pack += foe.life
	for one: Follower in world.followers.walkers():
		one.fights = false
	print("blows: the companions took %d of the pack's %d Life in %d ticks" % [
			whole_pack - left_of_pack, whole_pack, waited])
	_expect(left_of_pack < whole_pack and not swung,
			"the companions fight of themselves: the pack lost Life with the leader's hand "
			+ "still")
	var first: Foe = pack.foes[0]
	var figure: Node3D = first
	var whole: int = first.life
	var many: int = pack.foes.size()
	var called: String = pack.name
	var earned: int = pack.encounter.experience
	for beast: Nightmare in pack.encounter.foes:
		earned += beast.experience
	var had: int = run.experience
	first.fell.connect(func(_lost: Foe) -> void:
			_left_lying_in = figure.get_parent())
	var pushed: float = await _strike(world, pack, 1)
	_expect(first.life < whole and pushed > 0.3,
			"the Base Attack takes Life from a foe, which reels back: %d of %d left, %.2f m"
			% [first.life, whole, pushed])
	await _strike(world, pack, 120)
	var left: int = pack.foes.size() if is_instance_valid(pack) else 0
	print("blows: %d of %d foes left standing" % [left, many])
	_expect(left == 0 and many > 1 and world.battle == null
			and _left_lying_in == pack,
			"struck to no Life every foe falls where it stood, left behind by its pack: %d of "
			% left + "%d left standing" % many)
	await _frames(roundi(Foe.STAY * 60.0) + 20)
	_expect(hero.lock.target == null and hero.quarry == null and world.camera.quarry == null
			and not world.hud.lock_mark.visible and _lock_changes >= 2,
			"the lock went on to the next foe as each fell, and let go with the last: %d "
			% _lock_changes + "changes")
	_expect(not is_instance_valid(pack) and not world.actors.has_node(called)
			and not is_instance_valid(figure) and run.encounters_cleared.has(key)
			and run.experience == had + earned,
			"a fallen pack is a fight won: gone, recorded as cleared, and its %d experience "
			% earned + "the run's")
	hero._safe_left = 0.0
	var deep: Vector3 = _waterline(world, Vector3(1.0, 0.0, 0.0)) + Vector3(24.0, 0.0, 0.0)
	while world.sea.depth_at(deep.x, deep.z) < Walker.SWIM_FROM + 1.0:
		deep.x += 8.0
	hero.global_position = Vector3(deep.x, world.sea.level, deep.z)
	hero.reset_physics_interpolation()
	await _frames(10)
	world.call(&"_on_struck_at_sea")
	await _frames(10)
	var ashore: float = world.sea.depth_at(hero.global_position.x, hero.global_position.z)
	_expect(world.battle == null and not world.has_node("SeaFloor") and not hero.is_frozen()
			and ashore < Overworld.ASHORE_DEPTH + 0.05,
			"and the deep sea's guard, with no fight to stage, only carries the party ashore: "
			+ "%.2f m of water" % ashore)
	await _check_defeat(world)
	pass

# The leader falling is the fight lost: they lie where they fell, the Sora carried stays there,
# and the party wakes at the Tower whole.
func _check_defeat(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var run: SaveData = GameState.save_data
	run.inventory.earn(40)
	var carried: int = run.inventory.currency
	var scars: int = run.leader().scars.size()
	var fell_at: Vector3 = hero.global_position
	var blow: HitBox = HitBox.new()
	world.add_child(blow)
	blow.damage = 9999
	blow.wielder = blow
	var before: int = world.get_instance_id()
	hero.take_blow(blow)
	await _frames(4)
	var lying: bool = hero.down and hero.machine.current_state.name == &"Down" \
			and hero.holds().has(PlayerBody.Hold.BATTLE) and not hero.hurt_box.active
	blow.queue_free()
	var arrived: Overworld = null
	for tick: int in range(1200):
		await get_tree().process_frame
		arrived = get_tree().current_scene as Overworld
		if arrived != null and arrived.get_instance_id() != before \
				and arrived.is_node_ready() and not SceneManager.busy():
			break
	await _frames(10)
	var whole: int = run.leader().vitals().life
	var cache: SoraCache = arrived.actors.get_node_or_null("SoraCache") as SoraCache
	print("defeat: lying %s, Sora %d carried, %d left behind, %d held, Life %d of %d" % [lying,
			carried, run.dropped_sora, run.inventory.currency,
			run.leader().pool_left(Vitals.Pool.LIFE), whole])
	_expect(lying and arrived != null and arrived.get_instance_id() != before
			and arrived.player.global_position.distance_to(arrived.tower.arrival().origin) < 1.0
			and not arrived.player.down,
			"the leader out of Life falls, and the party wakes at the Tower")
	_expect(run.leader().scars.size() == scars and run.leader().pool_left(Vitals.Pool.LIFE) == whole
			and run.roster.has(run.leader()),
			"whole again, with no scar and nobody lost: %d of %d"
			% [run.leader().pool_left(Vitals.Pool.LIFE), whole])
	_expect(carried > 0 and run.dropped_sora == carried and run.inventory.currency == 0
			and cache != null and cache.global_position.distance_to(fell_at) < 0.5,
			"the Sora carried stays where they fell: %d left there" % run.dropped_sora)
	run.inventory.earn(8)
	arrived.player.global_position = fell_at
	arrived.player.reset_physics_interpolation()
	await _frames(12)
	_expect(run.dropped_sora == 0 and run.inventory.currency == carried + 8,
			"and walking back into it takes it back: %d held" % run.inventory.currency)
	run.inventory.earn(16)
	run.fall(fell_at)
	run.fall(fell_at + Vector3.RIGHT)
	_expect(run.dropped_sora == 0 and run.inventory.currency == 0,
			"a second fall before taking it back loses what the first left")
	run.in_world = true
	pass

# How far the leader stands from the nearest foe of a pack still on its feet.
func _nearest_foe(pack: EnemyGroup, hero: PlayerBody) -> float:
	var nearest: float = INF
	for foe: Foe in pack.foes:
		if not foe.down:
			nearest = minf(nearest, Walker.flat(hero.global_position
					- foe.global_position).length())
	return nearest

# Stands the leader in front of the foe at a pack's head and swings at it, so many swings at
# most or until the pack has fallen, one swing landing at a time; returns how far the last foe
# struck staggered back.
func _strike(world: Overworld, pack: EnemyGroup, swings: int) -> float:
	var hero: PlayerBody = world.player
	var pushed: float = 0.0
	for swing: int in range(swings):
		if not is_instance_valid(pack) or pack.foes.is_empty():
			return pushed
		var foe: Foe = pack.foes[0]
		var figure: Node3D = foe
		var before: int = foe.life
		var ahead: Vector3 = Vector3(-sin(foe.rotation.y), 0.0, -cos(foe.rotation.y))
		var stood: Vector3 = figure.global_position
		hero.global_position = world.terrain.ground_at(stood + ahead * 1.5)
		hero.velocity = Vector3.ZERO
		hero.keep_chain(0.0)
		hero.face(-ahead)
		hero.reset_physics_interpolation()
		await _frames(2)
		hero.press(MotionInput.ATTACK)
		var waited: int = 0
		while is_instance_valid(foe) and foe.life == before and waited < 60:
			await get_tree().physics_frame
			waited += 1
		pushed = 0.0
		for tick: int in range(12):
			await get_tree().physics_frame
			if is_instance_valid(figure):
				pushed = maxf(pushed, Walker.flat(figure.global_position - stood).length())
		await _frames(40)
	return pushed

# That the followers keep their places round a rock formation, steering along its cliff rather
# than pressing into it, and never walk into one another or the leader.
func _check_formation(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var rock: Vector3 = Vector3(-110.0, 0.0, -95.0)
	var reach: float = 0.0
	while world.terrain.height_at(rock.x + reach, rock.z) > world.terrain.height_at(
			rock.x + 60.0, rock.z) + 1.0:
		reach += 0.5
	reach += 2.5
	hero.global_position = world.terrain.ground_at(rock + Vector3(reach, 0.0, 0.0))
	world.followers.form(hero, GameState.save_data.party(), true)
	await _frames(30)
	var right: Vector3 = Walker.flat(world.camera.global_basis.x).normalized()
	var back: Vector3 = Walker.flat(world.camera.global_basis.z).normalized()
	var closest: float = INF
	var stuck: int = 0
	var worst: float = 0.0
	for step: int in range(600):
		var off: Vector3 = Walker.flat(hero.global_position - rock)
		var way: Vector3 = (Vector3(-off.z, 0.0, off.x).normalized() - off.normalized()
				* clampf((off.length() - reach) * 0.5, -1.0, 1.0)).normalized()
		_hold(Vector2(way.dot(right), way.dot(back)))
		await get_tree().physics_frame
		var bodies: Array[Node3D] = [hero]
		for one: Follower in world.followers.walkers():
			bodies.append(one)
			var gap: float = Walker.flat(hero.slot_for(one.place) - one.global_position).length()
			worst = maxf(worst, gap)
			if gap > 4.0 and Walker.flat(one.velocity).length() < 0.3:
				stuck += 1
		for first: int in range(bodies.size()):
			for second: int in range(first + 1, bodies.size()):
				closest = minf(closest, Walker.flat(bodies[first].global_position
						- bodies[second].global_position).length())
	_hold(Vector2.ZERO)
	print("formation round the rock: %.1f m from place at worst, %d stuck frames, %.2f m apart" % [
			worst, stuck, closest])
	_expect(worst < 8.0 and stuck < 30,
			"the followers keep their places round a cliff: %.1f m at worst" % worst)
	_expect(closest > 0.7, "and never walk into one another: %.2f m apart" % closest)
	pass

# That a pack lying in wait lies as rocks, shows nowhere on the map and breathes; that it rises
# when the party comes near, which nothing interrupts, and runs them down; and that, sent home, it
# lies down as rocks again.
func _check_golems(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var golems: EnemyGroup = world.actors.get_node_or_null("Golems1") as EnemyGroup
	_expect(golems != null and golems.encounter != null and golems.dormant,
			"golems lie in wait on the mountains' trails")
	if golems == null:
		return
	hero.shelter(0.0)
	hero.global_position = world.terrain.ground_at(golems.home
			+ Vector3(golems.rouse_range + 8.0, 0.0, 0.0))
	await _frames(20)
	var rocks: Array[Node] = golems.find_children("Guise*", "MeshInstance3D", false, false)
	var hidden: int = 0
	for figure: Avatar in golems.figures:
		hidden += 0 if figure.is_visible_in_tree() else 1
	var shapes: Array[float] = []
	for rock: Node in rocks:
		shapes.append((rock as Node3D).transform.basis.get_scale().y)
	await _frames(40)
	var breathed: bool = false
	for index: int in range(rocks.size()):
		breathed = breathed or absf((rocks[index] as Node3D).transform.basis.get_scale().y
				- shapes[index]) > 0.001
	_expect(golems.mood == EnemyGroup.Mood.DORMANT and rocks.size() == golems.figures.size()
			and hidden == golems.figures.size(),
			"they lie as %d rocks, their bodies hidden" % rocks.size())
	_expect(breathed, "the rocks breathe, slowly: the one tell they give")
	hero.global_position = world.terrain.ground_at(golems.home
			+ Vector3(golems.rouse_range - 2.0, 0.0, 0.0))
	await _frames(4)
	_expect(golems.mood == EnemyGroup.Mood.ROUSING, "the party comes near and the rocks rise")
	await _frames(roundi(golems.rouse_time * 60.0) + 2)
	var standing: int = 0
	for figure: Avatar in golems.figures:
		standing += 1 if figure.is_visible_in_tree() else 0
	var still_rocks: int = 0
	for rock: Node in rocks:
		still_rocks += 1 if (rock as Node3D).visible else 0
	_expect(golems.mood == EnemyGroup.Mood.CHASE and standing == golems.figures.size()
			and still_rocks == 0, "the rising runs its course, and the golems stand where they "
			+ "lay and run the party down: %d standing" % standing)
	hero.shelter(9999.0)
	hero.global_position = world.terrain.ground_at(golems.home + Vector3(60.0, 0.0, 0.0))
	var waited: int = 0
	while golems.mood != EnemyGroup.Mood.DORMANT and waited < 900:
		await _frames(1)
		waited += 1
	still_rocks = 0
	for rock: Node in rocks:
		still_rocks += 1 if (rock as Node3D).visible else 0
	_expect(golems.mood == EnemyGroup.Mood.DORMANT and still_rocks == rocks.size(),
			"sent home, they lie down as rocks again: %d ticks" % waited)
	pass

# That the party jumps, the others a beat after the leader, and lands, heard; the leader dashes
# on the ground and again in mid-air, runs half again as fast with the dash held, and crouching
# down a slope drops into a slide that outruns walking, hissing and laying no footfalls; and, once
# the
# leader has stood a while, the party lingers where it is, each in poses of its own, talkable,
# however the leader moves about, until the leader walks well away and it runs after them.
func _check_moves(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	hero.shelter(9999.0)
	hero.global_position = world.terrain.ground_at(Vector3(24.0, 0.0, -24.0))
	hero.reset_physics_interpolation()
	world.call(&"_muster", true)
	await _frames(40)
	var trail: Array[Follower] = world.followers.walkers()
	var ground: float = hero.global_position.y
	var grounds: Array[float] = []
	for one: Follower in trail:
		grounds.append(one.global_position.y)
	Input.action_press(&"jump")
	var peak: float = 0.0
	var rises: Array[float] = []
	rises.resize(trail.size())
	rises.fill(0.0)
	for tick: int in range(90):
		await get_tree().physics_frame
		peak = maxf(peak, hero.global_position.y - ground)
		for index: int in range(trail.size()):
			rises[index] = maxf(rises[index], trail[index].global_position.y - grounds[index])
	Input.action_release(&"jump")
	print("jump: the leader rose %.2f m, the others %s" % [peak, rises])
	_expect(peak > 1.5 and peak < 2.0 and not hero.airborne,
			"the leader jumps about 1.7 m and lands again: %.2f m" % peak)
	_expect(rises.min() > 0.7, "and the others jump after them: %s" % [rises])
	var voice: AudioStreamPlayer3D = hero.get_node_or_null(^"Moves") as AudioStreamPlayer3D
	_expect(voice != null and voice.stream == AudioManager.get_sound(&"land"),
			"the landing is heard, not a footfall")
	await _check_dash(hero)
	var run: SaveData = GameState.save_data
	var rows: Array[Node] = world.hud.party.get_children()
	var first: PartyRow = rows[0] as PartyRow if not rows.is_empty() else null
	_expect(rows.size() == run.party().size() and first != null
			and first.member == run.leader() and first.stamina == hero.stamina
			and first.is_visible_in_tree() and world.hud.party_shade.is_visible_in_tree()
			and first.get_global_rect().position.x < 80.0
			and first.get_global_rect().position.y < 80.0,
			"the party stands down the top left on its shade, the leader's row first: %d rows"
			% rows.size())
	_expect(hero.stamina.charges == run.leader().vitals().guard
			and trail[0].stamina.charges == trail[0].record.vitals().guard,
			"everyone has as many charges of Energy as their Guard was: the leader %d"
			% hero.stamina.charges)
	hero.stamina.fill()
	hero.stamina.spend(1.0)
	await _frames(2)
	var energy: ChargeBar = first.energy if first != null else null
	var last: Rect2 = energy.segment(energy.total - 1) if energy != null else Rect2()
	_expect(energy != null and energy.total == hero.stamina.charges
			and energy.filled() == hero.stamina.charges - 1
			and is_equal_approx(energy.size.x, first.life.size.x)
			and is_equal_approx(energy.segment(0).position.x, 0.0)
			and is_equal_approx(last.end.x, first.life.size.x)
			and is_equal_approx(energy.global_position.x, first.life.global_position.x)
			and energy.global_position.y > first.life.global_position.y,
			"the leader's Energy is a bar of charges under their Life, read off their walker "
			+ "and exactly as wide: %d of %d filled, %.0f wide under %.0f" % [
			energy.filled() if energy != null else -1, hero.stamina.charges,
			energy.size.x if energy != null else -1.0, first.life.size.x])
	_expect(first.find_child("Power", true, false) == null
			and first.find_child("Essence", true, false) == null
			and first.find_children("*", "Pips", true, false).is_empty(),
			"and neither Power nor Essence is shown out in the world")
	var plain: bool = rows.size() > 1
	for index: int in range(1, rows.size()):
		var row: PartyRow = rows[index] as PartyRow
		plain = plain and row != null and row.member == run.party()[index] \
				and row.energy == null and row.life.size.x < first.life.size.x \
				and row.get_global_rect().position.y > first.get_global_rect().position.y
	_expect(plain, "each companion's row, under it and smaller, shows only who they are and "
			+ "their Life: %d of them" % (rows.size() - 1))
	var counter: SoraCounter = world.hud.sora
	var held: int = run.inventory.currency
	run.inventory.earn(28)
	await _frames(6)
	var preview: String = counter.change.text
	var early: int = counter.reading()
	await _frames(40)
	var midway: int = counter.reading()
	var running: String = counter.change.text
	await _frames(80)
	print("sora: %d held, '%s' shown over %d, then %d with '%s' left, then %d" % [held, preview,
			early, midway, running, counter.reading()])
	_expect(counter.is_visible_in_tree() and preview == "+28" and early == held
			and counter.get_global_rect().get_center().x
			> get_viewport().get_visible_rect().size.x * 0.8,
			"Sora gained shows over the counter at the bottom right before it is counted: %s"
			% preview)
	_expect(midway > held and midway < held + 28 and running.begins_with("+")
			and running != preview and counter.reading() == held + 28
			and counter.change.text.is_empty() and not counter.counting(),
			"then runs down as the figure under it runs up to what the party has: %d" % midway)
	run.inventory.currency -= 12
	await _frames(6)
	var spent: String = counter.change.text
	await _frames(120)
	_expect(spent == "-12" and counter.reading() == held + 16,
			"and Sora spent shows and counts down the same way: %s" % spent)
	run.inventory.currency = held
	await _frames(120)
	hero.stamina.fill()
	var top: Vector3 = Vector3(1120.0, 0.0, -888.0)
	print("slide: from %.1f m down to %.1f m over 64 m of white dunes" % [
			world.terrain.height_at(top.x, top.z),
			world.terrain.height_at(top.x + 64.0, top.z)])
	hero.global_position = world.terrain.ground_at(top)
	hero.reset_physics_interpolation()
	world.camera.face(-90.0)
	await _frames(10)
	_hold(Vector2.UP)
	await _frames(30)
	var walked: float = Walker.flat(hero.velocity).length()
	Input.action_press(&"crouch")
	await _frames(20)
	var slid: float = Walker.flat(hero.velocity).length()
	await _frames(40)
	var sliding: bool = hero.sliding and hero.body.motion == Avatar.Motion.SLIDE
	var steps: int = hero._treads
	var hissing: bool = hero._hiss != null and hero._hiss.playing
	await _frames(30)
	var quiet: bool = hero._treads == steps
	print("slide: sliding %s, the body %s, heading %s, grade %.2f" % [hero.sliding,
			Avatar.Motion.find_key(hero.body.motion), hero.heading, hero.grade])
	Input.action_release(&"crouch")
	_hold(Vector2.ZERO)
	await _frames(40)
	print("slide: walking %.1f m/s, sliding %.1f m/s down the beach" % [walked, slid])
	_expect(sliding and slid > walked * 1.1,
			"crouching down a slope slides, outrunning walking at first: %.1f against %.1f m/s"
			% [slid, walked])
	_expect(hissing and quiet, "the sand hisses under the slide, and no footfall is laid")
	_expect(not hero.sliding, "and letting go of the button stands them up again")
	hero.global_position = world.terrain.ground_at(Vector3(24.0, 0.0, -24.0))
	hero.reset_physics_interpolation()
	world.call(&"_muster", true)
	await _frames(roundi((Follower.LINGER_AFTER + 1.5) * 60.0))
	var lingering: int = 0
	for one: Follower in world.followers.walkers():
		lingering += 1 if one.lingering else 0
	_expect(lingering == world.followers.walkers().size(),
			"once the leader stands a while, the party lingers: %d of %d" % [lingering,
			world.followers.walkers().size()])
	var poses: Array[StringName] = []
	for one: Follower in world.followers.walkers():
		poses.append(one.body.resting())
	var kinds: Dictionary[StringName, bool] = {}
	for pose: StringName in poses:
		kinds[pose] = true
	_expect(not poses.has(&"") and not poses.has(&"talk") and kinds.size() > 1,
			"each lingers in a pose of its own, none of them talking: %s" % [poses])
	var company: Follower = world.followers.walkers()[0]
	var kept: Vector3 = company.global_position
	hero.global_position = world.terrain.ground_at(company.global_position
			+ Vector3(1.5, 0.0, 0.0))
	hero.reset_physics_interpolation()
	await _frames(20)
	_expect(company.global_position.distance_to(kept) < 0.3 and company.lingering,
			"and stays put as the leader walks about among them")
	var near: Follower = world.get(&"_company") as Follower
	_expect(near != null and world.hud.cue.visible
			and world.hud.prompt_text().contains(near.record.display_name),
			"a lingering companion can be talked to: '%s'" % world.hud.prompt_text())
	hero.interacted.emit()
	await _frames(5)
	_expect(world.conversation.active() and world.player.is_frozen(),
			"and the talk opens, the two of them facing each other")
	world.conversation.close()
	await _frames(5)
	_expect(not world.player.is_frozen(), "the party walks on once the talk ends")
	hero.global_position = world.terrain.ground_at(kept + Vector3(Follower.LINGER_REACH + 4.0,
			0.0, 0.0))
	hero.reset_physics_interpolation()
	await _frames(40)
	_expect(not company.lingering and Walker.flat(company.velocity).length() > hero.speed * 0.9,
			"walked away from, it runs after the leader: %.1f m/s" %
			Walker.flat(company.velocity).length())
	pass

# Checks flocks, fish and fireflies at the forest coast, and any frog that spawns on its banks.
func _check_wildlife(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var coast: Vector3 = (world.terrain.get_node("Forest") as Marker3D).global_position
	while world.sea.depth_at(coast.x, coast.z) < 0.25:
		coast += Vector3.LEFT
	hero.global_position = world.terrain.ground_at(coast + Vector3.RIGHT * 4.0)
	hero.reset_physics_interpolation()
	world.wildlife.rolls.seed = Wildlife.SEED
	await _frames(600)
	var census: Vector3i = world.wildlife.census()
	var glowing: bool = (world.wildlife.get_node("Fireflies") as GPUParticles3D).emitting
	_expect(census.x > 0 and census.y > 0 and glowing,
			"by the forest coast there are flocks, fish and fireflies: %s" % census)
	var frog: Frog = null
	for child: Node in world.wildlife.get_children():
		frog = child as Frog if frog == null else frog
	if frog == null:
		return
	hero.global_position = world.terrain.ground_at(frog.global_position + Vector3(1.0, 0.0, 0.0))
	hero.reset_physics_interpolation()
	await _frames(90)
	_expect(not is_instance_valid(frog) or frog.done,
			"a frog walked up to hops into the water and is gone")
	pass

# That a swimmer out over the deep sea draws its guard, which circles nearer and strikes; the
# fight stands on the water, and afterwards the party comes round in the shallows.
func _check_deep_sea(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var out: Vector3 = Vector3.ZERO
	var way: Vector3 = Vector3(1.0, 0.0, 1.0).normalized()
	while world.sea.depth_at(out.x, out.z) < DeepSeaGuard.DEPTH + 2.0 \
			and out.length() < world.terrain.extent().size.length():
		out += way
	hero.global_position = Vector3(out.x, world.sea.level, out.z)
	var saw: float = 0.0
	var waited: int = 0
	while world.battle == null and waited < 600:
		await get_tree().physics_frame
		saw = maxf(saw, world.deep_guard.menace())
		waited += 1
	await _frames(30)
	var battle: Battle = world.battle
	print("deep sea: struck after %d ticks, the shape came to %.2f" % [waited, saw])
	_expect(battle != null and saw > 0.5,
			"a swimmer out over the deep sea draws its guard, and it strikes")
	_expect(battle != null and absf(battle.global_position.y - world.sea.level) < 0.01
			and GameState.battle_request != null
			and GameState.battle_request.encounter == world.deep_guard.encounter,
			"and the fight against it stands on the water")
	if battle == null:
		return
	world.call(&"_disband")
	await _frames(10)
	var ashore: float = world.sea.depth_at(hero.global_position.x, hero.global_position.z)
	_expect(ashore < Overworld.ASHORE_DEPTH + 0.05 and not world.has_node("SeaFloor")
			and world.deep_guard.menace() == 0.0,
			"afterwards the party comes round in the shallows: %.2f m of water" % ashore)
	pass

# That a tap of the dash button bursts the leader a few metres in a quarter of a second, on the
# ground and once more in mid-air, playing the dash; and that holding it runs half again as fast
# as walking, playing the sprint (measured once the run a dash leaves behind it has ended).
func _check_dash(hero: PlayerBody) -> void:
	await _frames(30)
	var from: Vector3 = hero.global_position
	Input.action_press(&"dash")
	await get_tree().physics_frame
	Input.action_release(&"dash")
	await get_tree().physics_frame
	var shown: Avatar.Motion = hero.body.motion
	await _frames(roundi((hero.machine.find(&"Dash") as MotionDash).time * 60.0) + 2)
	var burst: float = Walker.flat(hero.global_position - from).length()
	_expect(shown == Avatar.Motion.DASH and burst > 2.5 and not hero.sliding,
			"a tap of the dash button bursts the leader %.1f m, playing the dash" % burst)
	await _frames(40)
	Input.action_press(&"jump")
	await get_tree().physics_frame
	Input.action_release(&"jump")
	await _frames(12)
	var high: Vector3 = hero.global_position
	Input.action_press(&"dash")
	await get_tree().physics_frame
	Input.action_release(&"dash")
	await _frames(roundi((hero.machine.find(&"Dash") as MotionDash).time * 60.0))
	var aloft: float = Walker.flat(hero.global_position - high).length()
	_expect(aloft > 2.5 and hero.airborne,
			"and dashes again in mid-air, %.1f m before coming down" % aloft)
	await _frames(150)
	_hold(Vector2.UP)
	await _frames(40)
	var walking: float = Walker.flat(hero.velocity).length()
	Input.action_press(&"dash")
	await _frames(60)
	var running: float = Walker.flat(hero.velocity).length()
	var sprinting: bool = hero.body.motion == Avatar.Motion.SPRINT
	Input.action_release(&"dash")
	_hold(Vector2.ZERO)
	await _frames(30)
	_expect(running > walking * 1.4 and sprinting,
			"held, it runs half again as fast, sprinting: %.1f against %.1f m/s"
			% [running, walking])
	pass

# How far the lower of a walker's shoulders stands over the water it swims in, drawn as posed.
func _shoulders_over(walker: Walker) -> float:
	var shown: Avatar = walker.get_node(^"%Body") as Avatar
	var lowest: float = INF
	for joint: int in shown._shoulders:
		lowest = minf(lowest, (shown._skeleton.global_transform
				* shown._skeleton.get_bone_global_pose(joint).origin).y)
	return lowest - walker.water.x

# That the features show in the world (SOURCE.md, Bodies and Stances): one Mounted rides,
# faster, jumping higher, coming round in an arc and never dashing, and gets down and up at the
# feature key; a Hunter's animal keeps beside her; a Summoner's creature follows behind the
# people; a Druid takes their shape at the feature key and outruns their own pace; and all of it
# goes with the archetype.
func _check_ways(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var run: SaveData = GameState.save_data
	hero.shelter(9999.0)
	hero.global_position = world.terrain.ground_at(Vector3(48.0, 0.0, -48.0))
	hero.reset_physics_interpolation()
	run.member(&"aeron").taken.assign([&"domination/gift", &"domination/f_left"])
	run.member(&"gwendolyn").taken.assign([&"domination/gift"])
	world.call(&"_muster", true)
	await _frames(40)
	var trail: Array[Follower] = world.followers.walkers()
	var animals: Array[Companion] = world.followers.companions()
	var knight: Follower = null
	var hunter: Follower = null
	for one: Follower in trail:
		if one.record.id == &"aeron":
			knight = one
		elif one.record.id == &"gwendolyn":
			hunter = one
	_expect(knight != null and not knight.riding() and not knight.body.riding() and not hero.riding()
			and trail.size() == SaveData.PARTY_SIZE - 1,
			"combat mounting Traits do not automatically summon travel horses")
	_expect(animals.size() == 1 and animals[0].master == hunter
			and world.followers.summoned().is_empty(),
			"a Hunter's animal walks with the party, and it is nobody in the trail")
	_hold(Vector2.RIGHT)
	await _frames(300)
	var beside_her: float = Walker.flat(animals[0].global_position
			- hunter.global_position).length()
	var under: float = absf(animals[0].global_position.y - GroundRay.point_below(
			world.get_world_3d(), animals[0].global_position).y)
	_expect(beside_her < 3.0 and under < 0.05 and animals[0].creature.pace() > 1.0,
			"keeping beside her as she goes, on the ground: %.1f m off, %.1f m/s" % [beside_her,
			animals[0].creature.pace()])
	_hold(Vector2.ZERO)
	await _frames(30)
	var held: Array[StringName] = run.leader().taken.duplicate()
	var afoot: int = await _turn_about(hero)
	var walking: float = hero.pace()
	run.leader().taken.assign([&"domination/gift", &"domination/f_left"])
	world.call(&"_muster", true)
	await _frames(30)
	_expect(world.riding.toggle(), "the travel toggle summons the party horses")
	await _frames(110)
	_expect(hero.riding() and hero.body.riding() and is_equal_approx(hero.pace(),
			walking * Walker.TRAVEL_PACE),
			"the leader rides at 2.25 times walking speed, %.1f m/s" % hero.pace())
	var mounted: int = await _turn_about(hero)
	_expect(mounted > afoot * 3 and mounted > 20 and mounted < 300,
			"and comes round like a horse, not on the spot: %d frames against %d on foot"
			% [mounted, afoot])
	await _frames(30)
	var ground: float = hero.global_position.y
	_expect(not hero.dash(hero.heading), "a rider does not dash")
	Input.action_press(&"jump")
	var peak: float = 0.0
	for tick: int in range(90):
		await get_tree().physics_frame
		peak = maxf(peak, hero.global_position.y - ground)
	Input.action_release(&"jump")
	_expect(peak > 1.8, "and jumps higher from the saddle: %.2f m" % peak)
	await _frames(40)
	var sitting: float = _hips_of(hero.body) - hero.global_position.y
	_expect(sitting > 1.75 and absf(_hips_of(hero.body) - hero.body.steed.seat_point().y) < 0.05,
			"sitting on the horse's back, not in it: the hips %.2f m over the ground" % sitting)
	var dry: Vector3 = hero.global_position
	var shore: Vector3 = _waterline(world, Vector3(1.0, 0.0, 0.0))
	var deep: Vector3 = shore + Vector3(24.0, 0.0, 0.0)
	while world.sea.depth_at(deep.x, deep.z) < Walker.SWIM_FROM + 1.0:
		deep += Vector3.RIGHT
	var surface: float = world.sea.surface_at(deep.x, deep.z)
	hero.global_position = Vector3(deep.x, surface, deep.z)
	hero.reset_physics_interpolation()
	await _frames(150)
	var animal: Companion = world.followers.companions()[0] \
			if not world.followers.companions().is_empty() else null
	_expect(hero.swimming and hero.body.steed.visible and hero.body.steed.afloat
			and hero.body.steed.global_position.y < surface - 0.5
			and _hips_of(hero.body) > surface,
			"in deep water the horse swims under its rider, who stays in the saddle above it")
	_expect(animal != null and animal.creature.afloat and absf(animal.global_position.y
			- (surface - animal.creature.swim_depth())) < 0.3
			and String(animal.creature._player.current_animation).ends_with("Walk"),
			"and the Hunter's animal swims beside her, its head over the water")
	hero.global_position = dry
	hero.reset_physics_interpolation()
	await _frames(60)
	var press: InputEventAction = InputEventAction.new()
	press.action = &"mount"
	press.pressed = true
	Input.parse_input_event(press)
	await _frames(3)
	var lift: InputEventAction = InputEventAction.new()
	lift.action = &"mount"
	Input.parse_input_event(lift)
	await _frames(95)
	_expect(not hero.riding() and not hero.body.riding() and is_equal_approx(hero.pace(),
			walking), "the mount key gets the entire party down from the saddle")
	world.call(&"_muster", true)
	await _frames(10)
	_expect(not hero.riding(), "where they stay when the trail forms again, as after a fight")
	_expect(world.riding.toggle() and hero.riding(), "and back up")
	await _frames(110)
	hero.swimming = true
	var afloat: float = hero.gait()
	hero.swimming = false
	_expect(is_equal_approx(afloat, Walker.TRAVEL_PACE)
			and is_equal_approx(hero.gait(), Walker.TRAVEL_PACE),
			"travel horses keep the same speed multiplier while swimming")
	world.riding.toggle()
	await _frames(95)
	run.leader().taken.assign([&"change/gift", &"creation/gift"])
	world.call(&"_muster", true)
	await _frames(30)
	var called: Array[Follower] = world.followers.summoned()
	_expect(not hero.riding() and not hero.shaped() and called.size() == 1
			and called[0].body.flat
			and world.followers.walkers().size() == SaveData.PARTY_SIZE - 1,
			"a Summoner's creature follows behind the party's people, in its own colour")
	_expect(hero.change_way() and hero.shaped() and hero.body.shifted()
			and hero.pace() > walking, "a Druid who leads takes their beast's shape at the "
			+ "feature key, and outruns their own pace: %.1f m/s" % hero.pace())
	_expect(hero.change_way() and not hero.shaped() and not hero.body.shifted(),
			"and their own again")
	run.leader().taken.assign(held)
	world.call(&"_muster", true)
	await _frames(30)
	_expect(not hero.riding() and world.followers.summoned().is_empty(),
			"and back in their own kit, the leader walks and nothing is summoned")
	pass

# Where a body's hips are, in the world.
func _hips_of(body: Avatar) -> float:
	var bone: int = body._skeleton.find_bone(&"Hips")
	return (body._skeleton.global_transform * body._skeleton.get_bone_global_pose(bone).origin).y

# How many frames the leader takes to come about: running one way, then asked the other.
func _turn_about(hero: PlayerBody) -> int:
	_hold(Vector2.RIGHT)
	await _frames(60)
	var start: Vector3 = hero.heading
	_hold(Vector2.LEFT)
	var frames: int = 0
	while hero.heading.dot(start) > -0.9 and frames < 300:
		await get_tree().physics_frame
		frames += 1
	_hold(Vector2.ZERO)
	await _frames(40)
	return frames

# That nobody in the party twitches round as it walks, stops and turns: the leader, the
# followers on foot and on their mounts, and a Hunter's animal each turn the way they go and
# settle, never flicking back and forth between two ways (counted as a turn one frame undone the
# next by more than a degree each way).
func _check_steady_turns(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	hero.global_position = world.terrain.ground_at(Vector3(60.0, 0.0, -60.0))
	hero.reset_physics_interpolation()
	world.call(&"_muster", true)
	await _frames(60)
	var bodies: Array[Node3D] = [hero]
	for one: Follower in world.followers.walkers():
		bodies.append(one)
	for one: Companion in world.followers.companions():
		bodies.append(one)
	var last: PackedFloat32Array = []
	var turned: PackedFloat32Array = []
	var flicks: PackedInt32Array = []
	for body: Node3D in bodies:
		last.append(body.global_rotation.y)
		turned.append(0.0)
		flicks.append(0)
	var walk: Array[Vector2] = [Vector2.RIGHT, Vector2.ZERO, Vector2.UP, Vector2.ZERO,
			Vector2(-0.7, 0.7), Vector2.ZERO, Vector2.LEFT, Vector2.ZERO]
	for way: Vector2 in walk:
		_hold(way)
		for frame: int in range(75):
			await get_tree().physics_frame
			for index: int in range(bodies.size()):
				var now: float = bodies[index].global_rotation.y
				var change: float = rad_to_deg(angle_difference(last[index], now))
				if absf(change) > 1.0 and absf(turned[index]) > 1.0 \
						and signf(change) != signf(turned[index]):
					flicks[index] += 1
				turned[index] = change
				last[index] = now
	_hold(Vector2.ZERO)
	var names: PackedStringArray = []
	for index: int in range(bodies.size()):
		names.append("%s %d" % [bodies[index].name, flicks[index]])
	print("turning flicks: %s" % ", ".join(names))
	_expect(Array(flicks).max() <= 1, "walking, stopping and turning, nobody in the party "
			+ "twitches back and forth: %s" % ", ".join(names))
	pass

# Holds the movement keys toward a way on the screen, nothing for none.
func _hold(way: Vector2) -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	if way.x > 0.2:
		Input.action_press(&"move_right", way.x)
	elif way.x < -0.2:
		Input.action_press(&"move_left", -way.x)
	if way.y > 0.2:
		Input.action_press(&"move_down", way.y)
	elif way.y < -0.2:
		Input.action_press(&"move_up", -way.y)
	pass

# Where the land meets the sea, walking out from the tower along a direction.
func _waterline(world: Overworld, way: Vector3) -> Vector3:
	var spot: Vector3 = Vector3.ZERO
	while world.sea.depth_at(spot.x, spot.z) < 0.0 \
			and spot.length() < world.terrain.extent().size.length():
		spot += way * 0.5
	return world.terrain.ground_at(spot)

# How far a unit still is from its seat in its side's line.
func _seat_gap(battle: Battle, unit: Entity) -> float:
	var seat: Vector3 = battle.formation.to_global(battle.formation.seat_of(unit))
	return Walker.flat(unit.global_position - seat).length()

# That the camera turns round the party on the right stick (and the mouse, the same turn), that
# walking follows it, and that the corner map turns with it, right on the screen still right on
# the map; and that it tilts within its limits.
func _check_turning(world: Overworld, hero: PlayerBody) -> void:
	var camera: WorldCamera = world.camera
	var right: Vector3 = Walker.flat(camera.global_basis.x).normalized()
	Input.action_press(&"turn_right")
	await _frames(40)
	Input.action_release(&"turn_right")
	await _frames(60)
	var ahead: Vector3 = -Walker.flat(camera.global_basis.z).normalized()
	_expect(ahead.dot(right) > 0.3, "the right stick turns the camera round the party: %.2f"
			% ahead.dot(right))
	var turned_right: Vector3 = Walker.flat(camera.global_basis.x).normalized()
	var start: Vector3 = hero.global_position
	Input.action_press(&"move_right")
	await _frames(40)
	Input.action_release(&"move_right")
	await _frames(10)
	var moved: Vector3 = Walker.flat(hero.global_position - start)
	_expect(moved.normalized().dot(turned_right) > 0.9,
			"and walking right follows the turned camera: %.2f" % moved.normalized().dot(
			turned_right))
	camera.tilt(90.0)
	await _frames(60)
	var steepest: float = camera.angle
	camera.tilt(-90.0)
	await _frames(60)
	_expect(absf(steepest - WorldCamera.TILT_MOST) < 0.1 and absf(camera.angle
			- WorldCamera.TILT_LEAST) < 0.1, "and it tilts, never past its limits: %.0f to %.0f degrees"
			% [camera.angle, steepest])
	camera.face(WorldCamera.FRAMING.bearing)
	camera.pitch_to(WorldCamera.FRAMING.angle)
	await _frames(2)
	var kept: float = Settings.camera_sensitivity
	var swings: Array[float] = []
	for keen: float in [1.0, 2.0]:
		Settings.set_camera_sensitivity(keen)
		camera.face(WorldCamera.FRAMING.bearing)
		Input.action_press(&"turn_right")
		await _frames(10)
		Input.action_release(&"turn_right")
		await _frames(60)
		swings.append(absf(camera.bearing - WorldCamera.FRAMING.bearing))
	Settings.set_camera_sensitivity(9.0)
	var ceiling: float = Settings.camera_sensitivity
	Settings.set_camera_sensitivity(kept)
	_expect(absf(swings[1] / maxf(swings[0], 0.01) - 2.0) < 0.1
			and is_equal_approx(ceiling, Settings.SENSITIVITY_MOST),
			"the camera sensitivity setting scales the turn: %.1f and %.1f degrees, held to %.2f"
			% [swings[0], swings[1], ceiling])
	camera.face(WorldCamera.FRAMING.bearing)
	var eyes: int = 0
	Input.action_press(&"turn_right")
	await get_tree().process_frame
	for index: int in range(12):
		await get_tree().process_frame
		eyes += 1 if world.sight_eye.is_equal_approx(camera.get_camera_transform().origin) else 0
	Input.action_release(&"turn_right")
	camera.face(WorldCamera.FRAMING.bearing)
	await _frames(30)
	_expect(eyes == 12, "the see-through is fed this frame's camera, never the last one's, so "
			+ "its circle keeps up as the camera turns: %d of 12 frames" % eyes)
	_expect(is_equal_approx(Overworld.SIGHT_BODY.x, 4.0), "and it is 4 m round the leader")
	pass

# That nobody waits in the sands this phase (everyone is at the tower), and that a recruit set
# down there still joins once spoken to, and does not come back.
func _check_recruits(world: Overworld) -> void:
	var save_data: SaveData = GameState.save_data
	var standing: int = 0
	for child: Node in world.actors.get_children():
		standing += 1 if child is Npc else 0
	_expect(standing == 0, "no NPC stands in the sands; they are all at the tower: %d" % standing)
	save_data.roster.erase(save_data.member(&"qinoa"))
	var recruit: Npc = (load("res://world/npc.tscn") as PackedScene).instantiate() as Npc
	recruit.name = "Qinoa"
	recruit.record = Character.template(&"qinoa")
	recruit.role = Npc.Role.RECRUIT
	world.actors.add_child(recruit)
	recruit.global_position = world.terrain.ground_at(world.tower.global_position
			+ Vector3(6.0, 0.0, 40.0))
	world.npcs.adopt(recruit)
	await _frames(2)
	_expect(recruit.role == Npc.Role.RECRUIT, "a recruit set down in the sands waits there")
	world.player.global_position = recruit.global_position + Vector3(1.0, 0.0, 0.0)
	await _frames(8)
	_expect(world.hud.prompt_text().contains("Talk to Qinoa"), "walking up offers a talk: '%s'"
			% world.hud.prompt_text())
	world.player.interacted.emit()
	await _frames(2)
	_expect(world.conversation.active(), "talking opens the conversation")
	world.conversation.closed.emit()
	await _frames(4)
	var joined: Character = save_data.member(&"qinoa")
	_expect(joined != null and not joined.in_party and not world.actors.has_node("Qinoa"),
			"then she joins the roster, waiting at the tower with the party full")
	world.player.global_position = world.tower.arrival().origin
	await _frames(4)
	pass

# Where a world point falls on screen, normalised to a 1920-wide window.
func _screen(camera: Camera3D, point: Vector3) -> Vector2:
	var raw: Vector2 = camera.unproject_position(point)
	var span: Vector2 = camera.get_viewport().get_visible_rect().size
	return Vector2(960.0, 540.0) + (raw - span * 0.5) * (1080.0 / span.y)

# Plays a battle out headlessly, optionally letting the allies act too.
func _autoplay(battle: Battle, allies_act: bool) -> void:
	battle.cycle.rush()
	var tactics: Tactics = load("res://battle/tactics/brute.tres") as Tactics
	var frames: int = 0
	while not battle.cycle.current_state is PhaseFinish and frames < 30000:
		await _frames(1)
		frames += 1
		if not battle.cycle.current_state is PhasePlayer or battle.runner.busy() \
				or battle.cycle.taken >= battle.cycle.allowed():
			continue
		var actor: Entity = battle.cycle.current
		var plan: Outcome = tactics.plan(actor, battle) if allies_act else null
		if plan == null:
			var guarding: Action = actor.defending()
			plan = guarding.outcome(Order.on(actor, guarding, actor), battle)
		battle.commit(plan)
	pass

# That a fight closes on its winners and the result screen in the interface's own look: the
# battle's interface put away, the camera in front of the winners, the verdict across the top,
# the experience a win gave on its bar, and the key that moves on in a row of its own, under
# everything the board says, so a long defeat never runs under it.
func _check_result(battle: Battle, won: bool) -> void:
	await _frames(4)
	var screen: ResultScreen = battle.result_screen
	screen.finish_fill()
	await _frames(4)
	var tale: BattleResult = GameState.result
	_expect(not battle.hud.visible and battle.camera.shot == BattleCamera.Shot.VICTORY,
			"the fight closes on its winners, with its own interface put away")
	_expect(screen.verdict.text == ("Victory" if won else "Defeat")
			and screen.verdict.theme_type_variation == &"Signature"
			and screen.board.theme_type_variation == &"Pane",
			"the verdict stands across the top, the board in the interface's look: %s"
			% screen.verdict.text)
	if won:
		var after: int = tale.experience_before + tale.experience
		_expect(screen.bar.visible and tale.experience > 0 and screen.bar is ProgressLine
				and screen.gained.text.contains("+%d" % tale.experience)
				and is_equal_approx(screen.bar.value, float(SaveData.toward_for(after)))
				and screen.rank.text.contains(str(SaveData.level_for(after))),
				"a win draws the party's experience along its line: %s, %.0f of %.0f"
				% [screen.gained.text, screen.bar.value, screen.bar.max_value])
	else:
		_expect(not screen.bar.visible and screen.tolls.visible,
				"a defeat shows no experience, and what it cost: %s" % screen.tolls.text)
	var key: Rect2 = screen.onward.get_global_rect()
	var clear: bool = not key.intersects(screen.head.get_global_rect())
	for words: Label in [screen.spoils, screen.tolls, screen.rank, screen.rise]:
		if words.is_visible_in_tree():
			clear = clear and words.get_global_rect().end.y <= key.position.y + 0.5
	_expect(clear and screen.board.get_global_rect().intersection(
			screen.head.get_global_rect()).get_area() == 0.0,
			"and the key to move on stands below everything the board says, never over it")
	pass

# That the pause overlay holds every pack where it stands, one walking home not taking a step
# while it is up, and lets them go as it closes.
func _check_overlay_hold(world: Overworld) -> void:
	var pack: EnemyGroup = null
	for group: EnemyGroup in world._groups:
		if is_instance_valid(group) and not group.dormant and pack == null:
			pack = group
	_expect(pack != null, "a pack walks the sands for the overlay to hold")
	if pack == null:
		return
	world.player.shelter(60.0)
	pack.leader().global_position = world.terrain.ground_at(pack.home + Vector3(6.0, 0.0, 0.0))
	pack.calm()
	await _frames(4)
	var from: Vector3 = pack.where()
	await _frames(20)
	var walked: float = pack.where().distance_to(from)
	PauseMenu.open()
	await _frames(2)
	var stood: Vector3 = pack.where()
	await _frames(40)
	var all_held: bool = true
	for group: EnemyGroup in world._groups:
		all_held = all_held and (not is_instance_valid(group) or group.held())
	var still: bool = pack.where().is_equal_approx(stood)
	PauseMenu.close()
	await _frames(20)
	_expect(walked > 0.1 and all_held and still and not pack.held()
			and pack.where().distance_to(stood) > 0.1,
			"the pause overlay holds every pack where it stands (one walking home moved %.2f m "
			% walked + "before it, none under it and %.2f m after) and lets them go as it closes"
			% pack.where().distance_to(stood))
	world.player.shelter(0.0)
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
