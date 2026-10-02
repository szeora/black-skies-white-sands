class_name TowerPanel
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()
signal raised()

# -------------------------------------------------------------------------------------------------

@onready var standing: Label = %Standing
@onready var rooms: Label = %Rooms
@onready var lift: Button = %Lift
@onready var shut: Button = %Shut

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the tower page over the run.
func open(save_data: SaveData) -> void:
	_save_data = save_data
	_refresh()
	show()
	_take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the raise and close buttons. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(self)
	lift.pressed.connect(_on_lift)
	shut.pressed.connect(func() -> void: closed.emit())
	AudioManager.give_sound(shut, &"back")
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints the tower level, the cost of the next floor and what it opens.
func _refresh() -> void:
	standing.text = tr("Tower level %d\n%d Sora held\n%d Sora to raise it") % [
			_save_data.tower_level, _save_data.inventory.currency, _save_data.raise_cost()]
	var lines: PackedStringArray = []
	for one: TowerFloor in _save_data.rooms(GameState.facilities()):
		lines.append("%s — %s" % [one.display_name, one.blurb])
	rooms.text = "\n".join(lines) if lines.size() > 0 \
			else tr("Nothing above the ground floor yet.")
	lift.disabled = not _save_data.may_raise()
	pass

# Pays for the next floor, raises the tower and announces it.
func _on_lift() -> void:
	if _save_data.raise_tower():
		AudioManager.play_press(&"raise")
		raised.emit()
	else:
		AudioManager.play_press(&"refuse")
	_refresh()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Puts keyboard focus on the first usable control.
func _take_focus() -> void:
	Widgets.grab_first_focus(self)
	pass
