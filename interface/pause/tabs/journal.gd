class_name JournalTab
extends MenuTab

# The journal, docked on the pause overlay's left with the world running on beside it. It waits
# on quests: for now it says there are none in a line and a quieter one under it, and at its foot
# sets the journey's standing as figures under small words, as the Party page sets a Character's
# facts (its difficulty, the packs beaten, the relics found).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EMPTY: String = "No quests yet."
const EMPTY_NOTE: String = ("What the tower asks of you, and what the sands ask back, "
		+ "will be written here.")

# -------------------------------------------------------------------------------------------------

@onready var frame: VBoxContainer = %Frame
@onready var rows: VBoxContainer = %Rows
@onready var standing: HBoxContainer = %Standing

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the journal: the line that says there are no quests yet, and the journey's standing.
func refresh(save_data: SaveData) -> void:
	Widgets.clear(rows)
	rows.add_child(Widgets.text_in(tr(EMPTY), &"Name"))
	var note: Label = Widgets.text_in(tr(EMPTY_NOTE), &"Flavour")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rows.add_child(note)
	Widgets.clear(standing)
	_figure("Difficulty", tr("Difficulty"), tr(SaveData.MODES[save_data.difficulty]))
	_figure("Beaten", tr("Beaten"), str(save_data.encounters_cleared.size()))
	_figure("Found", tr("Found"), str(save_data.relics_found.size()))
	pass

# The width of the journal's one column.
func column_wide() -> float:
	return frame.size.x

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One fact of the journey's standing at the journal's foot, its column named so a probe can find
# it.
func _figure(called: String, named: String, figure: String) -> void:
	var column: VBoxContainer = Widgets.figure_column(named, figure)
	column.name = called
	standing.add_child(column)
	pass
