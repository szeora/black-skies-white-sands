extends Node

var _fails: int = 0

# Runs the title, new-game and sound checks: the new game makes a Dreamer who starts, for this
# developmental phase, with every companion on the roster and three of them marching.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(4)
	var title: Title = get_tree().current_scene as Title
	_check_title_land(title)
	title.open_menu()
	await _frames(2)
	_check_title_view(title)
	title._on_new()
	await _frames(2)
	_expect(title.new_game.visible, "new game opens the origin panel")
	_expect(title.new_game.kinds.get_child_count() == 4
			and title.new_game.faces.get_child_count() == 2,
			"four vocations and two portraits offered")
	_expect(title.new_game.begin.disabled, "no name, no start")
	title.new_game.called.text = "Roberto"
	title.new_game._pick_kind(GameState.vocations()[2])
	await _frames(2)
	var offered: int = 0
	for child: Node in title.new_game.paths.get_children():
		offered += 1 if child is Button else 0
	_expect(offered == GameState.archetypes(null).size() and offered == 24,
			"every archetype is offered whatever the class: %d" % offered)
	var knight: Archetype = load("res://characters/archetypes/knight.tres") as Archetype
	title.new_game._pick_path(knight)
	await _frames(1)
	title.new_game._pick_face(load(
			"res://assets/textures/portraits/player_female_portrait.png") as Texture2D)
	await _frames(2)
	_expect(not title.new_game.begin.disabled, "named, classed and faced: ready")
	_expect(title.new_game.modes.get_child_count() == 3
			and title.new_game.mode.text == SaveData.MODE_LINES[SaveData.Difficulty.TWILIGHT],
			"three difficulties offered, Twilight first")
	title.new_game._pick_mode(SaveData.Difficulty.DUSK)
	await _frames(1)
	_expect(title.new_game.mode.text.contains("save is lost"), "Dusk explains what it costs")
	title.new_game._on_begin()
	await _frames(240)
	await _settle_scene()
	var world: Overworld = get_tree().current_scene as Overworld
	_expect(world != null, "starting reaches the world")
	var run: SaveData = GameState.save_data
	var line: PackedStringArray = []
	for one: Character in run.roster:
		line.append("%s/%s/%s" % [one.display_name, one.calling(),
				one.portrait.resource_path.get_file() if one.portrait != null else "-"])
	print("roster ", line)
	var marching: PackedStringArray = []
	for one: Character in run.party():
		marching.append(String(one.id))
	_expect(run.roster.size() == 25 and run.leader().display_name == "Roberto",
			"the Dreamer starts with every companion on the roster: %d" % run.roster.size())
	_expect(run.roster[0].vocation.display_name == "Wizard"
			and run.roster[0].archetype().display_name == "Knight",
			"the chosen class stuck, and an archetype of another class with it: %s"
			% run.roster[0].calling())
	_expect(marching.size() == 4 and marching.slice(1) == PackedStringArray(["aeron", "elinor",
			"idris"]), "marching beside three Humans, a wizard, a warrior and a rogue: %s"
			% [marching])
	_expect(run.difficulty == SaveData.Difficulty.DUSK, "the chosen difficulty stuck")
	var journey: String = run.journey
	var first: SaveEntry = SaveManager.latest(journey)
	_expect(not journey.is_empty() and first != null and first.kind == SaveEntry.Kind.AUTO,
			"the new journey was saved at once, so it is listed from the start")
	var back: SaveData = SaveManager.load_save(first.path) if first != null else run
	_expect(back.roster[0].display_name == "Roberto" and back.roster[0].portrait != null
			and back.roster[0].portrait.resource_path.contains("player_female"),
			"name and portrait round-trip")
	_expect(back.roster.size() == 25 and back.party().size() == 4 and back.inventory.holds(load(
			"res://items/library/life_potion.tres") as Article) == 2,
			"the roster and the party round-trip, and two potions are in the bag")
	SaveManager.delete_journey(journey)
	await _check_sound()
	print("FOLK done fails=%d" % _fails)
	get_tree().quit()
	pass

# That once the menu is up the constellation of the Dreamer Continue would load stands in the
# sky over the title, clear of its words and of the moons, in the very shape their Party page
# casts for them; and that with no save there is none.
func _check_title_sign(title: Title, moon: Vector2) -> void:
	var newest: SaveEntry = SaveManager.latest()
	var chart: SkyChart = title.sky_sign
	if newest == null:
		_expect(not chart.visible, "with no save, no constellation over the title")
		return
	var page: Node = (load("res://interface/pause/tabs/sheet.tscn") as PackedScene).instantiate()
	var party_chart: SkyChart = page.find_child("Chart", true, false) as SkyChart
	party_chart.show_sign(Character.dreamer_sign(newest.leader))
	var same: bool = party_chart.stars() == chart.stars()
	page.free()
	var middle: Vector2 = chart.size * chart.anchor
	var words: float = title.upper.get_global_rect().end.y - title.upper.size.y * 0.5
	var clear: bool = not chart.stars().is_empty()
	for star: Vector2 in chart.stars():
		var spot: Vector2 = chart.global_position + middle + star
		clear = clear and spot.y < words and spot.y > 0.0 and spot.distance_to(moon) > 160.0
	_expect(chart.visible and chart.sign_key() == Character.dreamer_sign(newest.leader)
			and not chart.orbit and not chart.moons and same and clear,
			"the constellation of %s, whom Continue would bring back, stands in the sky over the "
			% newest.leader + "title, clear of its words and its moons, as their Party page "
			+ "casts it: %d stars" % chart.stars().size())
	var drawn: Rect2 = chart.sign_extent()
	var aside: float = chart.global_position.x + middle.x + drawn.get_center().x \
			- chart.get_viewport_rect().size.x * 0.5
	_expect(absf(aside) < 1.0 and drawn.size.x > 0.0, "and what is drawn of it is centred "
			+ "across the screen, whichever way its stars fell: %.1f px aside, %d wide"
			% [aside, roundi(drawn.size.x)])
	pass

# That every sound, music and ambience key the game asks for actually loads.
func _check_sound() -> void:
	var missing: PackedStringArray = []
	for key: StringName in AudioManager.PLACEHOLDER_STINGS:
		if AudioManager.stings.get(key, null) == null:
			missing.append(String(key))
	_expect(missing.is_empty(), "every sting has a placeholder sound: missing %s" % missing)
	var missing_music: PackedStringArray = []
	for key: StringName in AudioManager.PLACEHOLDER_TRACKS:
		if AudioManager.tracks.get(key, null) == null:
			missing_music.append(String(key))
	_expect(missing_music.is_empty(),
			"the title, the sands and a battle each have their own track: missing %s" %
			missing_music)
	var tune: AudioStream = AudioManager.tracks.get(&"battle", null)
	_expect(tune != null and tune.get_length() > 30.0,
			"and they are real pieces, not a looping note: %.0f s" %
			(tune.get_length() if tune != null else 0.0))
	var missing_beds: PackedStringArray = []
	for key: StringName in AudioManager.PLACEHOLDER_BEDS:
		if AudioManager.beds.get(key, null) == null:
			missing_beds.append(String(key))
	_expect(missing_beds.is_empty(), "every place has an ambience bed: missing %s" % missing_beds)
	var quiet: AudioStreamWAV = AudioManager.beds.get(&"sands", null) as AudioStreamWAV
	_expect(quiet != null and quiet.loop_mode == AudioStreamWAV.LOOP_FORWARD
			and quiet.loop_end > 0, "and a bed loops end to end")
	for kind: StringName in AudioManager.GROUNDS:
		var treads: int = 0
		for index: int in range(AudioManager.TREADS):
			if AudioManager.get_footstep(kind, index) != null:
				treads += 1
		_expect(treads == AudioManager.TREADS, "%s ground has %d footfalls" % [kind, treads])
	AudioManager.play_sound(&"hit")
	AudioManager.play_music(&"title")
	await _frames(4)
	_expect(AudioManager._music.playing, "which plays when asked")
	AudioManager.play_music(&"battle")
	await _frames(6)
	_expect(AudioManager._music.playing and AudioManager._spare.playing,
			"a change of place crossfades rather than cuts")
	await _frames(140)
	_expect(AudioManager._music.playing and not AudioManager._spare.playing,
			"and the track it left behind is gone when the fade ends")
	AudioManager.play_ambience(&"sands")
	await _frames(6)
	_expect(AudioManager._bed.playing, "the sands keep a bed under the music")
	AudioManager.play_ambience(&"")
	await _frames(200)
	_expect(not AudioManager._bed.playing, "which fades away where there is none")
	AudioManager.fade_music(0.1)
	await _frames(20)
	_expect(not AudioManager._music.playing, "the music can be faded out for a beat of its own")
	AudioManager.stop_music()
	pass

# Waits for a scene change under way to finish, however long its files take to load, for at most
# half a minute of wall time: headless frames are too cheap to count a load by.
func _settle_scene() -> void:
	var until: int = Time.get_ticks_msec() + 30000
	while SceneManager.busy() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	pass

# That the title's land and water are the world's own: the same heightmap, ground map and place
# for the terrain, the same rock layout, and every pool and river where the world has it, so the
# view from the overlook is never of a world that has since changed.
func _check_title_land(title: Title) -> void:
	var world: Node = (load("res://world/overworld.tscn") as PackedScene).instantiate()
	var theirs: Terrain = world.get_node(^"Terrain") as Terrain
	var ours: Terrain = title.get_node(^"Terrain") as Terrain
	var same: bool = theirs.heightmap == ours.heightmap and theirs.ground_map == ours.ground_map \
			and is_equal_approx(theirs.pixel_size, ours.pixel_size) \
			and theirs.transform.is_equal_approx(ours.transform)
	same = same and (world.get_node(^"Outcrops") as Outcrops).layout \
			== (title.get_node(^"Outcrops") as Outcrops).layout
	var waters: PackedStringArray = []
	for water: Node in world.get_node(^"Inland").get_children():
		var copy: Node = title.get_node(^"Inland").get_node_or_null(NodePath(water.name))
		var node: Node3D = water as Node3D
		var held: bool = copy != null and node.transform.is_equal_approx((copy as Node3D).transform)
		for field: StringName in [&"level", &"size", &"course"]:
			if field in water:
				held = held and copy.get(field) == water.get(field)
		if not held:
			waters.append(water.name)
	world.free()
	_expect(same and waters.is_empty() and title.get_node(^"Inland").get_child_count() > 0,
			"the title stands on the world's own land and water: %s" % ", ".join(waters))
	pass

# That the title is laid out as Roberto asked: the horizon at its share of the screen with
# "Black Skies" above it and "White Sands" below, the moon in the upper right, the party of the
# run last played small in the bottom left, and the menu one choice under the other.
func _check_title_view(title: Title) -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var line_y: float = title._horizon_y()
	_expect(absf(line_y / screen.y - title.horizon_share) < 0.02
			and title.upper.get_global_rect().get_center().y < line_y
			and title.lower.get_global_rect().get_center().y > line_y,
			"the horizon at %.2f of the screen, Black Skies over it and White Sands under it"
			% (line_y / screen.y))
	var moon: Vector2 = title.camera.unproject_position(title.camera.global_position
			+ title.moon.global_basis.z * 1000.0)
	_expect(moon.x > screen.x * 0.6 and moon.y < screen.y * 0.3,
			"the moon in the upper right: %s" % (moon / screen))
	_check_title_sign(title, moon)
	var small: bool = title.party.get_child_count() > 0
	for body: Node in title.party.get_children():
		var foot: Vector2 = title.camera.unproject_position((body as Node3D).global_position)
		small = small and foot.x < screen.x * 0.4 and foot.y > screen.y * 0.6
	_expect(small, "the party, %d of them, small in the bottom left"
			% title.party.get_child_count())
	var gaze: Vector3 = Walker.flat(-title.camera.global_basis.z).normalized()
	var away: bool = true
	var bodies: Array[Node] = title.party.get_children()
	var lead_ahead: float = -INF
	var most_ahead: float = -INF
	for index: int in range(bodies.size()):
		var body: Node3D = bodies[index] as Node3D
		away = away and Walker.flat(-body.global_basis.z).normalized().dot(gaze) > 0.7
		var reach: float = body.global_position.dot(gaze)
		if index == 0:
			lead_ahead = reach
		else:
			most_ahead = maxf(most_ahead, reach)
	_expect(away and (bodies.size() < 2 or lead_ahead > most_ahead),
			"all of them looking out, away from the camera, the Dreamer at the edge ahead of "
			+ "the rest")
	var lead: Node3D = bodies[0] as Node3D
	var brink: Vector3 = lead.global_position + gaze * Title.TIP_LOOK
	var fall: float = lead.global_position.y - title.terrain.height_at(brink.x, brink.z)
	var highest: float = -INF
	for along: int in range(-16, 17):
		for across: int in range(-16, 17):
			var near: Vector3 = lead.global_position + Vector3(along, 0.0, across) * 0.5
			highest = maxf(highest, title.terrain.height_at(near.x, near.z))
	_expect(fall > Title.TIP_DROP * 0.75 and highest - lead.global_position.y < 1.0,
			"the Dreamer at the very tip of the ledge: the ground falling %.1f m just ahead, " % fall
			+ "and nothing within 8 m standing more than %.1f m higher"
			% (highest - lead.global_position.y))
	var back: Vector3 = Vector3(sin(lead.rotation.y), 0.0, cos(lead.rotation.y))
	var diamond: bool = true
	var level: bool = true
	var clear: bool = true
	var seen: bool = _seen_from(title, lead)
	var kept: int = 0
	var chest: Vector2 = title.camera.unproject_position(lead.global_position + Vector3.UP * 1.2)
	for index: int in range(1, bodies.size()):
		var body: Node3D = bodies[index] as Node3D
		var slot: Vector3 = PlayerBody.slot_behind(lead.global_position, lead.rotation.y, index)
		var off: Vector3 = Walker.flat(body.global_position - lead.global_position)
		var due: Vector3 = Walker.flat(slot - lead.global_position)
		var aside: Vector3 = off - back * off.dot(back)
		var due_aside: Vector3 = due - back * due.dot(back)
		diamond = diamond and absf(off.dot(back) - due.dot(back)) < 0.05 \
				and aside.length() < due_aside.length() + 0.05 and aside.dot(due_aside) > -0.01
		kept += 1 if (off - due).length() < 0.05 else 0
		level = level and absf(body.global_position.y - lead.global_position.y) <= Title.TIP_LEVEL
		seen = seen and _seen_from(title, body)
		var across: Vector3 = title.camera.global_basis.x * 0.3
		var shape: Rect2 = Rect2(title.camera.unproject_position(body.global_position),
				Vector2.ZERO)
		for point: Vector3 in [body.global_position - across, body.global_position + across,
				body.global_position + Vector3.UP * 1.8 - across,
				body.global_position + Vector3.UP * 1.8 + across]:
			shape = shape.expand(title.camera.unproject_position(point))
		clear = clear and not shape.has_point(chest)
	_expect(diamond and level and kept >= maxi(bodies.size() - 2, 0),
			"the rest behind in the diamond they march in, %d of %d in their own place and the "
			% [kept, bodies.size() - 1] + "others stepped in from it, all on the ledge")
	_expect(clear and seen, "none of them covering the Dreamer, and the land hiding nobody "
			+ "from the camera")
	var stacked: bool = title.menu.get_child_count() >= 3
	for index: int in range(1, title.menu.get_child_count()):
		var above: Control = title.menu.get_child(index - 1) as Control
		var below: Control = title.menu.get_child(index) as Control
		stacked = stacked and below.global_position.y > above.global_position.y \
				and is_equal_approx(below.get_global_rect().get_center().x,
				above.get_global_rect().get_center().x)
	_expect(stacked, "the menu one choice under the other, down the middle")
	pass

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Whether the land leaves a body in the title camera's sight: no ground along the line from the
# camera to its chest standing higher than the line.
func _seen_from(title: Title, body: Node3D) -> bool:
	var eye: Vector3 = title.camera.global_position
	var chest: Vector3 = body.global_position + Vector3.UP * 1.2
	for step: int in range(1, 128):
		var point: Vector3 = eye.lerp(chest, float(step) / 128.0)
		if title.terrain.height_at(point.x, point.z) > point.y:
			return false
	return true

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
