class_name QuestWatch
extends Node

# Moves the quests on (QuestSet) from what the run already says has happened: a band beaten
# (`SaveData.encounter_cleared`), a relic found (`relic_found`), and a word with a quest's giver
# (`told()`, from the NPC host). A quest is begun by its giver's first word; a stage whose goal is
# met hands on to the next, at once through every one met already; and the stage past the last
# is the quest done, which gives its Sora and its step. Made by the world, which says what each
# turn of a quest was (`advanced`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal advanced(quest: Quest, stage: int)

# -------------------------------------------------------------------------------------------------

var save_data: SaveData = null
var library: QuestSet = null

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the watch to the run and every quest there is, and catches up on what the run did
# while nobody watched.
func setup(run: SaveData) -> void:
	save_data = run
	library = QuestSet.every()
	save_data.encounter_cleared.connect(_on_progress.unbind(1))
	save_data.relic_found.connect(_on_progress.unbind(1))
	_on_progress()
	pass

# What a quest's giver says now, at the stage the run has it at; null for their own greeting.
func words_for(quest: Quest) -> Dialogue:
	return quest.words_at(save_data.quest_stage(quest.key))

# A word with a quest's giver: it begins the quest, or ends the stage that waits for it.
func told(quest: Quest) -> void:
	var stage: int = save_data.quest_stage(quest.key)
	if stage <= 0:
		_move(quest, 1)
		return
	var open: QuestStage = quest.stage_at(stage)
	if open != null and open.told:
		_move(quest, stage + 1)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Something the run announces may end a quest's open stage: every quest whose stage it meets
# moves on.
func _on_progress() -> void:
	for quest: Quest in library.quests:
		var stage: int = save_data.quest_stage(quest.key)
		var open: QuestStage = quest.stage_at(stage)
		if open != null and open.met_by(save_data):
			_move(quest, stage + 1)
	pass

# Moves a quest to a stage, and on at once through every stage met already; past the last it
# is done and gives what it gives. Says so after.
func _move(quest: Quest, stage: int) -> void:
	var reached: int = stage
	while quest.open_at(reached) and quest.stage_at(reached).met_by(save_data):
		reached += 1
	if not save_data.advance_quest(quest.key, reached):
		return
	if quest.done_at(reached):
		save_data.earn_bounty(quest.sora)
		if quest.opens_step:
			save_data.open_step(StringName("quest/%s" % quest.key))
	advanced.emit(quest, reached)
	pass
