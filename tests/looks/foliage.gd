extends "res://tests/looks/shot.gd"

# =================================================================================================
# HOOKS
# =================================================================================================

# Captures approaches through the old draw boundary and measures automatic mesh simplification.
func _ready() -> void:
	await get_tree().process_frame
	Settings.set_quality(Graphics.Tier.LOW)
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(30)
	var world: Overworld = get_tree().current_scene as Overworld
	world.player.shelter(9999.0)
	world.hud.hide()
	world.scatter.distant.finish()
	var eye: Camera3D = Camera3D.new()
	eye.far = world.camera.far
	eye.fov = world.camera.fov
	world.add_child(eye)
	eye.make_current()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for step: int in range(5):
		var at: Vector3 = Vector3(512.0, 0.0, 4736.0 - float(step) * 16.0)
		var from: Vector3 = at + Vector3(16.0, 0.0, 24.0)
		await _take(world, eye, "grass_%d" % step, from, at)
	var trees: PackedVector2Array = world.scatter.distant.spots_of("Stone Pine")
	var tree: Vector2 = trees[0]
	for spot: Vector2 in trees:
		if spot.distance_to(Vector2(0.0, 5600.0)) < tree.distance_to(Vector2(0.0, 5600.0)):
			tree = spot
	for distance: float in [192.0, 128.0, 80.0, 48.0, 24.0]:
		var at: Vector3 = Vector3(tree.x, 3.0, tree.y)
		var from: Vector3 = Vector3(tree.x, 0.0, tree.y - distance)
		await _take(world, eye, "tree_%d" % int(distance), from, at)
	await _take(world, eye, "forest", Vector3(-320.0, 5.0, 6608.0),
			Vector3(-512.0, 3.0, 6464.0))
	var threshold: float = get_viewport().mesh_lod_threshold
	await _measure("lod")
	get_viewport().mesh_lod_threshold = 0.01
	await _measure("full")
	get_viewport().mesh_lod_threshold = threshold
	SaveManager.delete_journey(GameState.save_data.journey)
	get_tree().quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Frames one actual world location, allowing terrain and detailed grass selection to settle.
func _take(world: Overworld, eye: Camera3D, called: String, from: Vector3,
		at: Vector3) -> void:
	world.player.global_position = world.terrain.ground_at(from)
	world.player.reset_physics_interpolation()
	world.followers.regroup()
	world.scatter.follow(world.player)
	eye.global_position = world.terrain.ground_at(from) + Vector3.UP * 3.0
	eye.look_at(world.terrain.ground_at(at) + Vector3.UP * maxf(at.y, 1.0))
	await _frames(60)
	var path: String = OS.get_environment("SHOTS").path_join(called + ".png")
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT %s" % path)
	pass

# Reports steady GPU time, visible primitive count and draw calls after shader warmup.
func _measure(called: String) -> void:
	await _frames(30)
	var gpu: float = 0.0
	var primitives: float = 0.0
	var calls: float = 0.0
	for frame: int in range(60):
		await get_tree().process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(
				get_viewport().get_viewport_rid())
		primitives += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	print("FOLIAGE %s gpu_ms=%.2f primitives=%.0f draws=%.0f" % [called, gpu / 60.0,
			primitives / 60.0, calls / 60.0])
	pass
