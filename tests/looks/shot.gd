extends Node

# Takes screenshots of the world for tests/look.sh, which runs it windowed. It starts a fresh run,
# sets the graphics tier (`SHOT_TIER`, 0 Low to 3 Ultra, "keep" for the player's own; Low by
# default) and any single option over it (`SHOT_OPTIONS`, "key=index" split by ","), and for
# every shot of `SHOT_LIST` ("name@x,y,z@x,y,z" entries split by ";", an eye and the point it
# looks at, each y in metres over the ground under it, or over nothing when written "=y"; or
# "moon" for the point, toward the moon) stands the leader on the ground under the point
# looked at, lets the world settle (`SHOT_WAIT` frames) and saves the picture as
# SHOTS/name.png; with `SHOT_HUD` 0 the interface is hidden, and `SHOT_FOV` narrows the lens to so
# many degrees, for a close look at something far (the moons). Each shot prints a "SHOT" line,
# and the run quits after the last.

# =================================================================================================
# HOOKS
# =================================================================================================

# Takes every shot asked for, one after another, then quits.
func _ready() -> void:
	await get_tree().process_frame
	if OS.get_environment("SHOT_TIER") != "keep":
		Settings.set_quality(int(OS.get_environment("SHOT_TIER"))
				if OS.has_environment("SHOT_TIER") else Graphics.Tier.LOW)
	for pair: String in OS.get_environment("SHOT_OPTIONS").split(",", false):
		Settings.set_option(StringName(pair.get_slice("=", 0)), int(pair.get_slice("=", 1)))
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	var world: Overworld = null
	while world == null:
		await get_tree().process_frame
		world = get_tree().current_scene as Overworld
	await _frames(30)
	if OS.get_environment("SHOT_HUD") == "0":
		world.hud.hide()
	var eye: Camera3D = Camera3D.new()
	eye.far = world.camera.far
	eye.fov = float(OS.get_environment("SHOT_FOV")) if OS.has_environment("SHOT_FOV") \
			else world.camera.fov
	world.add_child(eye)
	var wait: int = int(OS.get_environment("SHOT_WAIT")) if OS.has_environment("SHOT_WAIT") \
			else 90
	for entry: String in OS.get_environment("SHOT_LIST").split(";", false):
		var parts: PackedStringArray = entry.split("@")
		var from: Vector3 = _over_ground(world, parts[1])
		var at: Vector3 = from + _toward_moon(world) * 100.0 if parts[2] == "moon" \
				else _over_ground(world, parts[2])
		world.player.global_position = world.terrain.ground_at(at)
		world.player.reset_physics_interpolation()
		world.followers.regroup()
		world.scatter.follow(world.player)
		eye.global_position = from
		eye.look_at(at)
		eye.make_current()
		await _frames(wait)
		var path: String = OS.get_environment("SHOTS").path_join(parts[0] + ".png")
		get_viewport().get_texture().get_image().save_png(path)
		print("SHOT %s from %s at %s: %s" % [parts[0], from, at, path])
	SaveManager.delete_journey(GameState.save_data.journey)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Which way the moon stands in the sky: back along the way its light shines.
func _toward_moon(world: Overworld) -> Vector3:
	return (world.get_node("Night/Moon") as DirectionalLight3D).global_basis.z

# A point from "x,y,z", its y over the ground under it, or over nothing when written "=y".
func _over_ground(world: Overworld, text: String) -> Vector3:
	var parts: PackedStringArray = text.split(",")
	var point: Vector3 = Vector3(float(parts[0]), float(parts[1].trim_prefix("=")),
			float(parts[2]))
	if parts[1].begins_with("="):
		return point
	return point + Vector3.UP * world.terrain.height_at(point.x, point.z)

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass
