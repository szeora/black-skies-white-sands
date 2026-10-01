class_name RestPanel
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()
signal rested()

# -------------------------------------------------------------------------------------------------

@onready var standing: Label = %Standing
@onready var tidings: Label = %Tidings
@onready var sleep: Button = %Sleep
@onready var shut: Button = %Shut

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
	_take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the sleep and close buttons. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(self)
	sleep.pressed.connect(_on_sleep)
	shut.pressed.connect(func() -> void: closed.emit())
	AudioManager.give_sound(shut, &"back")
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the day, the party's state and what a night would restore.
func _refresh() -> void:
	var hurt: int = 0
	var scars: int = 0
	for one: Character in _save_data.roster:
		hurt += one.hurt
		scars += one.scars.size()
	standing.text = tr("Day %d\n%d wounds to mend, %d scars") % [_save_data.day, hurt, scars]
	pass

# Sleeps: turns the day over, draws the omen, saves the run and repaints.
func _on_sleep() -> void:
	AudioManager.play_press(&"rest")
	var line: String = GameState.advance_day()
	tidings.text = "%s\n%s" % [line, _stow()]
	_refresh()
	rested.emit()
	pass

# The line naming what the night's omen brought.
func _stow() -> String:
	return tr("Kept in slot %d.") % GameState.slot if GameState.save() \
			else tr("The night went unkept.")

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Puts keyboard focus on the first usable control.
func _take_focus() -> void:
	Widgets.grab_first_focus(self)
	pass
