extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LAND: PackedScene = preload("res://world/terrain/maps/terrain.tscn")
const LAYOUT: WorldLayout = preload("res://world/layout.tres")

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Checks the placeholder world's terrain as the plain maker writes it from the layout: a flat
# plane at height 0 with the sea all round, the biomes painted on its ground map and colour,
# collision agreeing with the heights, and the colour lookups agreeing with the shader.
func _ready() -> void:
	await get_tree().process_frame
	var preview: Node3D = Node3D.new()
	get_tree().root.add_child(preview)
	var ground: Terrain = LAND.instantiate() as Terrain
	ground.name = "Terrain"
	preview.add_child(ground)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var terrain: Terrain = preview.get_node("Terrain") as Terrain
	var count: Vector2i = LAYOUT.samples()
	_expect(terrain.columns == count.x and terrain.rows == count.y
			and is_equal_approx(terrain.pixel_size, LAYOUT.pixel_size),
			"the maps hold the layout's samples, %d by %d at %.0f m"
			% [count.x, count.y, LAYOUT.pixel_size])
	_expect(terrain.extent() == LAYOUT.canvas(),
			"world coordinates match the layout's canvas, the plane and its sea: %s"
			% terrain.extent())
	var flattest: float = 0.0
	for x: int in range(-480, 481, 40):
		for z: int in range(-380, 1581, 40):
			flattest = maxf(flattest, absf(terrain.height_at(float(x), float(z))))
	_expect(flattest < 0.001, "the whole plane lies flat at height 0: %.4f m at most"
			% flattest)
	var image: Image = terrain.colour_map.get_image()
	if image.is_compressed():
		image.decompress()
	var space: PhysicsDirectSpaceState3D = preview.get_world_3d().direct_space_state
	var worst: float = 0.0
	var missed: int = 0
	var tint_error: float = 0.0
	var beach: Vector2 = Vector2(LAYOUT.plane.end.x + LAYOUT.shore * 0.5, 600.0)
	for spot: Vector2 in [Vector2.ZERO, Vector2(320.0, -128.0), Vector2(0.0, 550.0),
			Vector2(-220.0, 1150.0), Vector2(280.0, 1150.0), beach]:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				Vector3(spot.x, 64.0, spot.y), Vector3(spot.x, -64.0, spot.y))
		ray.collision_mask = Terrain.LAYER
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty():
			missed += 1
		else:
			worst = maxf(worst, absf((hit["position"] as Vector3).y
					- terrain.height_at(spot.x, spot.y)))
		var pixel: Vector2i = Vector2i(((spot - terrain.extent().position)
				/ terrain.pixel_size).round())
		var expected: Color = image.get_pixelv(pixel)
		var actual: Color = terrain.colour_at(spot.x, spot.y)
		tint_error = maxf(tint_error, absf(expected.r - actual.r) + absf(expected.g - actual.g)
				+ absf(expected.b - actual.b))
	_expect(missed == 0 and worst < 0.01,
			"collision agrees with the heights on the plane and down the beach: %.4f m, %d "
			% [worst, missed] + "misses")
	_expect(tint_error < 0.01, "CPU surface colours agree with the texture: %.5f" % tint_error)
	_check_biomes(terrain)
	_check_sea(terrain)
	var dust: Color = terrain.dust_at(280.0, 1150.0)
	_expect(dust.g > dust.r and dust.g > dust.b, "forest dust follows its green surface")
	var drawn: Array[Node] = terrain.find_children("*", "MultiMeshInstance3D", false, false)
	var material: ShaderMaterial = (drawn[0] as MultiMeshInstance3D).material_override \
			as ShaderMaterial
	_expect(bool(material.get_shader_parameter(&"colour_on")),
			"the terrain shader uses the colour texture")
	var swatch: Image = Image.create(2, 2, false, Image.FORMAT_RGB8)
	swatch.fill(Color.BLACK)
	swatch.set_pixel(1, 0, Color.WHITE)
	swatch.set_pixel(1, 1, Color.WHITE)
	var texture: ImageTexture = ImageTexture.create_from_image(swatch)
	terrain.colour_map = texture
	var middle: Vector2 = terrain.extent().get_center()
	_expect(absf(terrain.colour_at(middle.x, middle.y).r - 0.735357) < 0.001,
			"surface colour interpolation matches the shader's linear-light sampling")
	swatch.fill(Color(0.0, 1.0, 0.0))
	terrain.colour_map = ImageTexture.create_from_image(swatch)
	_expect(terrain.colour_at(middle.x, middle.y).g > 0.99
			and terrain.colour_at(middle.x, middle.y).r < 0.01,
			"replacing the source texture refreshes the CPU colour cache")
	terrain.colour_map = null
	_expect(not bool(material.get_shader_parameter(&"colour_on")),
			"removing a colour texture restores the desert fallback")
	preview.queue_free()
	await get_tree().process_frame
	print("TERRAIN done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Every biome of the layout is on the ground map where its marker stands, with its region and
# its life (within its swing), and the desert lies north of the forest.
func _check_biomes(terrain: Terrain) -> void:
	var wrong: PackedStringArray = []
	for biome: WorldBiome in LAYOUT.biomes:
		var marker: Marker3D = terrain.get_node_or_null(biome.display_name.to_pascal_case()) \
				as Marker3D
		if marker == null:
			wrong.append("%s has no marker" % biome.display_name)
			continue
		var at: Vector3 = marker.global_position
		var laid: Color = terrain.laid_at(at.x, at.z)
		if not biome.area.has_point(Vector2(at.x, at.z)) \
				or absf(laid.a - biome.region) > 0.02 \
				or absf(laid.b - biome.life) > biome.life_swing + 0.02 \
				or absf(laid.r - biome.rock) > 0.02:
			wrong.append("%s reads %s" % [biome.display_name, laid])
	_expect(wrong.is_empty(), "every biome is painted where its marker stands, with its "
			+ "region and life: %s" % [wrong])
	_expect(terrain.region_at(0.0, -128.0) > 0.95 and terrain.region_at(280.0, 1150.0) < 0.05
			and absf(terrain.region_at(0.0, 550.0) - 0.5) < 0.02,
			"the desert is north, the golden canyon between, the forest south")
	pass

# The sea is all round the plane: past its rim the ground falls to the waterline over the
# shore and on to the seabed; the beach has no grass and grows damp toward the water; the
# maps end in deep water.
func _check_sea(terrain: Terrain) -> void:
	var rim: Vector2 = Vector2(LAYOUT.plane.end.x, 600.0)
	var falls: bool = true
	var last: float = terrain.height_at(rim.x, rim.y)
	for step: int in range(4, int(LAYOUT.shore + LAYOUT.shelf), 4):
		var now: float = terrain.height_at(rim.x + float(step), rim.y)
		falls = falls and now <= last + 0.001
		last = now
	var water: float = terrain.height_at(rim.x + LAYOUT.shore, rim.y)
	var lifeless: bool = true
	var damper: bool = true
	var damp: float = -1.0
	for step: int in range(2, int(LAYOUT.shore), 2):
		var laid: Color = terrain.laid_at(rim.x + float(step), rim.y)
		lifeless = lifeless and laid.b < 0.01
		damper = damper and laid.g >= damp - 0.01
		damp = laid.g
	_expect(falls and absf(water - LAYOUT.sea_level) < 0.5,
			"past the plane's rim the ground falls to the waterline over the shore: %.1f m "
			% water + "at %.0f m out" % LAYOUT.shore)
	_expect(lifeless and damper and damp > 0.5,
			"the beach grows no grass and is damp toward the water: %.2f at the waterline"
			% damp)
	var forest_beach: float = terrain.region_at(LAYOUT.plane.end.x + LAYOUT.shore * 0.5, 1150.0)
	var desert_beach: float = terrain.region_at(0.0, LAYOUT.plane.position.y - LAYOUT.shore * 0.5)
	var hills_beach: float = terrain.region_at(-220.0, LAYOUT.plane.end.y + LAYOUT.shore * 0.5)
	_expect(forest_beach < 0.02 and desert_beach > 0.98 and absf(hills_beach - 0.25) < 0.02,
			"the beach keeps the region of the biome beside it, on every side: forest %.2f, "
			% forest_beach + "desert %.2f, hills %.2f" % [desert_beach, hills_beach])
	var corner: Vector2 = terrain.extent().position
	_expect(terrain.height_at(corner.x, corner.y) < LAYOUT.seabed + 0.5,
			"the maps end in deep water: %.1f m" % terrain.height_at(corner.x, corner.y))
	pass

# Records one observable terrain contract.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
