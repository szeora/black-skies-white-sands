class_name QuestStage
extends Resource

# One stage of a quest (Quest): the line the Journal shows while it is the stage open, and what
# ends it, any one of: a band beaten (its key, as the overworld names it), a relic found (its
# key), or a word with whoever gave the quest. A stage whose band or relic the run has dealt
# with already ends the moment it opens (QuestWatch), so a band beaten before the quest was
# begun still counts.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export_multiline var line: String = ""
@export var beaten: StringName = &""
@export var found: StringName = &""
@export var told: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether what the run has done already ends the stage: its band beaten, or its relic found.
func met_by(save_data: SaveData) -> bool:
	return (not beaten.is_empty() and save_data.encounters_cleared.has(beaten)) \
			or (not found.is_empty() and save_data.relics_found.has(found))
