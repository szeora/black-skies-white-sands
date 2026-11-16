extends Node

# Gives a quest and sees it through in the world: a word with its giver on the city's plaza
# begins it, in the giver's offer, and the news and the Journal say so with its first stage;
# the band it names beaten moves it on to going back; a word with the giver again, in their
# thanks, ends it and gives its Sora and a step for the spells, once, the Journal saying it is
# done; a band beaten before a quest is begun counts the moment it opens; and the journey keeps
# the stage it reached.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const QUEST: String = "res://quests/library/canyon_band.tres"

# -------------------------------------------------------------------------------------------------

var _fails: int = 0

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts a fresh journey in the world and walks the placeholder quest from its first word to
# its reward.
func _ready() -> void:
	await get_tree().process_frame
	GameState.start_run(GameState.new_run())
	get_tree().change_scene_to_file("res://world/overworld.tscn")
	await _frames(8)
	var world: Overworld = get_tree().current_scene as Overworld
	await _check_quest(world, GameState.save_data)
	_check_met_already(world, GameState.save_data)
	print("QUESTS done fails=%d" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# That the quest is begun by a word with its giver, moved on by its band beaten, and ended by a
# word with the giver again, which gives its Sora and its step once, the Journal following.
func _check_quest(world: Overworld, run: SaveData) -> void:
	var giver: Npc = world.actors.get_node("QuestGiver") as Npc
	var quest: Quest = giver.quest
	var key: StringName = quest.key if quest != null else &""
	var said: Dialogue = await _talk(world, giver)
	var news: String = world.hud._news._words.text
	_expect(quest != null and giver.role == Npc.Role.QUEST and said == quest.offer
			and run.quest_stage(key) == 1 and news == "Quest Begun: %s" % quest.title,
			"a word with the giver on the city's plaza begins the quest, in their offer, and "
			+ "the news says so: '%s'" % news)
	_expect(_journal_line(run, key) == "Fell the warband that camps in the canyon.",
			"and the Journal lists it with its first stage's line: '%s'" % _journal_line(run, key))
	said = await _talk(world, giver)
	_expect(said == quest.waiting and run.quest_stage(key) == 1,
			"asked again before its band is beaten, the giver only waits")
	var band: EnemyGroup = world.actors.get_node("Pack5") as EnemyGroup
	world._on_pack_fallen(band)
	await _frames(2)
	_expect(band.key == &"warband_far" and run.quest_stage(key) == 2
			and _journal_line(run, key) == "Go back to Maren on the city's plaza.",
			"its band beaten moves it on to going back, the giver named in the line: '%s'"
			% _journal_line(run, key))
	var purse: int = run.inventory.currency
	var steps: int = run.steps_open
	said = await _talk(world, giver)
	news = world.hud._news._words.text
	_expect(said == quest.thanks and quest.done_at(run.quest_stage(key))
			and run.inventory.currency == purse + quest.sora and run.steps_open == steps + 1
			and news == "Quest Done: %s" % quest.title,
			"a word with the giver again, in their thanks, ends it, with its Sora and a step: "
			+ "%d Sora, %d steps, '%s'" % [run.inventory.currency - purse, run.steps_open, news])
	said = await _talk(world, giver)
	_expect(said == quest.after and run.inventory.currency == purse + quest.sora
			and run.steps_open == steps + 1 and _journal_line(run, key) == "Done.",
			"and once done the giver gives nothing more, and the Journal says it is done")
	var made: SaveEntry = SaveManager.save(run, SaveEntry.Kind.MANUAL, "Probe")
	var kept: SaveData = SaveManager.load_save(made.path) if made != null else null
	_expect(kept != null and kept.quest_stage(key) == run.quest_stage(key),
			"and the journey keeps the stage it reached")
	if made != null:
		SaveManager.delete(made.path)
	pass

# That a stage whose band was beaten before the quest was begun ends the moment it opens: the
# quest begun goes straight on to going back.
func _check_met_already(world: Overworld, run: SaveData) -> void:
	var quest: Quest = (load(QUEST) as Quest).duplicate() as Quest
	quest.key = &"probe_errand"
	if not run.encounters_cleared.has(quest.stages[0].beaten):
		run.encounters_cleared.append(quest.stages[0].beaten)
	world.quests.told(quest)
	_expect(run.quest_stage(quest.key) == 2,
			"a band beaten before its quest is begun counts the moment the quest opens: stage %d"
			% run.quest_stage(quest.key))
	pass

# Talks with an NPC as the player does, standing by them and pressing interact, then lets the
# talk end; gives what was said.
func _talk(world: Overworld, npc: Npc) -> Dialogue:
	world.player.global_position = world.terrain.ground_at(npc.global_position
			+ Vector3(1.0, 0.0, 0.0))
	world.player.reset_physics_interpolation()
	await _frames(8)
	world.player.interacted.emit()
	await _frames(2)
	var said: Dialogue = world.conversation.talk
	world.conversation.closed.emit()
	await _frames(4)
	return said

# The line the Journal shows for a quest, read off the page as it is drawn.
func _journal_line(run: SaveData, key: StringName) -> String:
	var page: JournalTab = PauseMenu._find(&"journal") as JournalTab
	page.refresh(run)
	var entry: Node = page.rows.get_node_or_null(NodePath(String(key)))
	return (entry.get_node("Line") as Label).text if entry != null else ""

# Lets the game run for a number of physics frames.
func _frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().physics_frame
	pass

# Counts a check and prints it.
func _expect(ok: bool, what: String) -> void:
	if not ok:
		_fails += 1
	print("%s %s" % ["PASS" if ok else "FAIL", what])
	pass
