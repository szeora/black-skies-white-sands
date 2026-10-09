extends Node

# Takes screenshots of the night sky alone, for tests/look.sh (run as `tests/look.sh sky`,
# windowed): the world's night (world/night.tscn) with nothing standing in it, seen through a
# camera turned to each view of `SHOT_LIST` ("name@yaw,pitch" entries in degrees, split by ";";
# a few views over the whole sky by default), at `SHOT_FOV` degrees (70 by default). Asked for
# `SHOT_DRIFT` ("count,seconds"), it saves so many frames of the first view so many seconds apart
# instead, to judge how the sky moves. Each picture is saved as SHOTS/name.png and prints a
# "SHOT" line; `SHOT_TIER` sets the graphics tier (0 Low to 3 Ultra, "keep" for the player's own;
# Ultra by default, the sky being the same at every tier but for the lines drawn). With every
# view it prints how long a frame takes with vsync off and no cap, as a "FRAME" line: with nothing
# but the sky in the scene, that is the GPU's time over it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const NIGHT: String = "res://world/night.tscn"
const VIEWS: String = "band@-30,35;zenith@0,80;east@90,20;west@-90,20;south@180,25;moons@moon"
const SETTLE: int = 30
const MEASURED: int = 240

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands a camera under the night and shoots every view asked for, then quits.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("SHOT_TIER") != "keep":
		Settings.set_quality(int(OS.get_environment("SHOT_TIER"))
				if OS.has_environment("SHOT_TIER") else Graphics.Tier.ULTRA)
	await get_tree().process_frame
	get_tree().change_scene_to_packed(load(NIGHT) as PackedScene)
	while get_tree().current_scene == null or get_tree().current_scene.name != &"Night":
		await get_tree().process_frame
	var night: Node3D = get_tree().current_scene as Node3D
	var eye: Camera3D = Camera3D.new()
	eye.fov = float(OS.get_environment("SHOT_FOV")) if OS.has_environment("SHOT_FOV") else 70.0
	eye.far = 1000.0
	night.add_child(eye)
	eye.make_current()
	Settings.set_option(&"vsync", 0)
	Settings.set_option(&"frame_cap", 0)
	var views: PackedStringArray = (OS.get_environment("SHOT_LIST") if OS.has_environment(
			"SHOT_LIST") else VIEWS).split(";", false)
	var drift: PackedStringArray = OS.get_environment("SHOT_DRIFT").split(",", false)
	var moon: DirectionalLight3D = night.get_node("Moon") as DirectionalLight3D
	for view: String in views:
		var parts: PackedStringArray = view.split("@")
		_aim(eye, parts[1], moon)
		if drift.size() == 2:
			for index: int in range(int(drift[0])):
				await get_tree().create_timer(float(drift[1]) if index > 0 else 0.5).timeout
				await _save("%s_%d" % [parts[0], index])
			break
		await _frames(SETTLE)
		await _save(parts[0])
		var began: int = Time.get_ticks_usec()
		await _frames(MEASURED)
		print("FRAME %s: %.2f ms" % [parts[0],
				float(Time.get_ticks_usec() - began) / 1000.0 / float(MEASURED)])
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Turns the camera to a view: a yaw and a pitch in degrees, or toward the moon.
func _aim(eye: Camera3D, view: String, moon: DirectionalLight3D) -> void:
	if view == "moon":
		eye.look_at(eye.global_position + moon.global_basis.z, Vector3.UP)
		return
	var angles: PackedStringArray = view.split(",")
	eye.rotation = Vector3(deg_to_rad(float(angles[1])), deg_to_rad(float(angles[0])), 0.0)
	pass

# Saves the screen under a name once the frame is drawn.
func _save(named: String) -> void:
	await RenderingServer.frame_post_draw
	var path: String = OS.get_environment("SHOTS").path_join(named + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s: %s" % [named, path])
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass
