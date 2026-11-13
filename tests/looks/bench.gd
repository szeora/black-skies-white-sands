extends Node

# Times the world's frame for tests/look.sh, which runs it windowed: at every view of
# `SHOT_LIST` ("name@x,y,z@x,y,z" entries split by ";", an eye and the point it looks at, each
# y in metres over the ground under it, as the plain look has them) and every graphics tier of
# `SHOT_TIERS` (numbers split by ",", 0 Low to 3 Ultra; all four by default), with vertical
# sync off and no frame cap, it lets the world settle and prints the median and the slowest
# tenth of `SHOT_FRAMES` frames (300 by default) as a "BENCH" line, with what the renderer says
# the picture cost the graphics card and the processor's drawing (medians too): a frame much
# longer than both is spent in the game's own scripts and physics, and no graphics option will
# shorten it. It ends each line with what was drawn: objects, draw calls and triangles.
# `SHOT_WITHOUT` (names of the world's own nodes split by ",", as "Sea,Scatter,SandMarks")
# times each view again with one of them hidden and held still at a time, which is how to find
# what a frame is spent on: the difference from the line with everything is that node's cost.
# A number is the machine's and the window's as much as the game's: say both beside it
# (`SHOT_SIZE` is the window), and whether the machine was on its charger.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SETTLE: int = 120
const USUAL: String = "tower@0,6,40@0,2,0;sand@60,3,70@40,1,40"

# =================================================================================================
# HOOKS
# =================================================================================================

# Times every view at every tier asked for, then quits.
func _ready() -> void:
	await get_tree().process_frame
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	var world: Overworld = null
	while world == null:
		await get_tree().process_frame
		world = get_tree().current_scene as Overworld
	await _frames(30)
	world.hud.hide()
	var eye: Camera3D = Camera3D.new()
	eye.far = world.camera.far
	eye.fov = world.camera.fov
	world.add_child(eye)
	var views: String = OS.get_environment("SHOT_LIST") if OS.has_environment("SHOT_LIST") \
			else USUAL
	var tiers: String = OS.get_environment("SHOT_TIERS") if OS.has_environment("SHOT_TIERS") \
			else "0,1,2,3"
	var many: int = int(OS.get_environment("SHOT_FRAMES")) \
			if OS.has_environment("SHOT_FRAMES") else 300
	print("BENCH on %s, window %s" % [RenderingServer.get_video_adapter_name(),
			get_window().size])
	var view: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	for entry: String in views.split(";", false):
		var parts: PackedStringArray = entry.split("@")
		var from: Vector3 = _over_ground(world, parts[1])
		var at: Vector3 = _over_ground(world, parts[2])
		world.player.global_position = world.terrain.ground_at(at)
		world.player.reset_physics_interpolation()
		world.followers.regroup()
		world.scatter.follow(world.player)
		eye.global_position = from
		eye.look_at(at)
		eye.make_current()
		var lacking: PackedStringArray = PackedStringArray([""])
		lacking.append_array(OS.get_environment("SHOT_WITHOUT").split(",", false))
		for pass_of: int in range(tiers.split(",", false).size() * lacking.size()):
			@warning_ignore("integer_division")
			var tier: String = tiers.split(",", false)[pass_of / lacking.size()]
			var without: String = lacking[pass_of % lacking.size()]
			var held: Node = world.get_node_or_null("%" + without) if not without.is_empty() \
					else null
			Settings.set_quality(int(tier))
			Settings.set_option(&"vsync", 0)
			Settings.set_option(&"frame_cap", 0)
			if held != null:
				held.set(&"visible", false)
				held.process_mode = Node.PROCESS_MODE_DISABLED
			await _frames(SETTLE)
			var taken: PackedFloat32Array = PackedFloat32Array()
			var card: PackedFloat32Array = PackedFloat32Array()
			var drawing: PackedFloat32Array = PackedFloat32Array()
			var last: int = Time.get_ticks_usec()
			for index: int in range(many):
				await get_tree().process_frame
				var now: int = Time.get_ticks_usec()
				taken.append(float(now - last) / 1000.0)
				card.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
				drawing.append(RenderingServer.viewport_get_measured_render_time_cpu(view)
						+ RenderingServer.get_frame_setup_time_cpu())
				last = now
			taken.sort()
			card.sort()
			drawing.sort()
			@warning_ignore("integer_division")
			var middle: int = taken.size() / 2
			var slow: float = taken[mini(roundi(float(taken.size()) * 0.9), taken.size() - 1)]
			if held != null:
				held.set(&"visible", true)
				held.process_mode = Node.PROCESS_MODE_INHERIT
			print("BENCH %s tier %s%s: median %.2f ms (%d fps), slowest tenth from %.2f ms; "
					% [parts[0], Graphics.TIERS[int(tier)],
					"" if without.is_empty() else " without " + without, taken[middle],
					roundi(1000.0 / maxf(taken[middle], 0.01)), slow]
					+ "the card %.2f ms, the processor's drawing %.2f ms; %d objects in %d "
					% [card[middle], drawing[middle], roundi(Performance.get_monitor(
					Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)), roundi(Performance.get_monitor(
					Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
					+ "draw calls, %d thousand triangles" % roundi(Performance.get_monitor(
					Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0))
	SaveManager.delete_journey(GameState.save_data.journey)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# A point from "x,y,z", its y over the ground under it.
func _over_ground(world: Overworld, text: String) -> Vector3:
	var parts: PackedStringArray = text.split(",")
	var point: Vector3 = Vector3(float(parts[0]), float(parts[1]), float(parts[2]))
	return point + Vector3.UP * world.terrain.height_at(point.x, point.z)

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame
	pass
