class_name QuestSet
extends Resource

# Every quest there is (`quests/set.tres`), which the watch moves on and the Journal reads: a new
# quest is its file in `quests/library/` and a line here, never a branch anywhere.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const PATH: String = "res://quests/set.tres"

# -------------------------------------------------------------------------------------------------

@export var quests: Array[Quest] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The set of every quest.
static func every() -> QuestSet:
	return load(PATH) as QuestSet

# The quests a run has begun, in the set's order.
func begun_in(save_data: SaveData) -> Array[Quest]:
	var found: Array[Quest] = []
	for quest: Quest in quests:
		if save_data.quest_stage(quest.key) > 0:
			found.append(quest)
	return found
