class_name RestPanel
extends PageFrame

# A night's rest at the Tower: what there is to mend, as figures; the button that sleeps, which
# mends everyone and saves the journey; and what came of it. A page as every panel of the Tower
# is (PageFrame).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal rested()

# -------------------------------------------------------------------------------------------------

@onready var facts: HBoxContainer = %Facts
@onready var tidings: Label = %Tidings
@onready var sleep: Button = %Sleep

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the rest page over the run.
func open(save_data: SaveData) -> void:
	_save_data = save_data
	tidings.text = ""
	_refresh()
	show()
	arrive()
	_take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the sleep button and starts hidden. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	super()
	FocusKeeper.watch(self)
	sleep.pressed.connect(_on_sleep)
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the party's state: what a night would mend.
func _refresh() -> void:
	var hurt: int = 0
	var scars: int = 0
	for one: Character in _save_data.roster:
		hurt += one.life_lost
		scars += one.scars.size()
	set_facts(facts, [[tr("Wounds to Mend"), str(hurt), Palette.LIFE],
			[tr("Scars"), str(scars)]])
	pass

# Sleeps: everyone rests and mends, the run is saved, and the panel repaints.
func _on_sleep() -> void:
	AudioManager.play_press(&"rest")
	GameState.rest()
	tidings.text = "%s\n%s" % [tr("Everyone rests and mends."), _stow()]
	_refresh()
	rested.emit()
	pass

# Saves on its own after the night, and says whether it was kept.
func _stow() -> String:
	return tr("The journey is saved.") if GameState.autosave(true) != null \
			else tr("The night went unkept.")

# Puts keyboard focus on the first usable control.
func _take_focus() -> void:
	Widgets.grab_first_focus(body)
	pass
