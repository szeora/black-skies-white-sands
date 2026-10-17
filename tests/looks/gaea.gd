extends Node

# =================================================================================================
# HOOKS
# =================================================================================================

# Shoots the composed ground under the game's night lighting, without any placeholder scenery.
func _ready() -> void:
	Settings.set_quality(Graphics.Tier.LOW)
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://world/terrain/gaea/preview.tscn")
	await _frames(30)
	var preview: Node3D = get_tree().current_scene as Node3D
	var terrain: Terrain = preview.get_node("Terrain") as Terrain
	var camera: Camera3D = preview.get_node("Camera") as Camera3D
	if not await _check_colour_updates(terrain):
		get_tree().quit(1)
		return
	for entry: String in OS.get_environment("SHOT_LIST").split(";", false):
		var parts: PackedStringArray = entry.split("@")
		camera.position = _point(terrain, parts[1])
		camera.look_at(_point(terrain, parts[2]))
		await _frames(60)
		var path: String = OS.get_environment("SHOTS").path_join(parts[0] + ".png")
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT %s: %s" % [parts[0], path])
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Checks in-place colour updates on a real rendering device before restoring the imported map.
func _check_colour_updates(terrain: Terrain) -> bool:
	var original: Texture2D = terrain.colour_map
	var image: Image = Image.create(2, 2, false, Image.FORMAT_RGB8)
	image.fill(Color.BLACK)
	var texture: ImageTexture = ImageTexture.create_from_image(image)
	terrain.colour_map = texture
	var middle: Vector2 = terrain.extent().get_center()
	terrain.colour_at(middle.x, middle.y)
	image.fill(Color(0.0, 1.0, 0.0))
	texture.update(image)
	texture.emit_changed()
	await RenderingServer.frame_post_draw
	var colour: Color = terrain.colour_at(middle.x, middle.y)
	var ok: bool = colour.g > 0.99 and colour.r < 0.01
	print("COLOUR UPDATE %s: %s" % ["PASS" if ok else "FAIL", colour])
	terrain.colour_map = original
	return ok

# Reads a point with its height over the terrain, or an absolute height prefixed with equals.
func _point(terrain: Terrain, said: String) -> Vector3:
	var parts: PackedStringArray = said.split(",")
	var point: Vector3 = Vector3(float(parts[0]), float(parts[1].trim_prefix("=")),
			float(parts[2]))
	if not parts[1].begins_with("="):
		point.y += terrain.height_at(point.x, point.z)
	return point

# Waits for geometry, lighting and shaders to settle before taking a picture.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass
