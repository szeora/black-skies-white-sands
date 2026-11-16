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
# `SHOT_FIGHT` (a band's node name, as "Pack4") then times a fight against it through the
# world's own camera, the leader casting all the while, and says what the scripts and physics
# took of each frame ("BENCH fight" lines).
# A number is the machine's and the window's as much as the game's: say both beside it
# (`SHOT_SIZE` is the window), and whether the machine was on its charger.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SETTLE: int = 120
const USUAL: String = "tower@0,6,40@0,2,0;sand@60,3,70@40,1,40"
const FIGHT_FROM: float = 7.0
const FIGHT_WAIT: int = 600
const CAST_EVERY: int = 60
const CLOCK_PRIORITY: int = 1000000

# -------------------------------------------------------------------------------------------------

# One end of the bracket round every node's process in a frame: when it ran, this frame. One runs
# before every other node and one after (`process_priority`), so what lies between is the time
# the game's own nodes took.
class Clock extends Node:
	var at: int = 0

	# Notes when it ran.
	func _process(_delta: float) -> void:
		at = Time.get_ticks_usec()
		pass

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
	if OS.has_environment("SHOT_FIGHT"):
		eye.queue_free()
		await _time_fight(world, OS.get_environment("SHOT_FIGHT"), tiers, many)
	SaveManager.delete_journey(GameState.save_data.journey)
	get_tree().quit()
	pass

# Times a fight (`SHOT_FIGHT`, a band's node name in the world, as "Pack4"; Roberto, November
# 2026: everything lagged): the party set before the band, which comes for it, the companions
# fighting and the leader casting from each slot in turn every second, nobody hurt; at each
# tier asked for, through the world's own camera, the frame's median and slowest tenth, what
# the game's scripts and physics took of it (medians), and what the card took.
func _time_fight(world: Overworld, band: String, tiers: String, many: int) -> void:
	var pack: EnemyGroup = world.actors.get_node_or_null(band) as EnemyGroup
	if pack == null:
		print("BENCH no band is called %s" % band)
		return
	var hero: PlayerBody = world.player
	hero.safe_for(99999.0)
	for one: Follower in world.followers.walkers():
		one.safe_for(99999.0)
	hero.global_position = world.terrain.ground_at(pack.where() + pack.facing() * FIGHT_FROM)
	hero.reset_physics_interpolation()
	world.followers.regroup()
	world.scatter.follow(hero)
	var toward: Vector3 = Walker.flat(pack.where() - hero.global_position).normalized()
	world.camera.make_current()
	world.camera.face(rad_to_deg(atan2(-toward.x, -toward.z)))
	var waited: int = 0
	while not pack.hunting() and waited < FIGHT_WAIT:
		await get_tree().physics_frame
		waited += 1
	var view: RID = get_viewport().get_viewport_rid()
	var first: Clock = Clock.new()
	var final: Clock = Clock.new()
	first.process_priority = -CLOCK_PRIORITY
	final.process_priority = CLOCK_PRIORITY
	get_tree().root.add_child(first)
	get_tree().root.add_child(final)
	for tier: String in tiers.split(",", false):
		Settings.set_quality(int(tier))
		Settings.set_option(&"vsync", 0)
		Settings.set_option(&"frame_cap", 0)
		await _frames(SETTLE)
		var taken: PackedFloat32Array = PackedFloat32Array()
		var scripts: PackedFloat32Array = PackedFloat32Array()
		var physics: PackedFloat32Array = PackedFloat32Array()
		var card: PackedFloat32Array = PackedFloat32Array()
		var last: int = Time.get_ticks_usec()
		for index: int in range(many):
			if index % CAST_EVERY == 0 and hero.spell_book != null:
				hero.spell_book.rest_all()
				@warning_ignore("integer_division")
				hero.spell_book.loose((index / CAST_EVERY) % SpellBook.SLOTS, hero)
			await get_tree().process_frame
			var now: int = Time.get_ticks_usec()
			taken.append(float(now - last) / 1000.0)
			scripts.append(float(final.at - first.at) / 1000.0)
			physics.append(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			card.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
			last = now
		taken.sort()
		scripts.sort()
		physics.sort()
		card.sort()
		@warning_ignore("integer_division")
		var middle: int = taken.size() / 2
		var slow: float = taken[mini(roundi(float(taken.size()) * 0.9), taken.size() - 1)]
		print("BENCH fight %s tier %s: median %.2f ms (%d fps), slowest tenth from %.2f ms; "
				% [band, Graphics.TIERS[int(tier)], taken[middle],
				roundi(1000.0 / maxf(taken[middle], 0.01)), slow]
				+ "every node's process %.2f ms, a physics tick %.2f ms, the card %.2f ms; %s"
				% [scripts[middle], physics[middle], card[middle],
				"hunting" if pack.hunting() else "no longer hunting"])
	first.queue_free()
	final.queue_free()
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
