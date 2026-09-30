extends Node

var _fails: int = 0

# Runs the title, new-game and sound checks: the new game makes a Dreamer who starts, for this
# developmental phase, with every companion on the roster and three of them marching.
func _ready() -> void:
	get_window().size = Vector2i(1920, 1080)
	await _frames(4)
	var title: Title = get_tree().current_scene as Title
	title.open_menu()
	await _frames(2)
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
	_expect(title.new_game.paths.get_child_count() == 6, "the Wizard offers six archetypes")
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
	_expect(run.roster[0].vocation.display_name == "Wizard", "the chosen class stuck")
	_expect(marching.size() == 4 and marching.slice(1) == PackedStringArray(["aeron", "illyas",
			"lunarica"]), "marching beside a human warrior, a faerie rogue and a daemon cleric: %s"
			% [marching])
	_expect(run.difficulty == SaveData.Difficulty.DUSK, "the chosen difficulty stuck")
	_expect(SaveManager.has_save(GameState.slot), "slot %d was claimed at once" % GameState.slot)
	var back: SaveData = SaveManager.load_slot(GameState.slot)
	_expect(back.roster[0].display_name == "Roberto" and back.roster[0].portrait != null
			and back.roster[0].portrait.resource_path.contains("player_female"),
			"name and portrait round-trip")
	_expect(back.roster.size() == 25 and back.party().size() == 4 and back.inventory.holds(load(
			"res://items/library/life_potion.tres") as Article) == 2,
			"the roster and the party round-trip, and two potions are in the bag")
	SaveManager.delete(GameState.slot)
	await _check_sound()
	print("FOLK done fails=%d" % _fails)
	get_tree().quit()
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

# Waits a number of frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Records one check: prints PASS or FAIL and counts the failures.
func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	if not ok:
		_fails += 1
	pass
