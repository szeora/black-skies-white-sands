extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PREVIEW: PackedScene = preload("res://world/terrain/gaea/preview.tscn")

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Checks the composed terrain's heights, colour registration, collision and protected plaza.
func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_packed(PREVIEW)
	await get_tree().process_frame
	var preview: Node3D = get_tree().current_scene as Node3D
	await get_tree().physics_frame
	await get_tree().physics_frame
	var terrain: Terrain = preview.get_node("Terrain") as Terrain
	_expect(terrain.columns == 2305 and terrain.rows == 5121,
			"the independent exports bake into a 2305 by 5121 surface")
	_expect(terrain.extent() == Rect2(-2304.0, -2048.0, 4608.0, 10240.0),
			"world coordinates match the larger composition at two-metre spacing")
	var plaza: float = 0.0
	for x: float in [-24.0, 0.0, 24.0]:
		for z: float in [-24.0, 0.0, 24.0]:
			plaza = maxf(plaza, absf(terrain.height_at(x, z)))
	_expect(plaza < 0.001, "the Tower plaza stays at zero: %.4f m" % plaza)
	var image: Image = terrain.colour_map.get_image()
	if image.is_compressed():
		image.decompress()
	var space: PhysicsDirectSpaceState3D = preview.get_world_3d().direct_space_state
	var worst: float = 0.0
	var missed: int = 0
	var tint_error: float = 0.0
	for spot: Vector2 in [Vector2.ZERO, Vector2(320.0, -128.0), Vector2(-768.0, 2752.0),
			Vector2(0.0, 2752.0), Vector2(768.0, 2752.0), Vector2(0.0, 6720.0)]:
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				Vector3(spot.x, 1024.0, spot.y), Vector3(spot.x, -64.0, spot.y))
		ray.collision_mask = Terrain.LAYER
		var hit: Dictionary = space.intersect_ray(ray)
		if hit.is_empty():
			missed += 1
		else:
			worst = maxf(worst, absf((hit["position"] as Vector3).y
					- terrain.height_at(spot.x, spot.y)))
		var pixel: Vector2i = Vector2i((spot - terrain.extent().position) / terrain.pixel_size)
		var expected: Color = image.get_pixelv(pixel)
		var actual: Color = terrain.colour_at(spot.x, spot.y)
		tint_error = maxf(tint_error, absf(expected.r - actual.r) + absf(expected.g - actual.g)
				+ absf(expected.b - actual.b))
	_expect(missed == 0 and worst < 0.01,
			"collision agrees with composed heights: %.4f m, %d misses" % [worst, missed])
	_expect(tint_error < 0.001, "CPU surface colours agree with the texture: %.5f" % tint_error)
	_expect(terrain.region_at(0.0, -128.0) > 0.95
			and terrain.region_at(0.0, 7168.0) < 0.1,
			"the desert stays north and the forest south in the gameplay control map")
	var channel: float = terrain.height_at(0.0, 2752.0)
	var wall_rise: float = minf(terrain.height_at(-640.0, 2752.0),
			terrain.height_at(640.0, 2752.0)) - channel
	_expect(wall_rise > 16.0,
			"the canyon's corridor lies below both flanks: %.1f m below the lower one" % wall_rise)
	var submerged: int = 0
	for z: int in range(0, 6721, 16):
		if terrain.height_at(0.0, float(z)) < -10.0:
			submerged += 1
	_expect(submerged == 0, "land connects the desert, north-south canyon, hills and forest")
	var sand: int = 0
	var golden: int = 0
	for x: int in range(-2048, 2049, 8):
		var height: float = terrain.height_at(float(x), 6720.0)
		var laid: Color = terrain.laid_at(float(x), 6720.0)
		if height > -11.0 and height < -8.0 and laid.a < 0.1 and laid.b < 0.05:
			sand += 1
			var tint: Color = terrain.colour_at(float(x), 6720.0)
			if tint.r > tint.g and tint.g > tint.b:
				golden += 1
	_expect(sand > 8 and golden == sand,
			"the forest coastline has golden sand with no grass: %d samples" % sand)
	_expect(terrain.height_at(-2304.0, -2048.0) < -28.0,
			"the file ends in deep water")
	var dust: Color = terrain.dust_at(0.0, 6720.0)
	_expect(dust.g > dust.r and dust.g > dust.b,
			"forest dust follows the imported green surface")
	var drawn: Array[Node] = terrain.find_children("*", "MultiMeshInstance3D", false, false)
	var material: ShaderMaterial = (drawn[0] as MultiMeshInstance3D).material_override \
			as ShaderMaterial
	_expect(bool(material.get_shader_parameter(&"colour_on")),
			"the terrain shader uses the imported colour texture")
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
			"removing a colour texture restores the existing procedural material")
	var camera: Camera3D = preview.get_node("Camera") as Camera3D
	var before: float = camera.position.y
	Input.action_press(&"terrain_preview_rise")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(&"terrain_preview_rise")
	_expect(camera.position.y > before, "the inspection camera can rise independently")
	preview.queue_free()
	await get_tree().process_frame
	print("GAEA done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Records one observable terrain contract.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
