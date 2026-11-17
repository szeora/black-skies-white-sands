class_name JournalTab
extends MenuTab

# The journal, docked on the pause overlay's left with the world running on beside it. It lists
# the quests begun (QuestSet), the open ones first: each its title, who gave it, and the line of
# the stage open, or that it is done; with none begun, it says so in a line and a quieter one
# under it. On the right panel it sets the journey's standing as figures under small words, as
# the Party page sets a Character's facts (the packs beaten, the relics found, the quests done).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EMPTY: String = "No quests yet."
const EMPTY_NOTE: String = ("What the tower asks of you, and what the sands ask back, "
		+ "will be written here.")
const DONE: String = "Done."

# -------------------------------------------------------------------------------------------------

@onready var frame: VBoxContainer = %Frame
@onready var rows: VBoxContainer = %Rows
@onready var standing: HBoxContainer = %Standing

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the journal: the quests begun, the open ones first (or the lines that say there are
# none yet), and the journey's standing.
func refresh(save_data: SaveData) -> void:
	Widgets.clear(rows)
	var begun: Array[Quest] = QuestSet.every().begun_in(save_data)
	if begun.is_empty():
		rows.add_child(Widgets.text_in(tr(EMPTY), &"Name"))
		var note: Label = Widgets.text_in(tr(EMPTY_NOTE), &"Flavour")
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rows.add_child(note)
	var done: int = 0
	for finished: bool in [false, true]:
		for quest: Quest in begun:
			if quest.done_at(save_data.quest_stage(quest.key)) == finished:
				rows.add_child(_entry(quest, save_data.quest_stage(quest.key)))
				done += 1 if finished else 0
	Widgets.clear(standing)
	_figure("Beaten", tr("Beaten"), str(save_data.encounters_cleared.size()))
	_figure("Found", tr("Found"), str(save_data.relics_found.size()))
	_figure("Done", tr("Quests Done"), str(done))
	pass

# The width of the journal's one column.
func column_wide() -> float:
	return frame.size.x

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One quest begun, as the Journal lists it: its title, who gave it, and the line of the stage
# open (the giver named in it), or that it is done. Named by its key so a probe can find it.
func _entry(quest: Quest, stage: int) -> VBoxContainer:
	var entry: VBoxContainer = VBoxContainer.new()
	entry.name = String(quest.key)
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.add_theme_constant_override(&"separation", 2)
	var giver: String = tr(quest.giver.display_name) if quest.giver != null else ""
	entry.add_child(_line(tr(quest.title), &"Strong"))
	if not giver.is_empty():
		entry.add_child(_line(tr("Asked by %s") % giver, &"Detail"))
	var open: QuestStage = quest.stage_at(stage)
	var said: String = tr(DONE) if open == null else tr(open.line).format({"giver": giver})
	var line: Label = _line(said, &"Flavour")
	line.name = "Line"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	entry.add_child(line)
	return entry

# One line of an entry, in a style, its words already in the player's language.
func _line(words: String, style: StringName) -> Label:
	var made: Label = Widgets.text_in(words, style)
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return made

# One fact of the journey's standing on the right panel, its column named so a probe can find
# it.
func _figure(called: String, named: String, figure: String) -> void:
	var column: VBoxContainer = Widgets.figure_column(named, figure)
	column.name = called
	standing.add_child(column)
	pass
