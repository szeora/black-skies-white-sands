class_name JournalTab
extends MenuTab

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EMPTY: String = "No quests yet.\n\nWhat the tower asks of you, and what the sands ask back,
will be written here."

# -------------------------------------------------------------------------------------------------

@onready var frame: VBoxContainer = %Frame
@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the journal, which waits on quests and for now just lists the run.
func refresh(save_data: SaveData) -> void:
	Widgets.clear(rows)
	var blank: Label = Label.new()
	blank.text = tr(EMPTY)
	blank.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(blank)
	note.text = tr("%s    %d beaten    %d found") % [tr(SaveData.MODES[save_data.difficulty]),
			save_data.encounters_cleared.size(), save_data.relics_found.size()]
	pass

# The width of the journal's one column.
func column_wide() -> float:
	return frame.size.x
