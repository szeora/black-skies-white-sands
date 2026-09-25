class_name WorldHud
extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var days: Label = %Days
@onready var purse: Label = %Purse
@onready var cue: Label = %Cue
@onready var map: WorldMap = %Map

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Binds the HUD to the run and paints it.
func setup(save_data: SaveData) -> void:
	_save_data = save_data
	refresh()
	pass

# Repaints the day, the purse and the bag.
func refresh() -> void:
	if _save_data == null:
		return
	days.text = "Day %d" % _save_data.day
	purse.text = "%d Sora   %d in the inventory" % [_save_data.inventory.currency,
			_save_data.inventory.items.size()]
	pass

# Hands the corner map a fresh set of marks and the spot it keeps in its middle.
func draw_map(roll: Array[MapMark], centre: Vector2) -> void:
	if _save_data == null:
		return
	map.show_marks(roll, _save_data.map_pins, centre)
	pass

# Shows the interact prompt, or hides it on an empty string.
func prompt(text: String) -> void:
	cue.text = text
	cue.visible = not text.is_empty()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts with no prompt showing.
func _ready() -> void:
	cue.hide()
	pass
