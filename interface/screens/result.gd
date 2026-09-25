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
	verdict.text = "Game Over" if result.perished else "Victory" if result.won \
			else "Escaped" if result.fled else "Defeat"
	var rows: PackedStringArray = [
		"Rounds  %d" % result.rounds,
		"Sora  +%d" % result.currency,
		"Enemies down  %d" % result.slain,
		"Fallen  %d" % result.lost,
		"Returning  %s" % (", ".join(result.survivors) if result.survivors.size() > 0 else "none"),
		"",
	]
	rows.append_array(result.goals)
	for one: Character in result.lost_forever:
		rows.append("%s is gone for good" % one.display_name)
	if result.banished:
		rows.append("The Dreamer wakes at the tower")
	if result.perished:
		rows.append("The Dreamer is dead. This journey is over.")
	lines.text = "\n".join(rows)
	onward.text = "Return to the title" if result.perished else "Continue"
	show()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden and wires its button.
func _ready() -> void:
	hide()
	onward.pressed.connect(func() -> void: moved_on.emit())
	pass
