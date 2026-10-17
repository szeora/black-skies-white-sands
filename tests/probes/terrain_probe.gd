extends Node

const ERG: Vector3 = Vector3(380.0, 0.0, -340.0)
const OASIS: Vector3 = Vector3(-260.0, 0.0, 160.0)
const BASIN: Vector3 = Vector3(-730.0, 0.0, 10.0)
const FOREST: Vector3 = Vector3(-1480.0, 0.0, -30.0)
const SUMMIT: Vector3 = Vector3(-880.0, 0.0, -620.0)
const COLUMNS: int = 6657
const ROWS: int = 4289
const BUILD_RATE: float = 64.0
const WAYS: int = 16
const CLIFF_RISE: float = 0.8
const KNEE_DEEP: float = 0.5

var _fails: int = 0

# Regresses the archived procedural fixture: heights against collision, the plaza, regions, the
# continent and the sea around it, the shore field the waves come in along, the pools, the rivers,
# the walkers the water ripples round, the ground map, the rock outcrops and the scattered trees,
# plants and boulders, the patches drawn, the moon's baked shadows, the volcano and its lava,
# grounded props, a dune walked over, a rock formation refused, the stage search, the ground never
# seen through and the flat sand.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await get_tree().process_frame
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://tests/fixtures/legacy_overworld.tscn")
	await _frames(6)
	var world: Overworld = get_tree().current_scene as Overworld
	var ground: Terrain = world.terrain
	var hero: PlayerBody = world.player
	hero.shelter(9999.0)
	await _check_heightmap(world, ground)
	_check_regions(ground)
	_check_paths(world, ground)
	_check_no_ledges(world, ground)
	_check_shore(world, ground)
	_check_shore_field(world, ground)
	await _check_pools(world, ground, hero)
	_check_river(world, ground)
	_check_river_mouths(world)
	await _check_ripples(world, hero)
	await _check_surf(world, hero)
	_check_ground_map(ground)
	_check_grass(world, ground)
	hero.global_position = ground.ground_at(Vector3(0.0, 0.0, 45.0))
	await _frames(20)
	_check_grass_field(world, ground)
	_check_growth(world)
	_check_soil(world, ground)
	_check_painting(world, ground)
	await _check_bend(world, hero)
	_check_outcrops(world, ground)
	await _check_scatter(world, ground, hero)
	_check_sand_slides(world, ground)
	await _check_region_sounds(world, ground, hero)
	_check_patches(ground)
	await _check_high_camera(world, ground)
	_check_view_distance(world, ground)
	_check_moon_shade(world, ground)
	await _check_lava(world, ground, hero)
	await _check_props(world, ground)
	await _check_walking(world, ground, hero)
	_check_stage_search(world)
	_check_sightline(ground)
	_check_camera_clear(world, ground, hero)
	world.scatter.follow(hero)
	await _check_flat()
	print("TERRAIN done fails=%d" % _fails)
	get_tree().quit()
	pass

# That the heightmap loaded, agrees with the collision the walkers stand on, and is shaped right.
func _check_heightmap(world: Overworld, ground: Terrain) -> void:
	if world.scatter.distant != null:
		world.scatter.distant.finish()
	var built: int = Time.get_ticks_usec()
	ground.rebuild()
	var took: float = float(Time.get_ticks_usec() - built) / 1000.0
	await _frames(2)
	var spread: Vector2 = ground.height_range()
	print("terrain %d x %d, heights %.2f to %.2f m, built in %.1f ms" % [ground.columns,
			ground.rows, spread.x, spread.y, took])
	_expect(ground.columns == COLUMNS and ground.rows == ROWS
			and is_equal_approx(ground.pixel_size, 0.5),
			"the heightmap reads %d by %d samples, half a metre apart: %d x %d at %.2f m" % [
			COLUMNS, ROWS, ground.columns, ground.rows, ground.pixel_size])
	_expect(spread.x < world.sea.level - 8.0 and spread.y > 5.0,
			"with a seabed well under the sea and rock well above the tower's floor: %.2f to %.2f"
			% [spread.x, spread.y])
	var rate: float = took / (float(ground.columns * ground.rows) / 1000000.0)
	_expect(rate < BUILD_RATE, "and builds in under %.0f ms a million samples: %.1f ms in all, %.1f"
			% [BUILD_RATE, took, rate] + " a million")
	var worst: float = 0.0
	var missed: int = 0
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for spot: Vector2 in [Vector2(12.5, 30.25), Vector2(-40.0, 12.0), Vector2(60.0, -30.0),
			Vector2(38.0, -24.0), Vector2(-70.5, 64.5), Vector2(-48.0, -44.0),
			Vector2(-38.0, -34.0), Vector2(100.0, 30.0)]:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				Vector3(spot.x, 64.0, spot.y), Vector3(spot.x, -64.0, spot.y))
		query.collision_mask = Terrain.LAYER
		var hit: Dictionary = space.intersect_ray(query)
		if hit.is_empty():
			missed += 1
			continue
		worst = maxf(worst, absf((hit.get("position") as Vector3).y
				- ground.height_at(spot.x, spot.y)))
	_expect(missed == 0 and worst < 0.08,
			"the heights the game reads are the ground walkers stand on: %.3f m apart, %d missed"
			% [worst, missed])
	var plaza: float = 0.0
	for turn: int in range(12):
		var way: Vector2 = Vector2.from_angle(TAU * float(turn) / 12.0)
		for reach: float in [0.0, 6.0, 12.0]:
			plaza = maxf(plaza, absf(ground.height_at(way.x * reach, way.y * reach)))
	_expect(plaza < 0.05, "the tower stands on a flat plaza: %.3f m of relief" % plaza)
	var edge: Rect2 = ground.extent()
	var rim: float = -INF
	for share: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var along: Vector2 = edge.position + edge.size * share
		rim = maxf(rim, maxf(ground.height_at(along.x, edge.position.y),
				ground.height_at(along.x, edge.end.y)))
		rim = maxf(rim, maxf(ground.height_at(edge.position.x, along.y),
				ground.height_at(edge.end.x, along.y)))
	_expect(rim < world.sea.level - KNEE_DEEP - 4.0,
			"and its rim lies deep under the sea, so the whole shore is on the map: %.2f m" % rim)
	pass

# That the sea rings the island: its knee-deep line closes all the way round, with no wall on it.
func _check_shore(world: Overworld, ground: Terrain) -> void:
	var sea: WaterBody = world.sea
	var line: PackedVector2Array = ground.contour(sea.level - KNEE_DEEP)
	var crossed: int = 0
	var nearest: float = INF
	for way: int in range(WAYS):
		var out: Vector2 = Vector2.from_angle(TAU * float(way) / float(WAYS)) * 2400.0
		var first: float = INF
		for index: int in range(0, line.size() - 1, 2):
			var hit: Variant = Geometry2D.segment_intersects_segment(Vector2.ZERO, out,
					line[index], line[index + 1])
			if hit != null:
				first = minf(first, (hit as Vector2).length())
		if first < INF:
			crossed += 1
			nearest = minf(nearest, first)
	print("wading line: %d pieces, %.1f m from the tower at the closest" % [
			floori(line.size() * 0.5), nearest])
	_expect(crossed == WAYS, "the wading line rings the continent: crossed %d of %d ways out" % [
			crossed, WAYS])
	_expect(nearest > 60.0, "and keeps well away from the tower: %.1f m at the closest" % nearest)
	_expect(_shore_of(sea) == null, "and no wall stands along it: the water itself is the edge")
	var open_sea: Vector3 = Vector3(ground.extent().end.x - 8.0, 0.0, 0.0)
	_expect(sea.is_dry(Vector3.ZERO, 0.0, BattleSite.COURT_SIZE, BattleSite.SHORE_MARGIN)
			and not sea.is_dry(open_sea, 0.0, BattleSite.COURT_SIZE, BattleSite.SHORE_MARGIN)
			and sea.depth_at(open_sea.x, open_sea.z) > 8.0,
			"the tower stands on dry land, and the open sea runs deep")
	pass

# That the pools inland hold their water inside their round edges, that no two are alike or
# round, and that the deep oasis is waded into and swum across, with no wall anywhere.
func _check_pools(world: Overworld, ground: Terrain, hero: PlayerBody) -> void:
	var bodies: Array[WaterBody] = world.waters()
	var pools: Array[WaterBody] = []
	for body: WaterBody in bodies:
		if not body.is_endless() and not body is River:
			pools.append(body)
	var spilled: int = 0
	var shapes: PackedFloat32Array = PackedFloat32Array()
	for pool: WaterBody in pools:
		var middle: Vector2 = Vector2(pool.global_position.x, pool.global_position.z)
		var rim: float = 1.0 - 0.5 / minf(pool.size.x, pool.size.y) * 2.0
		var nearest: float = INF
		var furthest: float = 0.0
		for spot: Vector2 in ground.contour(pool.level, pool.extent()):
			var reach: float = ((spot - middle) / (pool.size * 0.5)).length()
			if reach > rim and reach <= 1.0:
				spilled += 1
			if reach <= 1.0:
				nearest = minf(nearest, spot.distance_to(middle))
				furthest = maxf(furthest, spot.distance_to(middle))
		shapes.append(furthest / maxf(nearest, 0.01))
	print("pools: %d, %d waterline points at their edge, shore spans %s" % [pools.size(),
			spilled, shapes])
	_expect(pools.size() >= 5 and bodies[0] == world.sea,
			"the sea and the pools are the waters of the world: %d pools" % pools.size())
	_expect(spilled == 0, "every pool's water closes inside its round edge: %d points out"
			% spilled)
	var round_ones: int = 0
	for span: float in shapes:
		round_ones += 1 if span < 1.4 else 0
	_expect(round_ones == 0, "and no pool is round: its shore wanders from its middle")
	_expect(is_inf(pools[0].depth_at(0.0, 0.0)), "and a pool holds no water beyond it")
	var oasis: WaterBody = null
	for body: WaterBody in pools:
		if body.covers(OASIS.x, OASIS.z):
			oasis = body
	var right: Vector3 = Walker.flat(world.camera.global_basis.x).normalized()
	var edge: Vector3 = OASIS + right * oasis.size.x * 0.5 if oasis != null else OASIS
	hero.global_position = ground.ground_at(edge) + Vector3.UP * 0.1
	await _frames(10)
	Input.action_press(&"move_left")
	var swam: bool = false
	for step: int in range(300):
		await _frames(1)
		swam = swam or hero.swimming
	Input.action_release(&"move_left")
	await _frames(10)
	var deepest: float = oasis.depth_at(OASIS.x, OASIS.z) if oasis != null else 0.0
	print("oasis: %.2f m deep in the middle, swam %s" % [deepest, swam])
	_expect(oasis != null and deepest > Walker.SWIM_FROM and swam and _shore_of(oasis) == null,
			"the oasis lets the party wade in and swim across its deep middle, walled nowhere")
	pass

# That the shore field the sea's waves come in along measures the distance from the waterline:
# far below zero at the tower, above zero out at sea, and crossing zero at the shore.
func _check_shore_field(world: Overworld, ground: Terrain) -> void:
	var built: int = Time.get_ticks_usec()
	var field: Image = ground.distance_field(world.sea.level, WaterBody.FIELD_CELL,
			WaterBody.FIELD_REACH)
	var took: float = float(Time.get_ticks_usec() - built) / 1000.0
	var corner: Vector2 = ground.extent().position
	var shore: Vector3 = _waterline(world, Vector3.RIGHT)
	var tower: float = _field_at(field, corner, Vector2.ZERO)
	var at_shore: float = _field_at(field, corner, Vector2(shore.x, shore.z))
	var out: float = _field_at(field, corner, Vector2(shore.x + 40.0, shore.z))
	print("shore field %d x %d in %.1f ms: %.1f m at the tower, %.1f at the shore, %.1f out" % [
			field.get_width(), field.get_height(), took, tower, at_shore, out])
	_expect(tower < -100.0 and absf(at_shore) < WaterBody.FIELD_CELL and out > 30.0,
			"the shore field measures from the waterline: %.1f, %.1f, %.1f m" % [tower, at_shore,
			out])
	_expect(took < 400.0, "and is worked out in a blink for a continent: %.1f ms" % took)
	var paint: ShaderMaterial = world.sea._paint
	_expect(paint.get_shader_parameter(&"shore_field") is Texture2D
			and (paint.get_shader_parameter(&"shore_grid") as Vector3).z > 0.0,
			"and the sea's waves are handed it")
	pass

# The shore field's value nearest a spot on the map.
func _field_at(field: Image, corner: Vector2, spot: Vector2) -> float:
	var cell: Vector2i = Vector2i(((spot - corner) / WaterBody.FIELD_CELL).round())
	return field.get_pixelv(cell.clamp(Vector2i.ZERO, field.get_size() - Vector2i.ONE)).r

# That every river runs downhill from its spring to the sea, holds its water inside its banks all
# the way, and can be waded across anywhere, deepest in its middle: the desert's and the forest's.
func _check_river(world: Overworld, ground: Terrain) -> void:
	var rivers: int = 0
	for body: WaterBody in world.waters():
		if body is River:
			rivers += 1
			_check_one_river(world, ground, body as River)
	_expect(rivers == 3, "three rivers run to the sea, one through the desert and two through "
			+ "the forest: %d" % rivers)
	pass

# That one river runs downhill, holds its water inside its banks, and can be waded across.
func _check_one_river(world: Overworld, ground: Terrain, river: River) -> void:
	_expect(river.course != null, "%s has a course" % river.name)
	if river.course == null:
		return
	var length: float = river.course.get_baked_length()
	var spilled: int = 0
	var wadeable: int = 0
	var deepest: float = 0.0
	var steps: int = 0
	var highest: float = -INF
	var downhill: bool = true
	var last: float = INF
	for step: int in range(2, floori(length / 4.0) - 2):
		var middle: Vector3 = river.course.sample_baked(float(step) * 4.0, true)
		var ahead: Vector3 = river.course.sample_baked(float(step) * 4.0 + 1.0, true) - middle
		var side: Vector3 = Vector3(-ahead.z, 0.0, ahead.x).normalized()
		var surface: float = river.surface_at(middle.x, middle.z)
		downhill = downhill and surface <= last + 0.01
		last = surface
		highest = maxf(highest, surface)
		for edge: float in [-1.0, 1.0]:
			var rim: Vector3 = middle + side * edge * (river.width * 0.5 - 0.25)
			if ground.height_at(rim.x, rim.z) < river.surface_at(rim.x, rim.z) \
					and world.sea.depth_at(rim.x, rim.z) <= 0.0:
				spilled += 1
				print("  spills at (%.0f, %.0f), %.0f m along, %.2f m over its bank" % [rim.x,
						rim.z, float(step) * 4.0, river.surface_at(rim.x, rim.z)
						- ground.height_at(rim.x, rim.z)])
		if world.sea.depth_at(middle.x, middle.z) > 0.0:
			continue
		steps += 1
		deepest = maxf(deepest, river.depth_at(middle.x, middle.z))
		wadeable += 1 if river.depth_at(middle.x, middle.z) < Walker.SWIM_FROM else 0
	print("%s %.0f m long, %.2f m at its spring, %.2f m at its deepest, %d spills" % [
			river.name, length, highest, deepest, spilled])
	_expect(downhill and highest > world.sea.level + 1.0,
			"it runs downhill all the way from above the sea to its mouth")
	_expect(spilled == 0, "its water stays inside its banks: %d spills" % spilled)
	_expect(wadeable == steps and deepest > 1.1 and _shore_of(river) == null,
			"it can be waded across all the way, head and shoulders deep in its middle: %.2f m"
			% deepest)
	var halfway: Vector3 = river.course.sample_baked(length * 0.5, true)
	_expect(not river.is_dry(halfway, 0.0, BattleSite.COURT_SIZE, BattleSite.SHORE_MARGIN)
			and river.is_dry(Vector3.ZERO, 0.0, BattleSite.COURT_SIZE, BattleSite.SHORE_MARGIN),
			"no fight is staged across it, and the tower stands clear of it")
	pass

# That every body is one the water ripples round, and that a wader's limbs press the water as
# they move through it, not the body standing still. The rings themselves need a rendering
# device, which a headless run has not.
func _check_ripples(world: Overworld, hero: PlayerBody) -> void:
	var bodies: Array[Node] = get_tree().get_nodes_in_group(Avatar.GROUP)
	var party: int = 0
	for one: Node in bodies:
		party += 1 if one.get_parent() is Walker else 0
	_expect(bodies.has(hero.body) and party >= world.followers.walkers().size() + 1,
			"the party's bodies are among those the water ripples round: %d of %d" % [
			party, bodies.size()])
	var ripples: WaterRipples = world.ripples
	var shallow: Vector3 = OASIS
	for step: int in range(80):
		if ripples.depth_at(Vector2(shallow.x, shallow.z)) < 0.3:
			break
		shallow += Vector3.LEFT * 0.5
	var stood: Vector3 = hero.global_position
	var cell: float = WaterRipples.SPAN / float(WaterRipples.CELLS)
	ripples.set(&"_corner", Vector2i((Vector2(shallow.x, shallow.z) / cell).round())
			- Vector2i.ONE * (WaterRipples.CELLS >> 1))
	hero.global_position = world.terrain.ground_at(shallow)
	await _frames(30)
	ripples.call(&"_gather_stamps", cell)
	await _frames(1)
	var standing: float = _press_near(ripples.call(&"_gather_stamps", cell), hero, ripples, cell)
	Input.action_press(&"move_right")
	await _frames(20)
	var walking: float = _press_near(ripples.call(&"_gather_stamps", cell), hero, ripples, cell)
	Input.action_release(&"move_right")
	hero.global_position = world.terrain.ground_at(shallow + Vector3.RIGHT * 40.0)
	await _frames(10)
	ripples.call(&"_gather_stamps", cell)
	await _frames(1)
	var dry: float = _press_near(ripples.call(&"_gather_stamps", cell), hero, ripples, cell)
	hero.global_position = stood
	print("presses round the leader: walking %.4f, standing %.4f, on land %.4f" % [walking,
			standing, dry])
	_expect(walking > standing * 2.0 and walking > 0.0 and dry == 0.0,
			"a wader's limbs press the water as they move, far more walking than standing, "
			+ "and nothing on land")
	pass

# That the sea's waves crash on whoever stands in its surf, once a wave, and never on dry sand;
# that the wave the script times them by is one the water draws, running through its cycle; and
# that wading sounds like water.
func _check_surf(world: Overworld, hero: PlayerBody) -> void:
	var way: Vector3 = Vector3.RIGHT
	var shore: Vector3 = _waterline(world, way)
	var surf: Surf = world.get_node("Surf") as Surf
	var crashes: Array[Vector3] = []
	var heard: Callable = func(at: Vector3, _force: float) -> void: crashes.append(at)
	surf.crashed.connect(heard)
	var stood: Vector3 = hero.global_position
	var wet: Vector3 = world.terrain.ground_at(shore + way * 7.0)
	hero.global_position = wet
	await _frames(20)
	var depth: float = world.sea.depth_at(wet.x, wet.z)
	_expect(hero.footing() == &"water", "wading %.2f m deep sounds like water: %s" % [depth,
			hero.footing()])
	var first: float = world.sea.wave_at(wet.x, wet.z).x
	await _frames(30)
	var later: float = world.sea.wave_at(wet.x, wet.z).x
	_expect(absf(later - first) > 0.01, "the waves run through their cycle: %.2f then %.2f"
			% [first, later])
	var cycle: int = roundi(world.sea.wave_period * 60.0 * 1.6)
	crashes.clear()
	hero.global_position = wet
	await _frames(cycle)
	var on_leader: int = _near(crashes, hero.global_position)
	var dry: Vector3 = world.terrain.ground_at(shore - way * 12.0)
	hero.global_position = dry
	crashes.clear()
	await _frames(cycle)
	var on_sand: int = _near(crashes, dry)
	surf.crashed.disconnect(heard)
	hero.global_position = stood
	print("surf: %d crashes on the leader in the surf, %d on dry sand, over %d frames" % [
			on_leader, on_sand, cycle])
	_expect(on_leader >= 1 and on_leader <= 2 and on_sand == 0,
			"a wave crashes on the leader in the surf about once a wave, never on dry sand")
	await _check_rock_surf(world, surf, shore, way, cycle)
	pass

# That the surf finds rock wherever the ground rises steeply out of the sea and crashes the waves
# on it, and finds none on a gentle beach. The desert's coast is all beach, so a cliff is cut into
# the heights at the waterline there for the check, and taken out again after; the forest's white
# cliffs have rock of their own.
func _check_rock_surf(world: Overworld, surf: Surf, shore: Vector3, way: Vector3,
		cycle: int) -> void:
	var ground: Terrain = world.terrain
	var beach: int = 0
	for rock: Vector3 in surf.rocks:
		if Walker.flat(rock - shore).length() < 10.0:
			beach += 1
	var cliffs: int = surf.rocks.size()
	var kept: PackedFloat32Array = ground.get(&"_heights") as PackedFloat32Array
	var cut: PackedFloat32Array = kept.duplicate()
	var corner: Vector2 = ground.get(&"_corner") as Vector2
	var foot: float = ground.height_at(shore.x, shore.z)
	var along: Vector3 = Vector3(-way.z, 0.0, way.x)
	var window: Vector2i = Vector2i(((Vector2(shore.x, shore.z) - ground.extent().position)
			/ ground.pixel_size).round())
	for row: int in range(maxi(window.y - 40, 0), mini(window.y + 40, ground.rows)):
		for column: int in range(maxi(window.x - 40, 0), mini(window.x + 40, ground.columns)):
			var spot: Vector3 = Vector3(corner.x + float(column) * ground.pixel_size, 0.0,
					corner.y + float(row) * ground.pixel_size) + Vector3(ground.global_position.x,
					0.0, ground.global_position.z)
			var inland: float = (shore - spot).dot(way)
			var aside: float = absf((spot - shore).dot(along))
			if inland > 0.0 and inland < 6.0 and aside < 8.0:
				cut[row * ground.columns + column] = maxf(kept[row * ground.columns + column],
						foot - ground.global_position.y + inland * 1.5)
	ground.set(&"_heights", cut)
	ground.call(&"_take_snapshot")
	surf.find_rocks()
	var at_cliff: int = 0
	for rock: Vector3 in surf.rocks:
		if Walker.flat(rock - shore).length() < 10.0:
			at_cliff += 1
	var hero: PlayerBody = world.player
	var stood: Vector3 = hero.global_position
	hero.global_position = ground.ground_at(shore - way * 12.0)
	var crashes: Array[Vector3] = []
	var heard: Callable = func(at: Vector3, _force: float) -> void: crashes.append(at)
	surf.crashed.connect(heard)
	await _frames(cycle)
	surf.crashed.disconnect(heard)
	var on_rock: int = 0
	for one: Vector3 in crashes:
		if Walker.flat(one - shore).length() < 10.0:
			on_rock += 1
	ground.set(&"_heights", kept)
	ground.call(&"_take_snapshot")
	surf.find_rocks()
	hero.global_position = stood
	await _frames(10)
	print("rock surf: %d on the beach, %d at the cut cliff, %d crashes there, %d along the cliffs"
			% [beach, at_cliff, on_rock, cliffs])
	_expect(beach == 0 and at_cliff > 0 and surf.rocks.size() == cliffs and cliffs > 20,
			"rock is found where the ground rises steeply out of the sea, along the forest's "
			+ "cliffs and at a cut one, and not on a beach")
	_expect(on_rock > 0, "and the waves crash on it: %d crashes" % on_rock)
	pass

# How many of a list of spots lie within a metre of a point, on the map.
func _near(spots: Array[Vector3], point: Vector3) -> int:
	var count: int = 0
	for one: Vector3 in spots:
		if Walker.flat(one - point).length() < 1.0:
			count += 1
	return count

# How hard the water is pressed within a metre and a half of a walker, among a step's stamps,
# summed; 0 with none there.
func _press_near(stamps: PackedFloat32Array, walker: Walker, ripples: WaterRipples,
		cell: float) -> float:
	var local: Vector2 = Vector2(walker.global_position.x, walker.global_position.z) / cell \
			- Vector2(ripples.get(&"_corner") as Vector2i)
	var total: float = 0.0
	for index: int in range(0, stamps.size(), 4):
		if Vector2(stamps[index], stamps[index + 1]).distance_to(local) < 1.5 / cell:
			total += absf(stamps[index + 3])
	return total

# That the plants grow where they belong: grass by the water on fertile, dry ground, weed on the
# river's bed and in the pools, seagrass on the sea's shelf, each standing on the ground under it,
# thousands of each, and every kind in its own water or out of all water.
func _check_grass(world: Overworld, ground: Terrain) -> void:
	var plants: Vegetation = world.get_node("Vegetation") as Vegetation
	var map: Image = ground.ground_map.get_image()
	var corner: Vector2 = ground.extent().position
	var astray: PackedStringArray = []
	for kind: StringName in plants.roots:
		var roots: PackedVector3Array = plants.roots[kind]
		for index: int in range(0, roots.size(), 11):
			var spot: Vector3 = roots[index]
			var pixel: Vector2i = Vector2i(((Vector2(spot.x, spot.z) - corner)
					/ ground.pixel_size).round())
			var laid: Color = map.get_pixel(pixel.x, pixel.y)
			var wet: float = WaterBody.deepest_at(get_tree(), spot.x, spot.z).y
			var sea: float = world.sea.depth_at(spot.x, spot.z)
			var off: float = absf(spot.y - ground.height_at(spot.x, spot.z))
			var fits: bool = off < 0.05
			match kind:
				&"RiverWeed":
					fits = fits and laid.g > 0.5 and wet > 0.1
				&"Seagrass":
					fits = fits and sea > 0.3
			if not fits:
				astray.append("%s (%.0f, %.0f) %.2f %.2f" % [kind, spot.x, spot.z, wet, off])
	print("plants: %s" % plants.kinds)
	_expect(plants.kinds.get(&"RiverWeed", 0) > 500 and plants.kinds.get(&"Seagrass", 0) > 5000
			and astray.is_empty(), "weed on the beds and seagrass on the shelf, each where it "
			+ "belongs: %s %s" % [plants.kinds, astray.slice(0, 3)])
	pass

# That the only grass on the island is the Tower's, grown from its mask on bare sand (no soil
# under it), never on rock or in the water, drawn round the camera; and that nowhere else grows
# any.
func _check_grass_field(world: Overworld, ground: Terrain) -> void:
	var field: GrassField = world.get_node("GrassField") as GrassField
	var growth: BranchingGrowth = world.get_node("Growth") as BranchingGrowth
	var map: Image = ground.ground_map.get_image()
	map.decompress()
	var corner: Vector2 = ground.extent().position
	var growing: int = 0
	var elsewhere: int = 0
	var astray: PackedStringArray = []
	for z: int in range(-240, 240, 2):
		for x: int in range(-240, 240, 2):
			var spot: Vector2 = Vector2(x, z)
			var inside: bool = growth.area.has_point(spot)
			if not inside and (x % 6 != 0 or z % 6 != 0):
				continue
			if field.richness_at(spot.x, spot.y) <= 0.0:
				continue
			if not inside:
				elsewhere += 1
				continue
			growing += 1
			var pixel: Vector2i = Vector2i(((spot - corner) / ground.pixel_size).round())
			var laid: Color = map.get_pixel(pixel.x, pixel.y)
			var wet: float = WaterBody.deepest_at(get_tree(), spot.x, spot.y).y
			if laid.r > GrassField.ROCK_FROM or wet > 0.05 or laid.b > 0.05:
				astray.append("(%d, %d) %.2f %.2f %.2f" % [x, z, laid.r, laid.b, wet])
	print("grass field: %d tiles, %d spots growing, %d elsewhere, drawn %s" % [field.tiles,
			growing, elsewhere, field.drawn])
	_expect(field.tiles > 200 and growing > 100 and elsewhere == 0 and astray.is_empty()
			and field.drawn.x > 0, "the Tower's grass alone grows, on bare sand, never on rock "
			+ "or in the water, drawn round the camera: %d tiles %s" % [field.tiles,
			astray.slice(0, 3)])
	var close_points: int = field._close.mesh.surface_get_array_len(0)
	var near_points: int = field._near.mesh.surface_get_array_len(0)
	var blades: int = roundi(field.grass.density * float(field.grass.blades) * GrassField.TILE
			* GrassField.TILE * field.density)
	_expect(close_points == blades * 5 and absi(near_points - roundi(float(blades) * 1.5)) <= 3
			and field.drawn.x > 0 and field.drawn.y > 0,
			"the close ring draws every blade curved, the near ring every other one straight, "
			+ "each tip one point: %d and %d points for %d blades" % [close_points, near_points,
			blades])
	pass

# That the grass spreads out from the Tower along its channels, curling round it, broken here and
# there where the sand has drifted over it.
func _check_growth(world: Overworld) -> void:
	var growth: BranchingGrowth = world.get_node("Growth") as BranchingGrowth
	var field: GrassField = world.get_node("GrassField") as GrassField
	var along: int = 0
	var growing: int = 0
	for index: int in range(0, growth.pattern.ends.size(), 3):
		var piece: Vector4 = growth.pattern.ends[index]
		if growth.pattern.lives[index].x < 0.7:
			continue
		along += 1
		if field.richness_at((piece.x + piece.z) * 0.5, (piece.y + piece.w) * 0.5) > 0.05:
			growing += 1
	print("growth: %d pieces, grass on %d of %d sampled" % [growth.pattern.ends.size(), growing,
			along])
	_expect(growth.pattern.ends.size() > 200 and along > 20 and growing >= along * 0.35
			and growing <= along * 0.95, "grass spreads out from the Tower along its channels, "
			+ "half buried by sand: on %d of %d" % [growing, along])
	pass

# That the ground can be painted: a dab raises its layer round the spot it is laid on and nowhere
# else and erasing lowers it again, a ray from the eye finds the ground under it, and the meadow,
# bare on the island as it is, grows grass where life is painted on thick and only there.
func _check_painting(world: Overworld, ground: Terrain) -> void:
	var map: Image = ground.ground_map.get_image().duplicate() as Image
	map.decompress()
	map.clear_mipmaps()
	map.convert(Image.FORMAT_RGBA8)
	var spot: Vector3 = ground.ground_at(Vector3(40.0, 0.0, 40.0))
	var brush: GroundBrush = GroundBrush.new()
	brush.layer = 2
	brush.radius = 6.0
	brush.strength = 1.0
	var touched: Rect2i = brush.dab(map, ground, spot)
	var middle: Vector2i = Vector2i(((Vector2(spot.x, spot.z) - ground.extent().position)
			/ ground.pixel_size).round())
	var raised: float = map.get_pixelv(middle).b
	var outside: float = map.get_pixelv(middle + Vector2i(40, 0)).b
	brush.erasing = true
	brush.dab(map, ground, spot)
	var erased: float = map.get_pixelv(middle).b
	_expect(touched.has_area() and raised > 0.9 and outside < 0.05 and erased < 0.05,
			"a dab raises its layer round its spot and nowhere else, and erasing lowers it: "
			+ "%.2f %.2f %.2f" % [raised, outside, erased])
	var eye: Vector3 = spot + Vector3(-20.0, 30.0, -20.0)
	var hit: Vector3 = ground.ground_hit(eye, (spot - eye).normalized(), 200.0)
	_expect(hit.is_finite() and hit.distance_to(spot) < 0.3,
			"a ray from the eye meets the ground where it should: %s" % [hit])
	var meadow: GrassField = world.get_node("Meadow") as GrassField
	var laid: int = meadow.tiles
	var bare: float = 0.0
	for z: int in range(-200, 200, 4):
		for x: int in range(-200, 200, 4):
			bare = maxf(bare, meadow.richness_at(float(x), float(z)))
	brush.erasing = false
	for step: int in range(3):
		brush.dab(map, ground, spot)
	meadow.refresh(map, ImageTexture.create_from_image(map))
	var grown: float = meadow.richness_at(spot.x, spot.z)
	var original: Image = ground.ground_map.get_image()
	original.decompress()
	meadow.refresh(original, ground.ground_map)
	var valley: float = meadow.richness_at(BASIN.x + 12.0, BASIN.z)
	_expect(bare == 0.0 and grown == 0.0 and valley > 0.5 and meadow.tiles == laid,
			("the land's green grass never grows in the desert, painted or not (its only grass is "
			+ "the Tower's blue), and covers the mountains' valleys: %.2f %.2f %.2f, %d tiles again")
			% [bare, grown, valley, meadow.tiles])
	pass

# That the only soil in the white desert is its river's, its bed and its banks (the river's own
# strip, give or take a few metres where its course rounds a bend); the mountains and the forest
# have soil of their own.
func _check_soil(world: Overworld, ground: Terrain) -> void:
	var map: Image = ground.ground_image()
	var bytes: PackedByteArray = map.get_data()
	var corner: Vector2 = ground.extent().position
	var river: River = world.inland.get_node("River") as River
	var soil: int = 0
	var astray: PackedStringArray = []
	for row: int in range(0, map.get_height(), 6):
		for column: int in range(0, map.get_width(), 6):
			var at: int = (row * map.get_width() + column) * 4
			if bytes[at + 2] <= 13 or bytes[at + 3] < 250:
				continue
			soil += 1
			var spot: Vector2 = corner + Vector2(column, row) * ground.pixel_size
			var by_river: bool = false
			for way: Vector2 in [Vector2.ZERO, Vector2(4.0, 0.0), Vector2(-4.0, 0.0),
					Vector2(0.0, 4.0), Vector2(0.0, -4.0)]:
				by_river = by_river or river.covers(spot.x + way.x, spot.y + way.y)
			if not by_river:
				astray.append("(%.0f, %.0f)" % [spot.x, spot.y])
	_expect(soil > 100 and astray.is_empty(),
			"soil in the desert only in its river's bed and on its banks: %d spots %s" % [soil,
			astray.slice(0, 3)])
	pass

# That whoever walks through the grass pushes it aside with their feet, knees and hips, and that
# nobody far off does.
func _check_bend(world: Overworld, hero: PlayerBody) -> void:
	var bend: GrassBend = world.get_node("GrassBend") as GrassBend
	var cell: float = GrassBend.SPAN / float(GrassBend.CELLS)
	bend.set(&"_corner", Vector2i((Vector2(hero.global_position.x, hero.global_position.z)
			/ cell).round()) - Vector2i.ONE * (GrassBend.CELLS >> 1))
	await _frames(2)
	var stamps: PackedFloat32Array = bend.call(&"_gather_stamps", cell)
	var round_leader: int = 0
	var local: Vector2 = Vector2(hero.global_position.x, hero.global_position.z) / cell \
			- Vector2(bend.get(&"_corner") as Vector2i)
	for index: int in range(0, stamps.size(), 4):
		if Vector2(stamps[index], stamps[index + 1]).distance_to(local) < 1.2 / cell:
			round_leader += 1
	_expect(round_leader >= GrassBend.REACHED.size(),
			"whoever walks through grass pushes it aside, feet, knees and hips: %d round the leader"
			% round_leader)
	pass

# That the rock formations stand as meshes where the layout says: every one of them solid on the
# World layer, its foot sunk into the ground, the forest's pale and the rest violet, and wearing
# the rock the ground's material was tuned to.
func _check_outcrops(world: Overworld, ground: Terrain) -> void:
	var outcrops: Outcrops = world.get_node("Outcrops") as Outcrops
	var floating: int = 0
	var pale_wrong: int = 0
	for index: int in range(outcrops.standing.size()):
		var body: StaticBody3D = outcrops.standing[index]
		var seen: MeshInstance3D = body.get_child(1) as MeshInstance3D
		var box: AABB = seen.get_aabb()
		var foot: float = (body.global_transform * seen.transform * box).position.y
		var spot: Vector4 = outcrops.layout.spots[index]
		if foot > ground.height_at(spot.x, spot.y) + 0.05:
			floating += 1
		var pale: float = (seen.material_override as ShaderMaterial).get_shader_parameter(&"pale")
		if (pale > 0.5) != (ground.region_at(spot.x, spot.y) < 0.25) \
				and outcrops.layout.shapes[index].z != pale:
			pale_wrong += 1
	var solid: int = 0
	var hollow: int = 0
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	for body: StaticBody3D in outcrops.standing:
		solid += 1 if body.collision_layer == PhysicsLayers.WORLD else 0
		var seen: MeshInstance3D = body.get_child(1) as MeshInstance3D
		var inside: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
		inside.position = body.global_transform * (seen.transform * seen.mesh.get_aabb()
				.get_center())
		inside.collision_mask = PhysicsLayers.WORLD
		hollow += 1 if space.intersect_point(inside, 1).is_empty() else 0
	_expect(hollow == 0, "and every rock mesh is solid inside, so nobody walks into one: %d hollow"
			% hollow)
	print("outcrops: %d standing of %d laid, %d floating" % [outcrops.standing.size(),
			outcrops.layout.count(), floating])
	_expect(outcrops.standing.size() == outcrops.layout.count() and outcrops.standing.size() > 60
			and solid == outcrops.standing.size() and floating == 0 and pale_wrong == 0,
			"the rock formations stand as meshes where the layout says, solid, sunk into the "
			+ "ground, pale in the forest and violet elsewhere")
	var cut_short: int = 0
	for body: StaticBody3D in outcrops.standing:
		for child: Node in body.get_children():
			var drawn: GeometryInstance3D = child as GeometryInstance3D
			cut_short += 1 if drawn != null and drawn.visibility_range_end > 0.0 else 0
	_expect(cut_short == 0, "and every rock is drawn however far, its LODs thinning it: %d cut"
			% cut_short)
	var tuned: Color = Color(0.3, 0.2, 0.1)
	var kept: Variant = ground.paint.get_shader_parameter(&"rock_tint")
	ground.paint.set_shader_parameter(&"rock_tint", tuned)
	var stone: ShaderMaterial = Outcrops.stone_paint(ground.paint, 0.8)
	ground.paint.set_shader_parameter(&"rock_tint", kept)
	_expect(stone.get_shader_parameter(&"rock_tint") == tuned,
			"a rock mesh wears the rock the ground's material was tuned to")
	pass

# That the scatter lays itself round the leader and only there: nothing but boulders in the white
# desert, the forest's trees, maquis, weeds, roots and fallen wood in the forest alone, boulders
# where rock is near, every instance standing on the ground and none in the water, the trunks and
# big boulders solid round the leader, and a battle's stage folding them away.
func _check_scatter(world: Overworld, ground: Terrain, hero: PlayerBody) -> void:
	var scatter: Scatter = world.scatter
	var stood: Vector3 = hero.global_position
	hero.global_position = ground.ground_at(Vector3.ZERO + Vector3(0.0, 0.0, 45.0))
	scatter.follow(hero)
	var desert: int = scatter.placed() - scatter.spots_of("Boulder").size()
	hero.global_position = ground.ground_at(FOREST)
	var laid: int = Time.get_ticks_usec()
	scatter.follow(hero)
	var took: float = float(Time.get_ticks_usec() - laid) / 1000.0
	await _frames(2)
	var counts: Dictionary[String, int] = {}
	var astray: PackedStringArray = []
	for kind: ScatterKind in scatter.kinds:
		var spots: PackedVector3Array = scatter.spots_of(kind.display_name)
		counts[kind.display_name] = spots.size()
		for index: int in range(0, spots.size(), 7):
			var spot: Vector3 = spots[index]
			var region: float = ground.region_at(spot.x, spot.z)
			var wet: float = WaterBody.deepest_at(get_tree(), spot.x, spot.z).y
			if region < kind.regions.x - kind.region_ease \
					or region > kind.regions.y + kind.region_ease or wet > 0.3:
				astray.append("%s (%.0f, %.0f) %.2f %.2f" % [kind.display_name, spot.x, spot.z,
						region, wet])
	var solid: int = 0
	for body: StaticBody3D in scatter.solids:
		solid += 1 if body.collision_layer == PhysicsLayers.BARRIERS else 0
	print("scatter round the forest in %.0f ms: %s, %d solid, %d in the desert" % [took, counts,
			solid, desert])
	_expect(desert == 0, "nothing but boulders is strewn over the white desert: %d" % desert)
	_expect(counts.get("Stone Pine", 0) + counts.get("Holm Oak", 0) + counts.get("Olive", 0) > 50
			and counts.get("Rosemary", 0) > 200 and counts.get("Maquis", 0) > 20
			and counts.get("Pine Roots", 0) + counts.get("Oak Roots", 0) > 10
			and astray.is_empty(), "the forest grows its trees, maquis, rosemary and roots, each "
			+ "in its own region and out of the water: %s" % [astray.slice(0, 3)])
	_expect(solid > 10, "the trunks round the leader are solid, on their own layer: %d" % solid)
	_expect(took < 900.0, "and everything round the leader is laid at once in under a second: "
			+ "%.0f ms" % took)
	_check_cell_threads(scatter, ground)
	_check_distant_trees(scatter, hero)
	await _check_streaming(scatter, ground, hero)
	hero.global_position = ground.ground_at(BASIN)
	scatter.follow(hero)
	await _frames(2)
	var boulders: PackedVector3Array = scatter.spots_of("White Boulder")
	var far: int = 0
	for spot: Vector3 in scatter.spots_of("Boulder"):
		if ground.region_at(spot.x, spot.z) < 0.8:
			far += 1
	_expect(boulders.size() > 20 and far == 0,
			"white boulders lie round the mountains' rock, and the desert's violet ones only in "
			+ "the desert: %d, %d astray" % [boulders.size(), far])
	hero.global_position = stood
	scatter.follow(hero)
	pass

# That a cell of the forest worked out on a worker thread stands exactly as one worked out on the
# main thread, instance for instance and row for row.
func _check_cell_threads(scatter: Scatter, ground: Terrain) -> void:
	var index: int = -1
	for kind: int in range(scatter.kinds.size()):
		if scatter.kinds[kind].display_name == "Rosemary":
			index = kind
	var size: float = ScatterPlacer.cell_of(scatter.kinds[index])
	var key: Vector3i = Vector3i(floori(FOREST.x / size), floori(FOREST.z / size), index)
	var here: ScatterCell = ScatterCell.of(key)
	scatter.placer().lay_out(here)
	var there: ScatterCell = ScatterCell.of(key)
	var task: int = WorkerThreadPool.add_task(scatter.placer().lay_out.bind(there))
	WorkerThreadPool.wait_for_task_completion(task)
	_expect(not here.records.is_empty() and here.records == there.records
			and here.buffers == there.buffers and here.solid_spots == there.solid_spots
			and ground.snapshot() != null,
			"a cell of rosemary laid on a worker thread stands as it does on the main thread: "
			+ "%d and %d numbers" % [here.records.size(), there.records.size()])
	pass

# That the trees of the whole map are planted from afar on the worker threads: the four kinds of
# tree and nothing else, each standing just where its near self does, out to the far end of the
# map, drawn as plain stand-ins (leaves and bark told apart by their colour) that cast no shadow,
# fading in over the band the near ones fade out over.
func _check_distant_trees(scatter: Scatter, hero: PlayerBody) -> void:
	var distant: DistantTrees = scatter.distant
	distant.finish()
	var trees: PackedStringArray = ["Stone Pine", "Cypress", "Holm Oak", "Olive"]
	var wrong: PackedStringArray = []
	var furthest: float = 0.0
	var at: Vector2 = Vector2(hero.global_position.x, hero.global_position.z)
	for kind: ScatterKind in scatter.kinds:
		var spots: PackedVector2Array = distant.spots_of(kind.display_name)
		if spots.is_empty() == trees.has(kind.display_name):
			wrong.append(kind.display_name)
		for spot: Vector2 in spots:
			furthest = maxf(furthest, spot.distance_to(at))
	var standing: Dictionary[Vector2i, bool] = {}
	for spot: Vector2 in distant.spots_of("Holm Oak"):
		standing[Vector2i((spot * 10.0).round())] = true
	var near: PackedVector3Array = scatter.spots_of("Holm Oak")
	var missing: int = 0
	for spot: Vector3 in near:
		missing += 0 if standing.has(Vector2i((Vector2(spot.x, spot.z) * 10.0).round())) else 1
	var bands: int = 0
	var shadowless: bool = true
	var painted: bool = true
	for index: int in range(scatter.kinds.size()):
		var paint: ShaderMaterial = distant.paint_of(index)
		if paint == null:
			continue
		var reach: float = scatter.kinds[index].reach * Settings.draw_reach()
		var band: Vector2 = paint.get_shader_parameter(&"shown_reach")
		bands += 1 if band.is_equal_approx(Vector2(reach * (1.0 - Scatter.FADE_SHARE), reach)) \
				else 0
	for child: Node in distant.get_children():
		var shown: MultiMeshInstance3D = child as MultiMeshInstance3D
		shadowless = shadowless and shown.cast_shadow \
				== GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var colours: PackedColorArray = shown.multimesh.mesh.surface_get_arrays(0)[
				Mesh.ARRAY_COLOR]
		painted = painted and colours.has(Color.WHITE) and colours.has(Color.BLACK)
	print("distant trees: %d planted in %d draws, the furthest %.0f m off" % [distant.planted(),
			distant.get_child_count(), furthest])
	_expect(not distant.pending() and distant.planted() > 3000 and wrong.is_empty()
			and furthest > 600.0, "the trees of the whole map are planted to be seen from afar, "
			+ "the trees alone: %s" % [wrong])
	_expect(near.size() > 20 and missing == 0, "every tree near the leader has its far self "
			+ "standing just where it does: %d of %d missing" % [missing, near.size()])
	_expect(bands == trees.size() and distant.get_child_count() > 0 and shadowless and painted,
			"each fades in where its near self fades out, as a plain stand-in casting no shadow, "
			+ "its leaves and bark told apart: %d bands" % bands)
	pass

# That walking on streams the cells ahead on the worker threads until nothing is left waiting,
# the same cells laying everything at once would lay, each fading in from nothing to whole; that
# every kind dithers away over the last fifth of its reach round the leader; and that only the
# cells within that reach (and a planning step) are drawn, the ones laid ahead lying hidden.
func _check_streaming(scatter: Scatter, ground: Terrain, hero: PlayerBody) -> void:
	hero.global_position = ground.ground_at(FOREST + Vector3(56.0, 0.0, 0.0))
	var until: int = Time.get_ticks_msec() + 10000
	var frames: int = 0
	await _frames(2)
	while scatter.waiting() > 0 and Time.get_ticks_msec() < until:
		await get_tree().process_frame
		frames += 1
	var streamed: int = scatter.placed()
	scatter.follow(hero)
	var wait: float = Scatter.APPEAR_SECONDS + 0.5
	await get_tree().create_timer(wait).timeout
	var faded: int = 0
	var fading: int = 0
	var drawn: int = 0
	var hidden: int = 0
	var reach_kept: bool = true
	var here: Vector2 = Vector2(hero.global_position.x, hero.global_position.z)
	var cells: Dictionary = scatter.get(&"_cells") as Dictionary
	for key: Vector3i in cells:
		var kind: ScatterKind = scatter.kinds[key.z]
		var size: float = ScatterPlacer.cell_of(kind)
		var low: Vector2 = Vector2(float(key.x), float(key.y)) * size
		var gap: float = here.distance_to(here.clamp(low, low + Vector2.ONE * size))
		var reach: float = kind.reach * Settings.draw_reach()
		for part: Node in cells[key]:
			var shown: MultiMeshInstance3D = part as MultiMeshInstance3D
			var share: Variant = shown.get_instance_shader_parameter(&"shown_share")
			if share != null:
				faded += 1
				fading += 1 if float(share) < 1.0 else 0
			drawn += 1 if shown.visible else 0
			hidden += 0 if shown.visible else 1
			reach_kept = reach_kept and shown.visible == (gap <= reach + Scatter.RESELECT)
			var paint: ShaderMaterial = shown.multimesh.mesh.surface_get_material(0) \
					as ShaderMaterial
			if paint.shader != Scatter.PROXY:
				var shown_reach: Vector2 = paint.get_shader_parameter(&"shown_reach")
				reach_kept = reach_kept and is_equal_approx(shown_reach.y, reach) \
						and is_equal_approx(shown_reach.x, reach * (1.0 - Scatter.FADE_SHARE))
	print("streamed %d instances in %d frames; %d meshes faded in, %d still fading; %d drawn, "
			% [streamed, frames, faded, fading, drawn] + "%d laid ahead and hidden" % hidden)
	_expect(streamed > 0 and scatter.waiting() == 0 and scatter.placed() == streamed,
			"walking on, the cells ahead stream in on worker threads, the same ones laying all at "
			+ "once would lay: %d, then %d" % [streamed, scatter.placed()])
	_expect(faded > 0 and fading == 0, "each streamed cell fades in, and is whole after %.2f s: "
			% wait + "%d faded, %d still fading" % [faded, fading])
	_expect(reach_kept and drawn > 0 and hidden > 0, "every kind dithers away over the last "
			+ "fifth of its reach round the leader, and only the cells within it are drawn")
	pass

# That the ground map, the image of where rock and damp sand lie, reaches the sand's shader.
func _check_ground_map(ground: Terrain) -> void:
	var paint: ShaderMaterial = ground._paint
	_expect(ground.ground_map != null and paint.get_shader_parameter(&"ground_on") == true
			and paint.get_shader_parameter(&"ground_map") == ground.ground_map
			and ground.ground_map.get_width() == COLUMNS
			and ground.ground_map.get_height() == ROWS,
			"the ground map, one pixel to every height, tells the sand where the rock lies")
	pass

# That a foot coming down on a dune's slip face sets the sand sliding, and on the flat does not.
func _check_sand_slides(world: Overworld, ground: Terrain) -> void:
	var flat: Vector2 = Vector2.INF
	for z: int in range(roundi(ERG.z) - 120, roundi(ERG.z) + 120, 3):
		for x: int in range(roundi(ERG.x) - 120, roundi(ERG.x) + 120, 3):
			var laid: Color = ground.laid_at(float(x), float(z))
			if laid.a > 0.95 and laid.r < 0.1 and laid.g < 0.05 and not flat.is_finite() \
					and ground.slope_at(float(x), float(z)) < 3.0:
				flat = Vector2(float(x), float(z))
	var marks: SandMarks = world.sand_marks
	var slid: int = marks.slides
	var face: Vector3 = Vector3.INF
	for z: int in range(roundi(ERG.z) - 120, roundi(ERG.z) + 120, 2):
		for x: int in range(roundi(ERG.x) - 120, roundi(ERG.x) + 120, 2):
			if ground.slope_at(float(x), float(z)) > 30.0 \
					and ground.laid_at(float(x), float(z)).r < 0.1 and not face.is_finite():
				face = ground.ground_at(Vector3(float(x), 0.0, float(z)))
	if face.is_finite():
		marks.call(&"_slide", face)
	var on_face: int = marks.slides - slid
	if flat.is_finite():
		marks.call(&"_slide", ground.ground_at(Vector3(flat.x, 0.0, flat.y)))
	_expect(face.is_finite() and on_face == 1 and marks.slides == slid + 1,
			"a foot on a slip face sets the sand sliding, and on the flat does not")
	pass

# That each region sounds like itself: sand underfoot by the tower, stone on the mountains' trails
# and grass in the forest, and each region's own ambience playing once the party stands in it.
func _check_region_sounds(world: Overworld, ground: Terrain, hero: PlayerBody) -> void:
	var stood: Vector3 = hero.global_position
	var heard: Array[StringName] = []
	var beds: Array[StringName] = []
	for spot: Vector3 in [Vector3(0.0, 0.0, 45.0), BASIN, FOREST]:
		hero.global_position = ground.ground_at(spot)
		await _frames(3)
		heard.append(hero.footing())
		world.call(&"_play_region_bed", false)
		beds.append(world.get(&"_bed"))
	hero.global_position = stood
	await _frames(3)
	world.call(&"_play_region_bed", true)
	print("footfalls %s, ambience %s" % [heard, beds])
	_expect(heard == [&"sand", &"stone", &"grass"],
			"the sands sound like sand, the mountains' trails like stone, the forest like grass")
	_expect(beds == [&"sands", &"mountains", &"forest"] and AudioManager.beds.has(&"forest")
			and AudioManager.beds.has(&"mountains"), "and each region plays its own ambience")
	var sands: Color = ground.dust_at(0.0, 45.0)
	var woods: Color = ground.dust_at(FOREST.x, FOREST.z)
	_expect(sands.is_equal_approx(Color.WHITE) and woods.get_luminance() < 0.6
			and woods.g > woods.b, "a foot kicks up the ground's own colour: the sands' white, "
			+ "the forest floor's %s" % woods.to_html(false))
	pass

# That the ground map says which region every spot belongs to: the tower in the white desert, a
# basin of the mountains in the mountains, and the forest in the forest; and that the continent
# the heightmap covers is two kilometres a side.
func _check_regions(ground: Terrain) -> void:
	var home: float = ground.region_at(0.0, 0.0)
	var peaks: float = ground.region_at(BASIN.x, BASIN.z)
	var woods: float = ground.region_at(FOREST.x, FOREST.z)
	print("regions: tower %.2f, basin %.2f, forest %.2f; the map %s" % [home, peaks, woods,
			ground.extent()])
	_expect(home > 0.95 and absf(peaks - 0.5) < 0.05 and woods < 0.05,
			"the tower stands in the white desert, the basin in the mountains and the woods in "
			+ "the forest: %.2f %.2f %.2f" % [home, peaks, woods])
	_expect(ground.extent().size.x >= 2000.0 and ground.laid_at(BASIN.x, BASIN.z).b > 0.1
			and ground.laid_at(BASIN.x, BASIN.z).r < 0.3,
			"the heightmap covers a continent two kilometres a side, and a basin on the "
			+ "mountains' trails is open ground")
	pass

# That the ground is drawn as a handful of patches around the eye, finer near it.
func _check_patches(ground: Terrain) -> void:
	var drawn: Vector2i = ground.drawn_patches()
	print("patches drawn %d, over %d levels of detail" % [drawn.x, drawn.y])
	_expect(drawn.x > 8 and drawn.x < 200 and drawn.y >= 4,
			"the ground is drawn in a few dozen patches of shrinking detail: %d over %d levels"
			% [drawn.x, drawn.y])
	pass

# That a camera the physics eases, looking down on the island the moment it takes over, finds
# every quarter of the island drawn: the patches follow where it draws from, not a stale frame.
func _check_high_camera(world: Overworld, ground: Terrain) -> void:
	await get_tree().process_frame
	var eye: Camera3D = Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 256.0
	eye.far = 400.0
	world.add_child(eye)
	eye.global_transform = Transform3D(Basis.from_euler(Vector3(-PI * 0.5, 0.7, 0.0)),
			Vector3(0.0, 200.0, 0.0))
	eye.make_current()
	for step: int in range(4):
		await get_tree().process_frame
	var seen: int = 0
	var shift: Vector2 = Vector2(ground.global_position.x, ground.global_position.z)
	for corner: Vector2 in [Vector2(-60.0, -60.0), Vector2(60.0, -60.0), Vector2(-60.0, 60.0),
			Vector2(60.0, 60.0)]:
		seen += 1 if ground._worth_drawing(corner - shift, 16.0) else 0
	_expect(eye.is_physics_interpolated_and_enabled() and seen == 4,
			"a camera the physics eases, set high over the island, has all of it drawn: %d of 4"
			% seen)
	world.camera.make_current()
	eye.queue_free()
	await _frames(2)
	pass

# That nowhere the party can walk, fall, wade or swim to is a fall they cannot climb back up: on a
# grid every 2 m from the Tower's door (WalkReach), no cell they reach drops to a neighbour too far
# down to walk or jump back up, onto land or into the sea, and none is a pit they cannot leave.
func _check_no_ledges(world: Overworld, ground: Terrain) -> void:
	var reach: WalkReach = WalkReach.survey(ground.samples(), ground.columns, ground.rows,
			ground.extent().position, ground.pixel_size, 4,
			world.sea.level - ground.global_position.y, DeepSeaGuard.DEPTH, Vector2(0.0, 32.0))
	print("walked: %d cells reached, %d ledges onto land, %d into the sea, %.0f m2 trapped %s"
			% [reach.reached, reach.ledges, reach.sea_ledges, reach.trapped_area(),
			reach.worst_ledges + reach.worst])
	_expect(reach.reached > 500000 and reach.ledges == 0 and reach.sea_ledges == 0
			and reach.traps == 0, "nowhere on the map is a fall the party cannot climb back up, "
			+ "nor a pit they cannot leave: %d ledges, %d over the sea, %.0f m2 trapped"
			% [reach.ledges, reach.sea_ledges, reach.trapped_area()])
	pass

# That the moon's shadows are baked over the whole map: the Tower's long shadow lies away from the
# moon and its far side is lit, the shaders are handed the image over the map's area, and only the
# near ground is drawn into the moon's shadow maps.
func _check_moon_shade(world: Overworld, ground: Terrain) -> void:
	var image: Image = ground.moon_shade.get_image() if ground.moon_shade != null else null
	var area: Vector4 = ground.moon_shade_area()
	var toward: Vector3 = (world.get_node("Night/Moon") as DirectionalLight3D).global_basis.z
	var away: Vector2 = -Vector2(toward.x, toward.z).normalized()
	var shadowed: float = _shade_at(image, area, world.tower.global_position, away * 100.0)
	var lit: float = _shade_at(image, area, world.tower.global_position, -away * 100.0)
	var extent: Rect2 = ground.extent()
	print("moon shade: %s over %s, %.2f behind the Tower, %.2f before it, %d of %d patches casting"
			% [image.get_size() if image != null else Vector2i.ZERO, area, shadowed, lit,
			ground.casting_patches(), ground.drawn_patches().x])
	_expect(image != null and shadowed < 0.2 and lit > 0.9
			and Rect2(area.x, area.y, area.z, area.w).grow(1.0).encloses(extent),
			"the moon's shadows are baked over the whole map, the Tower's lying away from the "
			+ "moon: %.2f behind it, %.2f before it" % [shadowed, lit])
	_expect(ground.casting_patches() > 0 and ground.casting_patches() < ground.drawn_patches().x,
			"and only the near ground is drawn into the moon's shadow maps: %d of %d"
			% [ground.casting_patches(), ground.drawn_patches().x])
	pass

# That the volcano stands with its lava: black ground over its cone and none off it (nor at the
# lava map's edge, where it would show as a seam), nothing growing on it, every lake flat at its
# level under the bank just past its shore all round, every flow lava down its glows, a light over
# each, nothing scattered on the lava, the place named for it, and the leader set back off the lava
# the moment they step on.
func _check_lava(world: Overworld, ground: Terrain, hero: PlayerBody) -> void:
	var lava: LavaField = world.lava
	var was: Vector3 = hero.global_position
	var image: Image = lava.image()
	var layout: LavaLayout = lava.layout
	_expect(image != null and layout != null and layout.lakes.size() == 3
			and layout.vents.size() == 3 and layout.glows.size() > 12,
			"the lava field has its map and layout: %d lakes, %d vents, %d glows, %d mouths"
			% [layout.lakes.size(), layout.vents.size(), layout.glows.size(),
			layout.mouths.size()] if layout != null else "the lava field has no layout")
	if image == null or layout == null:
		return
	var edge: float = 0.0
	for step: int in range(image.get_width()):
		for texel: Vector2i in [Vector2i(step, 0), Vector2i(step, image.get_height() - 1),
				Vector2i(0, step), Vector2i(image.get_width() - 1, step)]:
			edge = maxf(edge, image.get_pixelv(texel).b)
	var summit: float = lava.volcanic_at(SUMMIT.x, SUMMIT.z)
	var growing: float = ground.laid_at(SUMMIT.x + 90.0, SUMMIT.z).b
	print("volcano: %.2f volcanic at its top, %.2f at the plaza, %.2f at the lava map's edge, "
			% [summit, lava.volcanic_at(0.0, 0.0), edge] + "life %.2f on its flank, top %.1f m"
			% [growing, ground.height_at(SUMMIT.x + 75.0, SUMMIT.z)])
	_expect(summit > 0.95 and lava.volcanic_at(0.0, 0.0) == 0.0 and edge < 0.02
			and growing < 0.05,
			"the volcano's ground is black over its cone, nowhere else, and nothing grows on it")
	for lake: Vector4 in layout.lakes:
		var middle: float = ground.height_at(lake.x, lake.y)
		var rim: float = INF
		for step: int in range(72):
			var way: Vector2 = Vector2.from_angle(TAU * float(step) / 72.0)
			var shore: float = 0.0
			while shore < lake.z * 2.0 and lava.lava_at(lake.x + way.x * shore,
					lake.y + way.y * shore) > 0.05:
				shore += 0.5
			var bank: Vector2 = Vector2(lake.x, lake.y) + way * (shore + 2.0)
			rim = minf(rim, ground.height_at(bank.x, bank.y))
		print("lava lake at (%.0f, %.0f), %.0f m across: surface %.2f, middle %.2f, rim %.2f"
				% [lake.x, lake.y, lake.z * 2.0, lake.w, middle, rim])
		_expect(lava.lava_at(lake.x, lake.y) > 0.9 and absf(middle - lake.w) < 0.3
				and rim > lake.w + 0.3,
				"the lake at (%.0f, %.0f) is lava, flat at its level, under its banks"
				% [lake.x, lake.y])
	var dry: int = 0
	for glow: Vector4 in layout.glows:
		if lava.lava_at(glow.x, glow.z) < 0.5:
			dry += 1
	var lights: int = 0
	for child: Node in lava.get_children():
		if child is OmniLight3D:
			lights += 1
	_expect(dry == 0 and lights > layout.glows.size(),
			"every flow is lava down its glows (%d dry) and lit (%d lights)" % [dry, lights])
	var placed: int = 0
	var middle_lake: Vector4 = layout.lakes[1]
	for kind: ScatterKind in world.scatter.kinds:
		if world.scatter.placer().suits(kind, Vector2(middle_lake.x, middle_lake.y), false) > 0.0:
			placed += 1
	_expect(placed == 0, "nothing is scattered on the lava: %d kinds would stand there" % placed)
	var clear: Vector3 = Vector3(middle_lake.x + middle_lake.z * 1.25 + 6.0, 0.0, middle_lake.y)
	hero.global_position = ground.ground_at(clear) + Vector3.UP * 0.1
	hero.reset_physics_interpolation()
	await _frames(20)
	var named: String = world.place()
	hero.global_position = ground.ground_at(Vector3(middle_lake.x, 0.0, middle_lake.y)) \
			+ Vector3.UP * 0.1
	hero.reset_physics_interpolation()
	await _frames(20)
	var landed: Vector3 = hero.global_position
	print("burned: set back to %s, %.1f m from the clear spot, in %s" % [landed,
			Vector2(landed.x, landed.z).distance_to(Vector2(clear.x, clear.z)), named])
	_expect(lava.lava_at(landed.x, landed.z) < 0.05 and Vector2(landed.x, landed.z).distance_to(
			Vector2(clear.x, clear.z)) < 3.0 and named == "The Volcano",
			"a leader stepping onto the lava is set back where they stood clear of it")
	hero.global_position = was
	hero.reset_physics_interpolation()
	await _frames(20)
	pass

# How much moonlight the baked shade lets through at a spot off another.
func _shade_at(image: Image, area: Vector4, from: Vector3, off: Vector2) -> float:
	if image == null:
		return -1.0
	var spot: Vector2 = Vector2(from.x, from.z) + off
	var texel: Vector2i = Vector2i(((spot - Vector2(area.x, area.y)) / Vector2(area.z, area.w)
			* Vector2(image.get_size())).floor())
	return image.get_pixelv(texel).r

# That from the Tower the whole world can be seen: the camera draws past the far shore and the sea
# reaches past what it draws, and the haze of distance thickens over the map but never covers it.
func _check_view_distance(world: Overworld, ground: Terrain) -> void:
	var sky: WorldEnvironment = world.get_node("Night/Sky") as WorldEnvironment
	var haze: Environment = sky.environment
	var from: Vector2 = Vector2(world.tower.global_position.x, world.tower.global_position.z)
	var area: Rect2 = ground.extent()
	var furthest: float = 0.0
	for corner: Vector2 in [area.position, area.end, Vector2(area.position.x, area.end.y),
			Vector2(area.end.x, area.position.y)]:
		furthest = maxf(furthest, corner.distance_to(from))
	var thickest: float = pow(smoothstep(haze.fog_depth_begin, haze.fog_depth_end, furthest),
			haze.fog_depth_curve) * haze.fog_density
	var sea_at: Vector2 = Vector2(world.sea.global_position.x, world.sea.global_position.z)
	var sea_short: float = WaterBody.REACH - sea_at.distance_to(from) - world.camera.far
	print("view: %.0f m drawn, the far corner %.0f m off and %.0f%% hazed" % [world.camera.far,
			furthest, thickest * 100.0])
	_expect(world.camera.far > furthest * 4.0 and sea_short > 0.0,
			"the camera draws far past the map's furthest corner, and the sea past that: %.0f m"
			% sea_short)
	_expect(haze.fog_mode == Environment.FOG_MODE_DEPTH and thickest < 0.5
			and haze.fog_density < 1.0, "and the haze never covers what lies on the map: %.2f"
			% thickest)
	pass

# That everything the scene places stands on the sand under it.
func _check_props(world: Overworld, ground: Terrain) -> void:
	await _frames(20)
	var worst: float = 0.0
	var named: String = ""
	for child: Node in world.actors.get_children():
		var prop: Node3D = child as Node3D
		if prop == null or prop is FollowerGroup or prop is Walker and (prop as Walker).swimming:
			continue
		var gap: float = absf(prop.global_position.y
				- ground.height_at(prop.global_position.x, prop.global_position.z))
		if gap > worst:
			worst = gap
			named = prop.name
	_expect(worst < 0.1, "rocks, relics, packs and markers all stand on the sand: %.3f (%s)"
			% [worst, named])
	var afloat: float = 0.0
	var figures: int = 0
	for child: Node in world.actors.get_children():
		var group: EnemyGroup = child as EnemyGroup
		if group == null:
			continue
		for figure: Avatar in group.figures:
			figures += 1
			afloat = maxf(afloat, absf(figure.global_position.y - ground.height_at(
					figure.global_position.x, figure.global_position.z)))
	_expect(figures > 0 and afloat < 0.1,
			"and every foe of every pack stands on the sand too: %d, %.3f m off" % [figures,
			afloat])
	pass

# That the party walks over the dunes on the ground, and that a cliff turns them away.
func _check_walking(world: Overworld, ground: Terrain, hero: PlayerBody) -> void:
	var camera: WorldCamera = world.camera
	var ahead: Vector3 = Walker.flat(-camera.global_basis.z).normalized()
	var start: Vector3 = _hilly_walk(world, ground, ahead)
	var relief: float = _relief_along(ground, start, ahead)
	hero.global_position = start + Vector3.UP * 0.1
	await _frames(20)
	var low: float = 99.0
	var high: float = -99.0
	var drift: float = 0.0
	var grounded: int = 0
	Input.action_press(&"move_up")
	for step: int in range(150):
		await _frames(1)
		low = minf(low, hero.global_position.y)
		high = maxf(high, hero.global_position.y)
		drift = maxf(drift, absf(hero.global_position.y
				- ground.height_at(hero.global_position.x, hero.global_position.z)))
		grounded += 1 if hero.is_on_floor() else 0
	Input.action_release(&"move_up")
	await _frames(10)
	var travelled: float = Walker.flat(hero.global_position - start).length()
	print("dune walk from %s: %.1f m, %.2f to %.2f m high over %.2f m of relief, off the sand"
			% [start, travelled, low, high, relief] + " by %.3f at most, %d/150 grounded"
			% [drift, grounded])
	_expect(relief > 0.5, "the sands have dunes worth walking over: %.2f m" % relief)
	_expect(travelled > 12.0 and high - low > relief * 0.5,
			"walking crosses them, rising and falling: %.1f m over %.2f m of height" % [
			travelled, high - low])
	_expect(drift < 0.2 and grounded > 140,
			"and keeps its feet on the sand the whole way: %.3f m, %d frames" % [drift, grounded])
	_expect(hero.footing() == &"sand", "the dunes sound like sand underfoot")
	var toward: Vector3 = Walker.flat(-camera.global_basis.z).normalized()
	var layout: OutcropLayout = (world.get_node("Outcrops") as Outcrops).layout
	var rock: Vector3 = ground.ground_at(Vector3(layout.spots[0].x, 0.0, layout.spots[0].y))
	var radius: float = layout.shapes[0].x
	hero.global_position = ground.ground_at(rock - toward * (radius + 12.0)) + Vector3.UP * 0.1
	await _frames(10)
	Input.action_press(&"move_up")
	await _frames(300)
	Input.action_release(&"move_up")
	await _frames(10)
	var short: float = Walker.flat(hero.global_position - rock).length()
	var climbed: float = hero.global_position.y - ground.height_at(hero.global_position.x,
			hero.global_position.z)
	print("rock: stopped %.1f m from the middle of a formation %.1f m round, %.2f m up" % [short,
			radius, climbed])
	_expect(short > radius * 0.3 and climbed < 1.5,
			"a rock formation cannot be walked through or climbed: stopped %.1f m from its "
			% short + "middle, %.2f m off the ground" % climbed)
	var followers: Array[Follower] = world.followers.walkers()
	hero.global_position = ground.ground_at(Vector3(-26.0, 0.0, 44.0))
	await _frames(240)
	var loose: float = 0.0
	for one: Follower in followers:
		loose = maxf(loose, absf(one.global_position.y
				- ground.height_at(one.global_position.x, one.global_position.z)))
	_expect(loose < 0.2, "the followers walk the dunes on their feet too: %.3f m" % loose)
	pass

# The start of the walkable stretch of sands with the most rise and fall along a direction,
# clear of rocks and never steeper than a walker climbs comfortably.
func _hilly_walk(world: Overworld, ground: Terrain, ahead: Vector3) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var most: float = -1.0
	for x: float in [-60.0, -44.0, -28.0, 28.0, 44.0, 60.0]:
		for z: float in [-60.0, -44.0, -28.0, 28.0, 44.0, 60.0]:
			var from: Vector3 = ground.ground_at(Vector3(x, 0.0, z))
			if not _walkable(world, ground, from, ahead):
				continue
			var relief: float = _relief_along(ground, from, ahead)
			if relief > most:
				most = relief
				best = from
	return best

# How far the ground rises and falls over the next fifteen metres along a direction.
func _relief_along(ground: Terrain, from: Vector3, ahead: Vector3) -> float:
	var low: float = 99.0
	var high: float = -99.0
	for step: int in range(16):
		var spot: Vector3 = from + ahead * float(step)
		low = minf(low, ground.height_at(spot.x, spot.z))
		high = maxf(high, ground.height_at(spot.x, spot.z))
	return high - low

# Whether fifteen metres along a direction stay gentle, clear of every water and of rocks.
func _walkable(world: Overworld, ground: Terrain, from: Vector3, ahead: Vector3) -> bool:
	for step: int in range(16):
		var spot: Vector3 = from + ahead * float(step)
		var next: Vector3 = spot + ahead
		if absf(ground.height_at(next.x, next.z) - ground.height_at(spot.x, spot.z)) > 0.6:
			return false
		for body: WaterBody in world.waters():
			if body.depth_at(spot.x, spot.z) > -1.0:
				return false
		for child: Node in world.actors.get_children():
			var prop: Node3D = child as Node3D
			if prop is StaticBody3D and Walker.flat(prop.global_position - spot).length() < 5.0:
				return false
	return true

# That the stage search walks off rough ground onto gentler ground (or off wet or crowded ground
# onto any that is dry and clear), and all the way to gentle ground wherever some is near. The
# ground itself is never levelled for a fight.
func _check_stage_search(world: Overworld) -> void:
	var yaw: float = world.camera.yaw()
	_check_pack_spots(world)
	var gentle: int = 0
	var worse: int = 0
	var tried: int = 0
	for reach: float in [30.0, 36.0, 42.0, 48.0]:
		for turn: int in range(8):
			var way: Vector2 = Vector2.from_angle(TAU * float(turn) / 8.0)
			var near: Vector3 = BASIN + Vector3(way.x, 0.0, way.y) * reach
			var start: Vector3 = world.site.staged(near, yaw)
			var rough: float = world.site.roughness(start, yaw)
			if rough <= 1.0:
				continue
			var chosen: Vector3 = world.site.clearing(near, yaw)
			if Walker.flat(chosen - near).length() < 0.01:
				continue
			tried += 1
			var usable: bool = world.site.is_dry(start, yaw) \
					and world.site.blockers(start, yaw).is_empty()
			var landed: float = world.site.roughness(chosen, yaw)
			if (usable and landed >= rough) or not world.site.blockers(chosen, yaw).is_empty() \
					or not world.site.is_dry(chosen, yaw):
				worse += 1
			elif landed <= 1.0:
				gentle += 1
	_expect(tried > 0 and worse == 0 and gentle > 0,
			"a fight met on rough ground is staged on gentler, dry, clear ground nearby: "
			+ "%d tried, %d gentle, %d no better" % [tried, gentle, worse])
	var wet: Vector3 = _waterline(world, Vector3(0.7071, 0.0, 0.7071))
	var searched: int = Time.get_ticks_usec()
	var dry: Vector3 = world.site.clearing(wet, yaw)
	var took: float = float(Time.get_ticks_usec() - searched) / 1000.0
	searched = Time.get_ticks_usec()
	var tossed: Vector3 = world.site.clearing(ERG, yaw)
	print("stage search: %.1f ms off the water's edge, %.1f ms in the big dunes, %.2f rough" % [
			took, float(Time.get_ticks_usec() - searched) / 1000.0,
			world.site.roughness(tossed, yaw)])
	_expect(not world.sea.is_dry(wet, yaw, BattleSite.COURT_SIZE, BattleSite.SHORE_MARGIN)
			and world.sea.is_dry(dry, yaw, BattleSite.COURT_SIZE, BattleSite.SHORE_MARGIN),
			"a fight met at the water's edge is staged on dry sand: %.1f m inland" %
			Walker.flat(dry - wet).length())
	pass

# That every pack's home is where a battlefield fits whichever way the party comes at it: from
# each of eight directions, the bearing it would be staged on is dry, gentle and within an eighth
# of a turn of the way the party came. A pack met elsewhere on its rounds falls back on the
# search for the nearest clear ground.
func _check_pack_spots(world: Overworld) -> void:
	var hero: PlayerBody = world.player
	var stood: Vector3 = hero.global_position
	var poor: PackedStringArray = []
	var packs: int = 0
	for child: Node in world.actors.get_children():
		var group: EnemyGroup = child as EnemyGroup
		if group == null:
			continue
		packs += 1
		for turn: int in range(8):
			var way: Vector3 = Vector3(cos(TAU * float(turn) / 8.0), 0.0,
					sin(TAU * float(turn) / 8.0))
			hero.global_position = group.global_position - way * (group.touch_range + 1.0)
			var bearing: float = world.site.bearing_toward(group.global_position,
					world.player.global_position, world.camera.yaw())
			var at: Vector3 = world.site.staged(group.global_position, bearing)
			var off: float = absf(angle_difference(bearing, atan2(-way.z, way.x)))
			if not world.site.is_dry(at, bearing) or world.site.roughness(at, bearing) > 1.0 \
					or off > PI / 4.0 + 0.01:
				poor.append("%s from %d°" % [group.name, turn * 45])
	hero.global_position = stood
	_expect(packs > 0 and poor.is_empty(),
			"every pack's spot takes a court from whichever way the party comes: %s"
			% (", ".join(poor) if not poor.is_empty() else "%d packs, 8 ways each" % packs))
	pass

# Where the land meets the sea, walking out from the tower along a direction.
func _waterline(world: Overworld, way: Vector3) -> Vector3:
	var spot: Vector3 = Vector3.ZERO
	while world.sea.depth_at(spot.x, spot.z) < 0.0 and spot.length() < 2000.0:
		spot += way * 0.5
	return world.terrain.ground_at(spot)

# That the walking camera never shows what lies under the ground: stood at spots round the
# mountains' walls, in the dunes, against the tower, in the forest and by a pool, turned every way
# and tilted from its lowest to its highest, it is never under the ground there, never inside rock
# or a wall, never under the water, and nothing solid stands between it and the leader's head.
func _check_camera_clear(world: Overworld, ground: Terrain, hero: PlayerBody) -> void:
	var camera: WorldCamera = world.camera
	var space: PhysicsDirectSpaceState3D = world.get_world_3d().direct_space_state
	var stood: Vector3 = hero.global_position
	var bearing: float = camera.bearing
	var tilted: float = camera.angle
	var placed: int = 0
	var wrong: PackedStringArray = []
	for centre: Vector3 in [BASIN, ERG, Vector3.ZERO, FOREST, OASIS]:
		for ring: float in [5.5, 12.0, 40.0]:
			for step: int in range(8):
				var spot: Vector3 = centre + Vector3.FORWARD.rotated(Vector3.UP,
						TAU * float(step) / 8.0) * ring
				if WaterBody.deepest_at(get_tree(), spot.x, spot.z).y > 0.0:
					continue
				hero.global_position = ground.ground_at(spot)
				hero.reset_physics_interpolation()
				for turn: float in [0.0, 90.0, 180.0, 270.0]:
					for tilt: float in [WorldCamera.TILT_LEAST, WorldCamera.FRAMING.angle,
							WorldCamera.TILT_MOST]:
						camera.face(turn)
						camera.pitch_to(tilt)
						camera.jump_to_target()
						placed += 1
						var eye: Vector3 = camera.global_position
						var why: String = _camera_fault(space, ground, eye, camera.focus)
						if not why.is_empty():
							wrong.append("%s at (%.0f, %.0f) turned %.0f tilted %.0f" % [why,
									spot.x, spot.z, turn, tilt])
	hero.global_position = stood
	hero.reset_physics_interpolation()
	camera.face(bearing)
	camera.pitch_to(tilted)
	camera.jump_to_target()
	_expect(placed > 500 and wrong.is_empty(), "the camera never shows what lies under the ground, "
			+ "inside rock or under the water, at %d places, turns and tilts: %d wrong %s"
			% [placed, wrong.size(), wrong.slice(0, 3)])
	pass

# What is wrong with a camera at an eye looking at a leader's head, or nothing: under the ground,
# inside something solid, under the water, or with something solid in between.
func _camera_fault(space: PhysicsDirectSpaceState3D, ground: Terrain, eye: Vector3,
		head: Vector3) -> String:
	if eye.y < ground.height_at(eye.x, eye.z) + 0.1:
		return "under the ground"
	var inside: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()
	inside.position = eye
	inside.collision_mask = WorldCamera.ARM_MASK
	if not space.intersect_point(inside, 1).is_empty():
		return "inside something solid"
	var water: Vector2 = WaterBody.deepest_at(get_tree(), eye.x, eye.z)
	if water.y > 0.0 and eye.y < water.x:
		return "under the water"
	var between: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(eye, head,
			WorldCamera.ARM_MASK)
	if not space.intersect_ray(between).is_empty():
		return "behind something solid"
	return ""

# That the ground is never seen through: the sand's shader cuts no hole and no circle round the
# party, which the camera's arm keeps clear of the ground instead (WorldCamera).
func _check_sightline(ground: Terrain) -> void:
	var code: String = (ground.paint.shader as Shader).code
	_expect(not code.contains("in_sight_cone") and not code.contains("hole_open")
			and not ground.has_method("see_through"),
			"the ground opens no hole and no circle: it is never seen through")
	pass

# Where rock first rises steeply, coming in toward a spot along a direction from far off.
func _foot_of(ground: Terrain, centre: Vector3, toward: Vector3) -> Vector3:
	var spot: Vector3 = centre - toward * 80.0
	for step: int in range(160):
		var next: Vector3 = spot + toward * 0.5
		if ground.height_at(next.x, next.z) - ground.height_at(spot.x, spot.z) > CLIFF_RISE:
			return ground.ground_at(spot)
		spot = next
	return ground.ground_at(centre)

# That the sea lies calm where every river runs into it, so the two merge with no line of foam
# across the mouth: over the river's last stretch, at its mouth and a little out to sea past it,
# the sea breaks no wave there (calm_at() near 1), while the open beach beside it does.
func _check_river_mouths(world: Overworld) -> void:
	var rough: PackedStringArray = []
	var beach: float = 0.0
	for child: Node in world.inland.get_children():
		var river: River = child as River
		if river == null or river.course == null:
			continue
		var length: float = river.course.get_baked_length()
		var mouth: Vector3 = river.to_global(river.course.sample_baked(length, true))
		var before: Vector3 = river.to_global(river.course.sample_baked(length - 20.0, true))
		var onward: Vector3 = Walker.flat(mouth - before).normalized()
		var aside: Vector3 = onward.cross(Vector3.UP).normalized()
		for spot: Vector3 in [before, mouth, mouth + onward * 10.0,
				mouth + aside * river.width * 0.3]:
			if world.sea.calm_at(spot.x, spot.z) < 0.9:
				rough.append("%s %.2f" % [river.name, world.sea.calm_at(spot.x, spot.z)])
		var far: Vector3 = mouth + aside * (river.width + 60.0)
		beach = maxf(beach, world.sea.calm_at(far.x, far.z))
	_expect(rough.is_empty() and beach < 0.05, "the sea lies calm where each river runs into it, "
			+ "over its last stretch and out past its mouth, and nowhere along the open beach: "
			+ "%s, %.2f on the beach" % [rough, beach])
	pass

# The wall a water stands along its wading line, if it has one.
func _shore_of(body: WaterBody) -> StaticBody3D:
	for child: Node in body.get_children(true):
		if child is StaticBody3D:
			return child as StaticBody3D
	return null

# That a terrain with no heightmap is endless flat sand, which a battle run alone stands on.
func _check_flat() -> void:
	var flat: Terrain = (load("res://world/terrain/terrain.tscn") as PackedScene).instantiate() \
			as Terrain
	add_child(flat)
	await _frames(2)
	var body: StaticBody3D = null
	for child: Node in flat.get_children(true):
		if child is StaticBody3D:
			body = child as StaticBody3D
	var hull: CollisionShape3D = body.get_child(0) as CollisionShape3D if body != null else null
	_expect(flat.columns == 0 and is_zero_approx(flat.height_at(500.0, -300.0)),
			"with no heightmap the sands are flat to the horizon")
	_expect(hull != null and hull.shape is WorldBoundaryShape3D and body.is_in_group(&"sand")
			and body.collision_layer == Terrain.LAYER,
			"on an endless floor that walkers stand on and hear as sand")
	var battle: Battle = (load("res://battle/battle.tscn") as PackedScene).instantiate() as Battle
	_expect(battle.hosted == false, "a battle opened on its own brings its own ground")
	battle.free()
	flat.queue_free()
	pass

# That every path outside the desert can be walked, away from the waters: no path cell steeper
# than a walker climbs comfortably, so no step or wall ever cuts a path off (a seam between two
# trails' beds once raised a wall across a valley).
func _check_paths(world: Overworld, ground: Terrain) -> void:
	var area: Rect2 = ground.extent()
	var cells: int = 0
	var steep: int = 0
	var worst: float = 0.0
	var worst_at: Vector2 = Vector2.ZERO
	var y: float = area.position.y
	while y < area.end.y:
		var x: float = area.position.x
		while x < area.end.x:
			var laid: Color = ground.laid_at(x, y)
			if laid.a < 0.6 and laid.b > 0.95 and laid.r < 0.3 \
					and _inland(world, x, y):
				cells += 1
				var slope: float = ground.slope_at(x, y)
				if slope > worst:
					worst = slope
					worst_at = Vector2(x, y)
				steep += 1 if slope > 26.0 else 0
			x += 3.0
		y += 3.0
	print("paths: %d cells, %d steeper than 26 degrees, the worst %.1f at %s" % [cells, steep,
			worst, worst_at])
	_expect(cells > 800 and steep * 200 < cells,
			"every path can be walked, with no wall or step across it: %d of %d steep, worst %.0f"
			% [steep, cells, worst])
	pass

# Whether a spot lies well inland of every water: no sea or water within 60 m of it, where a
# coast's cliff crowns and a river's banks fall away and the life fades through a path's band.
func _inland(world: Overworld, x: float, z: float) -> bool:
	for way: Vector2 in [Vector2.ZERO, Vector2(60.0, 0.0), Vector2(-60.0, 0.0), Vector2(0.0, 60.0),
			Vector2(0.0, -60.0), Vector2(30.0, 0.0), Vector2(-30.0, 0.0), Vector2(0.0, 30.0),
			Vector2(0.0, -30.0)]:
		if WaterBody.deepest_at(world.get_tree(), x + way.x, z + way.y).y > -0.5:
			return false
	return true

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
