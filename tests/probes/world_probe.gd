extends Node

var _fails: int = 0

# Walks the sands: the camera, the trail, the map, the packs, and a fight met on a pack's spot.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(4)
	var world: Overworld = get_tree().current_scene as Overworld
	var hero: PlayerBody = world.player
	var camera: WorldCamera = world.camera
	_expect(hero.global_position.distance_to(world.home.global_position) < 1.0,
			"commander starts at home")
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
		high = maxf(high, absf(one.global_position.y))
		apart = maxf(apart, one.global_position.distance_to(hero.global_position))
		tight = minf(tight, one.global_position.distance_to(hero.global_position))
		for other: Follower in mustered:
			if other != one:
				tight = minf(tight, one.global_position.distance_to(other.global_position))
	print("muster: high %.2f apart %.2f tight %.2f" % [high, apart, tight])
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
	_expect(tail == 1, "and one holds its tail: %d" % tail)
	await _frames(30)
	var drifted: float = 0.0
	for one: Follower in mustered:
		drifted = maxf(drifted, absf(one.global_position.y))
	_expect(drifted < 0.2, "and they stay grounded while nobody walks: %.2f m" % drifted)
	_expect(is_equal_approx(hero.reach, hero.far_sight), "hunter commander sees far: %d" % hero.reach)
	var right: Vector3 = Walker.flat(camera.global_basis.x).normalized()
	var back: Vector3 = Walker.flat(camera.global_basis.z).normalized()
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0, 30.0))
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
	var seen: Vector2 = camera.unproject_position(hero.global_position)
	var middle: Vector2 = get_viewport().get_visible_rect().size * 0.5
	_expect(seen.distance_to(middle) < 160.0, "the eye keeps him near the middle: %s" % seen)
	var bearing: float = rad_to_deg(atan2(-camera.global_basis.z.x, -camera.global_basis.z.z))
	_expect(absf(angle_difference(deg_to_rad(bearing), deg_to_rad(camera.bearing + 180.0))) < 0.01,
			"the eye looks along its bearing: %.1f" % bearing)
	var tower: Node3D = world.actors.get_node("Tower") as Node3D
	hero.global_position = world.terrain.ground_at(tower.global_position - right * 9.0)
	await _frames(2)
	Input.action_press(&"move_right")
	await _frames(90)
	Input.action_release(&"move_right")
	var short: float = (hero.global_position - tower.global_position).dot(right)
	_expect(short < -4.0, "the tower blocks the commander: %.2f" % short)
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
	hero.global_position = world.terrain.ground_at(shore - right * 8.0)
	await _frames(20)
	_expect(not hero.swimming and not hero.body.is_swimming(),
			"and he stands again on dry land")
	world.deep_guard.calm()
	var at_sea: Vector3 = shore + right * 80.0
	var kept: Vector3 = world._clearing(at_sea, camera.yaw())
	_expect(Walker.flat(kept - at_sea).length() < 0.01,
			"a spot with no dry ground in reach keeps its own spot: %s" % kept)
	var named: Array[Node3D] = world._blockers(tower.global_position, camera.yaw())
	_expect(named.has(tower), "and names what stands on the field, to hide it: %s" % [named])
	await _frames(2)
	_expect(GameState.save_data.in_world and GameState.save_data.world_position.distance_to(
			Vector2(hero.global_position.x, hero.global_position.z)) < 0.01,
			"the journey tracks where the leader stands")
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0, 30.0))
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
	hero.freeze()
	mate.global_position = hero.global_position
	await _frames(2)
	_expect(mate.crowd_push().length() > 0.0,
			"a marcher pressed against the leader feels the push")
	await _frames(40)
	_expect(mate.global_position.distance_to(hero.global_position) > 0.6
			and mate.crowd_push().is_zero_approx(),
			"and steps out of them: %.2f m" %
			mate.global_position.distance_to(hero.global_position))
	hero.frozen = false
	var faced: Vector3 = mate.heading
	Input.action_press(&"move_up")
	await _frames(40)
	Input.action_release(&"move_up")
	await _frames(10)
	_expect(mate.heading.distance_to(faced) > 0.1 and mate.heading.dot(
			Walker.flat(mate.velocity).normalized()) > 0.5,
			"and everyone faces the way they walk")
	var leader: Vector2 = Vector2(hero.global_position.x, hero.global_position.z)
	world.hud.draw_map(world._map_marks(), leader)
	await _frames(2)
	var map: WorldMap = world.hud.map
	_expect(map.visible and map.marks.size() >= 5,
			"the corner map marks the tower, the party and what roams: %d" % map.marks.size())
	_expect(map.follow and map.to_pixels(leader).distance_to(map.size * 0.5) < 1.0,
			"the leader stands at the middle of the corner map: %s" % map.to_pixels(leader))
	var home_spot: Vector2 = map.to_pixels(Vector2.ZERO)
	world.hud.draw_map(world._map_marks(), leader + Vector2(right.x, right.z) * 10.0)
	_expect(map.to_pixels(Vector2.ZERO).x < home_spot.x - 4.0,
			"and the map slides under them as they walk: the tower moved %.1f px" %
			(home_spot.x - map.to_pixels(Vector2.ZERO).x))
	world.hud.draw_map(world._map_marks(), leader)
	var ahead_spot: Vector2 = map.to_pixels(Vector2(right.x, right.z) * 40.0)
	_expect(ahead_spot.x - home_spot.x > 8.0 and absf(ahead_spot.y - home_spot.y) < 2.0,
			"and the sheet is turned with the camera: right on screen is right on the map: %s" %
			[ahead_spot - home_spot])
	var back_spot: Vector2 = map.to_pixels(Vector2(camera.global_basis.z.x,
			camera.global_basis.z.z).normalized() * 40.0)
	_expect(back_spot.y - home_spot.y > 8.0 and absf(back_spot.x - home_spot.x) < 2.0,
			"and down the screen is down the map: %s" % [back_spot - home_spot])
	_expect(map.place_of(map.to_pixels(Vector2(24.0, -12.0))).distance_to(
			Vector2(24.0, -12.0)) < 0.5, "a spot on the sheet reads back as the same sands")
	var tower_prop: StaticBody3D = world.actors.get_node("Tower") as StaticBody3D
	var hull: GeometryInstance3D = tower_prop.get_node("Walls") as GeometryInstance3D
	hero.global_position = tower_prop.global_position \
			- Walker.flat(camera.global_position - tower_prop.global_position).normalized() * 6.0
	await _frames(40)
	print("veil %.2f" % hull.transparency)
	_expect(hull.transparency > 0.3,
			"whatever stands between the eye and the leader fades out: %.2f" % hull.transparency)
	hero.global_position = world.terrain.ground_at(Vector3(0.0, 0.0, 30.0))
	await _frames(20)
	_expect(hull.transparency > 0.3, "and stays faded for a moment after the way clears, so an "
			+ "edge walked along never flickers: %.2f" % hull.transparency)
	await _frames(roundi(WorldCamera.VEIL_LINGER * 60.0) + 40)
	_expect(hull.transparency < 0.05, "and comes back once the way is clear: %.2f" %
			hull.transparency)
	var shard: Pickup = world.actors.get_node("Relic1") as Pickup
	hero.global_position = shard.global_position
	await _frames(6)
	var charm: Article = load("res://items/library/charm.tres") as Article
	_expect(GameState.save_data.inventory.holds(charm) == 1
			and GameState.save_data.relics_found.has(&"shard_dune"),
			"relic gathered once")
	hero.global_position += Vector3(0.5, 0.0, 0.0)
	await _frames(6)
	_expect(GameState.save_data.inventory.holds(charm) == 1, "no double count")
	var pack: EnemyGroup = world.actors.get_node("Pack1") as EnemyGroup
	var planted: Vector3 = pack.global_position
	_expect(pack.figures.size() == pack.encounter.foes.size(),
			"every foe of the pack stands in the sands: %d" % pack.figures.size())
	hero.global_position = world.terrain.ground_at(planted - right * (pack.notice_range - 1.0))
	await _frames(40)
	var watching: float = 1.0
	for figure: Avatar in pack.figures:
		var ahead: Vector3 = Walker.flat(-figure.global_basis.z).normalized()
		watching = minf(watching, ahead.dot(Walker.flat(hero.global_position
				- figure.global_position).normalized()))
	_expect(watching > 0.9, "the pack turns to face the party as it nears: %.2f" % watching)
	_expect(world.battle == null and pack.global_position.distance_to(planted) < 0.01,
			"but holds its ground, and no fight starts outside its reach")
	hero.global_position = world.terrain.ground_at(planted - right * (pack.trigger_range - 1.0))
	var waited: int = 0
	while world.battle == null and waited < 600:
		await _frames(1)
		waited += 1
	var push_gap: float = world.battle.camera.global_position.distance_to(camera.global_position) \
			if world.battle != null else 99.0
	await _frames(30)
	var battle: Battle = world.battle
	_expect(battle != null and battle.hosted and get_tree().current_scene == world,
			"coming within its reach starts the battle in place")
	_expect(battle.camera.current, "the battle camera takes over")
	print("push-in gap %.1f m" % push_gap)
	_expect(push_gap < 4.0,
			"and pushes in from where the eye stood rather than cutting: %.1f m" % push_gap)
	_expect(not hero.visible and not world.followers.visible and not pack.visible,
			"the walkers and the pack step aside for the units")
	_expect(world.actors.process_mode == Node.PROCESS_MODE_DISABLED and not world.hud.visible,
			"the sands hold still")
	var at: Vector2 = GameState.save_data.world_position
	var spot: Vector3 = Vector3(at.x, 0.0, at.y)
	_expect(Walker.flat(battle.global_position - planted).length() < 0.01,
			"the court stands on the pack's own spot")
	var toward: float = Walker.flat(battle.global_basis.x).normalized().dot(right)
	_expect(toward > cos(PI / 4.0) - 0.01,
			"turned so the party's side faces the way it came: %.2f" % toward)
	var inside: int = 0
	for area: BattleArea in battle.formation.areas():
		var local: Vector3 = battle.to_local(area.global_position)
		if absf(local.x) + area.size.x * 0.5 <= Battle.FOOTPRINT.x * 0.5 + 0.01 \
				and absf(local.z) + area.size.y * 0.5 <= Battle.FOOTPRINT.z * 0.5 + 0.01:
			inside += 1
	_expect(inside == 8, "the footprint covers all eight areas: %d" % inside)
	var clashing: PackedStringArray = []
	for child: Node in world.actors.get_children():
		var prop: Node3D = child as Node3D
		if prop == null or not prop.visible \
				or not (prop is StaticBody3D or prop is EnemyGroup or prop is Pickup):
			continue
		var local: Vector3 = battle.to_local(prop.global_position)
		if absf(local.x) < Battle.FOOTPRINT.x * 0.5 and absf(local.z) < Battle.FOOTPRINT.z * 0.5:
			clashing.append(prop.name)
	_expect(clashing.is_empty(), "nothing solid stands on the stage: %s" % clashing)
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
	_expect(absf(battle.global_position.y - world.terrain.mean_height(battle.global_position,
			battle.rotation.y, Overworld.COURT_SIZE)) < 0.01,
			"the stage stands at the mean height of the ground its court covers")
	var lifted: float = 0.0
	for area: BattleArea in battle.formation.areas():
		var edge: MeshInstance3D = area.get_node("Edge") as MeshInstance3D
		var corners: PackedVector3Array = edge.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for corner: Vector3 in corners:
			var point: Vector3 = edge.to_global(corner)
			lifted = maxf(lifted, absf(point.y - GroundRay.point_below(space, point).y
					- BattleArea.PLATE_HEIGHT))
	_expect(lifted < 0.02,
			"and the court's lines lie over the dunes, a hand's breadth up: %.3f m off" % lifted)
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
	while battle.cycle.current == null and opening < 300:
		await _frames(1)
		opening += 1
	await _frames(20)
	var seated: int = 0
	for unit: Entity in battle.units():
		if _offset(battle, unit) < 0.5:
			seated += 1
	_expect(seated == battle.units().size(), "and stands in place once the march is done: %d"
			% seated)
	var floating: float = 0.0
	for unit: Entity in battle.units():
		floating = maxf(floating, absf(unit.global_position.y
				- GroundRay.point_below(space, unit.global_position).y))
	_expect(floating < 0.02, "every unit stands on the ground under it: %.3f m off" % floating)
	_expect(battle.camera.shot == BattleCamera.Shot.SHOULDER, "the first turn opens over a shoulder")
	battle.camera._eye = Vector3(-9.0, -4.0, 0.0)
	battle.camera._place()
	var seat: Vector3 = battle.camera.global_position
	_expect(seat.y >= GroundRay.point_below(space, seat).y + BattleCamera.GROUND_CLEARANCE - 0.01,
			"a camera seat sunk in a rise is lifted clear of the ground")
	battle.camera.frame_field()
	battle.camera._eye = battle.camera._eye_goal()
	battle.camera._aim = battle.camera._aim_goal()
	battle.camera._place()
	var records: int = 0
	for unit: Entity in battle.side(Entity.Team.ALLY):
		if unit.character != null:
			records += 1
	_expect(records == 4 and battle.side(Entity.Team.FOE).size() == 2,
			"party of 4 records vs 2 husks")
	var ally: Entity = battle.side(Entity.Team.ALLY)[0]
	var foe: Entity = battle.side(Entity.Team.FOE)[0]
	_expect(_screen(battle.camera, ally.global_position).x
			< _screen(battle.camera, foe.global_position).x,
			"the party stands on the screen's left")
	var framed: int = 0
	for area: BattleArea in battle.formation.areas():
		var whole: bool = true
		for across: float in [-0.5, 0.5]:
			for deep: float in [-0.5, 0.5]:
				var edge: Vector3 = area.to_global(Vector3(area.size.x * across, 0.0,
						area.size.y * deep))
				var shown: Vector2 = _screen(battle.camera, edge)
				whole = whole and shown.x > 0.0 and shown.x < 1920.0 and shown.y > 110.0 \
						and shown.y < 880.0
		framed += 1 if whole else 0
	_expect(framed == 8, "the opening frame shows every area whole: %d" % framed)
	_expect(battle.camera.global_position.distance_to(battle.to_global(Vector3(-9.0, 0.0, 0.0)))
			< battle.camera.global_position.distance_to(battle.to_global(Vector3(9.0, 0.0, 0.0))),
			"and it stands on the party's side")
	battle.camera.follow(battle.cycle.current)
	var van: BattleArea = battle.formation.home(Entity.Team.ALLY, BattleArea.Row.VAN)
	var rear: BattleArea = battle.formation.home(Entity.Team.ALLY, BattleArea.Row.REAR)
	var fore: Array[Entity] = battle.formation.within(van)
	_expect(fore.size() >= 2, "the vanguard holds a line: %d" % fore.size())
	if fore.size() >= 2:
		_expect(not battle.formation.has_room(rear) or battle.formation.behind(fore[0]) == rear,
				"behind still means the rearguard on the turned stage")
		var spread: Vector3 = fore[1].global_position - fore[0].global_position
		_expect(absf(spread.dot(battle.global_basis.x)) < 0.01,
				"a line stands across the stage, not along it")
	var xp_before: int = GameState.save_data.experience
	await _autoplay(battle, true)
	_expect(battle.result_screen.visible and GameState.result.won, "battle won")
	battle.result_screen.moved_on.emit()
	await _frames(60)
	_expect(get_tree().current_scene == world and world.battle == null,
			"the debrief returns to exploring, in place")
	_expect(not world.actors.has_node("Pack1"), "the beaten pack is gone")
	_expect(world.camera.current and hero.visible and not hero.frozen and world.hud.visible,
			"the commander walks again under the eye")
	_expect(Walker.flat(hero.global_position - spot).length() < 1.0
			and absf(hero.global_position.y - world.terrain.height_at(spot.x, spot.z)) < 0.2,
			"he stands where he fought, on the sand: %s" % hero.global_position)
	_expect(hero.footing() == &"sand", "and his footfalls read the sand under him: %s"
			% hero.footing())
	_expect(world.followers.walkers().size() == 3 and world.followers.visible, "the parade re-forms")
	_expect(GameState.save_data.experience > xp_before, "the party gains experience")
	_expect(not world.actors.has_node("Relic1"), "gathered relic stays gone")
	var other: EnemyGroup = world.actors.get_node("Pack2") as EnemyGroup
	hero.global_position = world.terrain.ground_at(other.global_position - right * 2.0)
	await _frames(40)
	_expect(world.battle == null and not hero.touchable(), "a short respite after a win")
	waited = 0
	while world.battle == null and waited < 600:
		await _frames(1)
		waited += 1
	await _frames(30)
	battle = world.battle
	_expect(battle != null, "then the next pack may strike")
	for unit: Entity in battle.side(Entity.Team.ALLY):
		unit.wound(999)
	await _frames(20)
	await _autoplay(battle, false)
	_expect(not GameState.result.won and not GameState.save_data.in_world,
			"defeat sends the party home")
	battle.result_screen.moved_on.emit()
	await _frames(60)
	world = get_tree().current_scene as Overworld
	_expect(world != null and world.battle == null
			and world.player.global_position.distance_to(world.home.global_position) < 1.0,
			"commander wakes at home")
	_expect(world.actors.has_node("Pack2"), "the unbeaten pack remains")
	var scarred: int = 0
	for one: Character in GameState.save_data.party():
		scarred += one.scars.size()
	_expect(scarred >= 4, "the fallen carry scars: %d" % scarred)
	await _flee(world, right)
	await _check_prints(world)
	await _check_formation(world)
	await _check_deep_sea(world)
	print("WORLD done fails=%d" % _fails)
	get_tree().quit()
	pass

# That the party wears the Mixamo mannequins and moves them: a walk or a run while going, idle
# once stopped, while what roams keeps its capsule; a man wears X Bot until Y Bot is dropped in.
func _check_models(world: Overworld, hero: PlayerBody) -> void:
	var body: Avatar = hero.body
	_expect(body.model != null and not body.shape.visible,
			"the leader wears a mannequin, not the capsule")
	Input.action_press(&"move_right")
	await _frames(30)
	var going: String = body._player.current_animation if body._player != null else ""
	Input.action_release(&"move_right")
	await _frames(40)
	var resting: String = body._player.current_animation if body._player != null else ""
	print("moving: %s, then %s" % [going, resting])
	_expect(going.ends_with("run") or going.ends_with("walk"),
			"and runs while going: %s" % going)
	_expect(resting.ends_with("idle"), "then stands idle once stopped: %s" % resting)
	var pack: EnemyGroup = world.actors.get_node("Pack1") as EnemyGroup
	_expect(pack.figures[0].model == null and pack.figures[0].shape.visible,
			"a pack of Nightmares keeps its capsules until they have models")
	var man: Character = Character.template(&"trevelyan")
	var mannequin: PackedScene = Avatar.model_for(man)
	_expect(man.gender == Character.Gender.MALE and mannequin != null
			and mannequin.resource_path == (Avatar.MALE_MODEL
			if ResourceLoader.exists(Avatar.MALE_MODEL) else Avatar.FEMALE_MODEL),
			"a man wears Y Bot, or X Bot until Y Bot is here: %s" % mannequin.resource_path)
	pass

# Runs the party away from a staged fight and checks where they land.
func _flee(world: Overworld, right: Vector3) -> void:
	var quarry: EnemyGroup = world.actors.get_node("Pack2") as EnemyGroup
	await _frames(400)
	world.player.global_position = world.terrain.ground_at(quarry.global_position - right * 2.0)
	var waited: int = 0
	while world.battle == null and waited < 900:
		await _frames(1)
		waited += 1
	var battle: Battle = world.battle
	_expect(battle != null, "the pack catches the party again")
	waited = 0
	while (not battle.controller.awake or battle.runner.busy()) and waited < 1800:
		await _frames(1)
		waited += 1
	var hud: BattleHud = battle.hud
	_expect(hud.flee.visible and not hud.flee.disabled, "Escape waits under the little court")
	var odds: SkillCheck = battle.escape_check()
	_expect(odds != null and odds.chance() > 0.0 and odds.chance() < 1.0,
			"getting away is a contest of legs: %d%%" % roundi(odds.chance() * 100.0))
	var tries: int = 0
	while not battle.fled and tries < 8:
		waited = 0
		while (not battle.controller.awake or battle.runner.busy()) and waited < 1800:
			await _frames(1)
			waited += 1
		if battle.cycle.current == null or battle.cycle.current.team != Entity.Team.ALLY:
			await _frames(10)
			continue
		hud.flee.pressed.emit()
		await _frames(2)
		if tries == 0:
			_expect(hud.flee.text.contains("?"), "the first press asks whether you mean it")
		hud.flee.pressed.emit()
		await _frames(40)
		tries += 1
	_expect(battle.fled, "and a won contest carries the party off: %d tries" % tries)
	await _frames(40)
	_expect(battle.verdict() == 0, "fleeing ends the fight")
	waited = 0
	while not battle.result_screen.visible and waited < 300:
		await _frames(1)
		waited += 1
	_expect(GameState.result != null and GameState.result.fled and GameState.save_data.in_world,
			"the party is still out in the sands")
	_expect(not GameState.save_data.encounters_cleared.has(quarry.key),
			"and the pack is not counted as beaten")
	battle.result_screen.moved_on.emit()
	await _frames(60)
	_expect(world.battle == null and world.actors.has_node("Pack2"),
			"walking resumes with the pack still there")
	_expect(not world.player.touchable(), "with a longer respite to get away")
	await _frames(roundi(Overworld.FLED_RESPITE * 60.0) + 30)
	_expect(world.battle == null and world.player.touchable() and not quarry.ready_to_engage(),
			"and the pack holds back while the party is still in its reach")
	world.player.global_position = world.terrain.ground_at(quarry.global_position
			- right * (quarry.trigger_range + EnemyGroup.REARM_MARGIN + 4.0))
	await _frames(4)
	_expect(quarry._armed, "until they have walked out of it")
	pass

# That feet coming down on dry sand press prints the sand keeps for a while, and none in water.
func _check_prints(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	hero.shelter(9999.0)
	hero.global_position = world.terrain.ground_at(Vector3(20.0, 0.0, 40.0))
	await _frames(20)
	var marks: SandMarks = world.sand_marks
	marks.pending().clear()
	Input.action_press(&"move_right")
	await _frames(90)
	Input.action_release(&"move_right")
	var on_sand: int = floori(float(marks.pending().size()) / 8.0)
	marks.pending().clear()
	var pool: WaterBody = world.inland.get_node("Pool1") as WaterBody
	var shallow: Vector3 = pool.global_position
	while pool.depth_at(shallow.x, shallow.z) > 0.4:
		shallow += Vector3.LEFT * 0.5
	hero.global_position = world.terrain.ground_at(shallow)
	await _frames(10)
	marks.pending().clear()
	Input.action_press(&"move_down")
	await _frames(40)
	Input.action_release(&"move_down")
	var in_water: int = 0
	var pending: PackedFloat32Array = marks.pending()
	for index: int in range(0, pending.size(), 8):
		if pool.depth_at(pending[index], pending[index + 1]) > SandMarks.DRY_BELOW:
			in_water += 1
	print("prints: %d walking on sand, %d in the water" % [on_sand, in_water])
	_expect(on_sand >= 4, "walking on sand presses prints where the feet land: %d" % on_sand)
	_expect(in_water == 0, "and none where they land in water")
	_expect(is_equal_approx(marks.cell_size(), SandMarks.SPAN / float(SandMarks.CELLS))
			and SandMarks.FADE > 10.0, "and the sand keeps them a while before they fill in")
	pass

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
	world.followers.form(hero, GameState.save_data.party())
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

# That a swimmer out over the deep sea draws its guard, which circles nearer and strikes; the
# fight stands on the water, and afterwards the party comes round in the shallows.
func _check_deep_sea(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var out: Vector3 = Vector3.ZERO
	var way: Vector3 = Vector3(1.0, 0.0, 1.0).normalized()
	while world.sea.depth_at(out.x, out.z) < DeepSeaGuard.DEPTH + 2.0 and out.length() < 400.0:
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

# Holds the movement keys for a direction on the screen.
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
	while world.sea.depth_at(spot.x, spot.z) < 0.0 and spot.length() < 400.0:
		spot += way * 0.5
	return world.terrain.ground_at(spot)

# How far a unit sits from the middle of the staged field.
func _offset(battle: Battle, unit: Entity) -> float:
	return absf(battle.to_local(unit.global_position).x
			- battle.to_local(unit.area.global_position).x)

# How far a unit still is from its seat in its area.
func _seat_gap(battle: Battle, unit: Entity) -> float:
	var line: int = battle.formation.within(unit.area).size()
	var seat: Vector3 = unit.area.global_position if unit.alone() \
			else unit.area.slot(unit.tier, line)
	return Walker.flat(unit.global_position - seat).length()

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
		if battle.hud.prompt.visible and battle.reply < 0:
			battle.answer(true)
			continue
		if not battle.cycle.current_state is PhasePlayer or battle.runner.busy():
			continue
		var plan: Outcome = tactics.plan(battle.cycle.current, battle) if allies_act else null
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
