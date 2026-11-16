class_name Quest
extends Resource

# A quest (Roberto, November 2026: someone in the city gives one; after his prototype's quests,
# kept here as data): a key the save keeps its stage under (`SaveData.quests`: 0 never begun,
# then the stage open counted from 1, and past the last once it is done), a title, who gives it
# (the Character an Npc of the QUEST role stands for), its stages in order (QuestStage), the
# words its giver says at each turn of it, and what it gives when it is done: Sora, and asked, a
# step for the spells (`SaveData.open_step()`, once). What a stage waits for is the stage's; what
# moves it on is the watch's (QuestWatch). Every quest, line and number is a placeholder of mine
# for Roberto to rewrite.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var key: StringName = &""
@export var title: String = ""
@export var giver: Character = null
@export var stages: Array[QuestStage] = []
@export var sora: int = 0
@export var opens_step: bool = false

@export_group("Words")
@export var offer: Dialogue = null
@export var waiting: Dialogue = null
@export var thanks: Dialogue = null
@export var after: Dialogue = null

# =================================================================================================
# METHODS
# =================================================================================================

# Whether a stage the save keeps is one of the quest's stages, open.
func open_at(stage: int) -> bool:
	return stage >= 1 and stage <= stages.size()

# Whether a stage the save keeps is past the last: the quest done.
func done_at(stage: int) -> bool:
	return stage > stages.size()

# The stage open at a stage the save keeps, or null.
func stage_at(stage: int) -> QuestStage:
	return stages[stage - 1] if open_at(stage) else null

# What the giver says at a stage the save keeps: the offer before it is begun, the thanks at a
# stage a word with them ends, the waiting words at any other, and the after words once it is
# done; null where none was written (the giver's own greeting is said).
func words_at(stage: int) -> Dialogue:
	if stage <= 0:
		return offer
	if done_at(stage):
		return after
	return thanks if stage_at(stage).told else waiting
