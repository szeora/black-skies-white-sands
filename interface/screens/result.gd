class_name ResultScreen
extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal moved_on()

# -------------------------------------------------------------------------------------------------

@onready var verdict: Label = %Verdict
@onready var lines: Label = %Lines
@onready var onward: Button = %Onward

# =================================================================================================
# METHODS
# =================================================================================================

# Fills the result screen from a finished battle and shows it.
func show_result(result: BattleResult) -> void:
	AudioManager.play_sound(&"won" if result.won else &"fell")
	verdict.text = tr("Game Over") if result.perished \
			else tr("Victory") if result.won else tr("Defeat")
	var rows: PackedStringArray = [
		tr("Rounds  %d") % result.rounds,
		tr("Sora  +%d") % result.currency,
		tr("Enemies down  %d") % result.slain,
		tr("Fallen  %d") % result.lost,
		tr("Returning  %s") % (", ".join(result.survivors) if result.survivors.size() > 0
				else tr("none")),
		"",
	]
	rows.append_array(result.goals)
	rows.append_array(result.scars)
	for one: Character in result.lost_forever:
		rows.append(tr("%s is gone for good") % one.display_name)
	if result.banished:
		rows.append(tr("The Dreamer wakes at the tower"))
	if result.perished:
		rows.append(tr("The Dreamer is dead. This journey is over."))
	lines.text = "\n".join(rows)
	onward.text = tr("Return to the title") if result.perished else tr("Continue")
	show()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden and wires its button. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(%Shade)
	hide()
	onward.pressed.connect(func() -> void: moved_on.emit())
	pass
