extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LAYOUT: WorldLayout = preload("res://world/layout.tres")
const SHORE_LEAST: int = 600

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Exercises the placeholder world (a flat plane, its biomes, the sea round it), its Tower, coast,
# vegetation, shadows and map registration.
func _ready() -> void:
	await get_tree().process_frame
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(12)
	var world: Overworld = get_tree().current_scene as Overworld
	var terrain: Terrain = world.terrain
	world.player.shelter(9999.0)
	_expect(terrain.extent() == LAYOUT.canvas()
			and is_equal_approx(terrain.pixel_size, LAYOUT.pixel_size),
			"the playable world is the layout's plane and its sea, at its samples: %s"
			% terrain.extent())
	var desert: Vector3 = (terrain.get_node("Desert") as Marker3D).global_position
	_expect(Walker.flat(world.tower.global_position - desert).length() < 0.01
			and terrain.region_at(desert.x, desert.z) > 0.95,
			"the Tower stands at the white desert's centre")
	_expect(world.tower.holds(world.player.global_position)
			and world.player.global_position.distance_to(world.tower.arrival().origin) < 1.0,
			"a fresh run still starts safely inside the Tower")
	_expect(terrain.colour_map != null and terrain.colour_map.resource_path.ends_with(
			"maps/colour.png"), "the playable ground uses the colours the plain maker writes")
	_expect(world.waters().size() == 1
			and get_tree().get_nodes_in_group(WaterBody.RIVERS).is_empty(),
			"the sea is the only water body; no lakes or rivers remain")
	_expect(not world.has_node("LavaField") and not world.has_node("Outcrops"),
			"obsolete volcanic and rock formation nodes are removed")
	_check_sea(world)
	_check_shadows(world)
	_check_map(terrain)
	await _check_green(world, "Hills")
	await _check_green(world, "Forest")
	await _check_canyon(world)
	world.scatter.distant.finish()
	print("distant trees: %d chunks" % world.scatter.distant.get_child_count())
	_expect(world.scatter.distant.planted() > 1000,
			"the existing distant trees dress the enlarged world: %d" %
			world.scatter.distant.planted())
	print("LANDSCAPE done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Verifies that waves, coast spray, ripples and the reflected night use this world's terrain.
func _check_sea(world: Overworld) -> void:
	var surf: Surf = world.get_node("Surf") as Surf
	_expect(world.sea.terrain == world.terrain and surf.sea == world.sea
			and surf.ripples == world.ripples and world.ripples.waters == world.waters(),
			"the existing sea, surf and ripples all follow the new landscape")
	_expect(world.sea.surf > 0.0 and world.sea.swash > 0.0 and surf.shore.size() > SHORE_LEAST,
			"breaking waves and shoreline sounds cover the coast all round: %d samples" %
			surf.shore.size())
	var shade: ShaderMaterial = world.sea.get(&"_paint") as ShaderMaterial
	var sky: ShaderMaterial = world.get_world_3d().environment.sky.sky_material as ShaderMaterial
	_expect(shade.get_shader_parameter(&"sky_deep") == sky.get_shader_parameter(&"deep_tint")
			and shade.get_shader_parameter(&"band_tint") == sky.get_shader_parameter(&"band_tint")
			and float(shade.get_shader_parameter(&"moon_mirror")) > 0.0,
			"the sea retains the overworld's reflected night and moons")
	var shore: Image = world.sea.get(&"_shore") as Image
	var grid: Vector3 = world.sea.get(&"_shore_grid") as Vector3
	var span: Vector2 = Vector2(shore.get_size() - Vector2i.ONE) * grid.z
	_expect(Rect2(grid.x, grid.y, span.x, span.y).encloses(world.terrain.extent()),
			"the shore field reaches across the enlarged map")
	pass

# Checks the two-metre shadow registration and the Tower's actual long shadow.
func _check_shadows(world: Overworld) -> void:
	var terrain: Terrain = world.terrain
	var area: Vector4 = terrain.moon_shade_area()
	var image: Image = Image.new()
	image.load_png_from_buffer(FileAccess.get_file_as_bytes(terrain.moon_shade.resource_path))
	var toward: Vector3 = (world.get_node("Night/Moon") as DirectionalLight3D).global_basis.z
	var away: Vector2 = -Vector2(toward.x, toward.z).normalized()
	var dark: Vector2i = Vector2i(((away * 96.0 - Vector2(area.x, area.y))
			/ Vector2(area.z, area.w) * Vector2(image.get_size())).floor())
	var light: Vector2i = Vector2i(((-away * 96.0 - Vector2(area.x, area.y))
			/ Vector2(area.z, area.w) * Vector2(image.get_size())).floor())
	_expect(Rect2(area.x, area.y, area.z, area.w).encloses(terrain.extent())
			and is_equal_approx(area.z / float(image.get_width()), 2.0),
			"rebaked moon shadows cover the full map at the right spacing")
	_expect(image.get_pixelv(dark).r < 0.2 and image.get_pixelv(light).r > 0.9,
			"the Tower casts its shadow across the desert away from the moon")
	pass

# Checks rectangular map proportions and world-to-sheet registration at both file corners.
func _check_map(terrain: Terrain) -> void:
	var map: WorldMap = WorldMap.new()
	map.size = Vector2(1600.0, 900.0)
	add_child(map)
	var first: Vector2 = map.call(&"_sheet_share", terrain.extent().position) as Vector2
	var last: Vector2 = map.call(&"_sheet_share", terrain.extent().end) as Vector2
	var forest: Vector3 = (terrain.get_node("Forest") as Marker3D).global_position
	var at: Vector2 = Vector2(forest.x, forest.z)
	_expect(first.length() < 0.001 and last.distance_to(Vector2.ONE) < 0.001
			and map.place_of(map.to_pixels(at)).distance_to(at) < 0.01,
			"the pause map lays its sheet over the layout's canvas, in world coordinates")
	map.queue_free()
	pass

# Visits each southern biome to exercise the real streamed grass, trees and trunk collisions.
func _check_green(world: Overworld, landmark: String) -> void:
	var terrain: Terrain = world.terrain
	var at: Vector3 = (terrain.get_node(landmark) as Marker3D).global_position
	at = terrain.ground_at(at)
	world.player.global_position = at
	world.player.reset_physics_interpolation()
	world.scatter.follow(world.player)
	await _frames(12)
	var meadow: GrassField = world.get_node("Meadow") as GrassField
	var trees: int = 0
	for kind: String in ["Stone Pine", "Holm Oak", "Olive", "Cypress"]:
		trees += world.scatter.spots_of(kind).size()
	_expect(meadow.richness_at(at.x, at.z) > 0.8 and meadow.tiles > 0,
			"%s grows the existing overworld grass" % landmark)
	if landmark == "Forest":
		_expect(trees > 40 and not world.scatter.solids.is_empty(),
				"the forest keeps its dense trees and solid trunks: %d" % trees)
	else:
		_expect(trees < 5, "the rolling hills stay open: %d trees nearby" % trees)
	pass

# Checks that the canyon is golden grass of its own field, with no green grass and few trees.
func _check_canyon(world: Overworld) -> void:
	var at: Vector3 = (world.terrain.get_node("Canyon") as Marker3D).global_position
	world.player.global_position = world.terrain.ground_at(at)
	world.scatter.follow(world.player)
	await _frames(8)
	var green: GrassField = world.get_node("Meadow") as GrassField
	var dry: GrassField = world.get_node("DryGrass") as GrassField
	var trees: int = 0
	for kind: String in ["Stone Pine", "Holm Oak", "Olive", "Cypress", "Canyon Pine"]:
		trees += world.scatter.spots_of(kind).size()
	_expect(green.richness_at(at.x, at.z) < 0.05 and trees < 8,
			"the canyon stays open, not forested: %d trees nearby" % trees)
	_expect(dry.richness_at(at.x, at.z) > 0.5 and dry.richness_at(at.x + 300.0, at.z) > 0.5,
			"the canyon is carpeted with golden grass from side to side: %.2f"
			% dry.richness_at(at.x, at.z))
	_expect(dry.grass.tip_tint.r > dry.grass.tip_tint.g
			and dry.grass.tip_tint.g > dry.grass.tip_tint.b,
			"the canyon's grass uses golden colours")
	pass

# Lets deferred scene construction, vegetation and physics settle.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass

# Records one observable landscape contract.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
