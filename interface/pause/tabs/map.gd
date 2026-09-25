class_name MapTab
extends MenuTab

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HOME_TINT: Color = Color(0.72, 0.66, 0.9)
const PARTY_TINT: Color = Palette.PARTY
const MARK_WIDE: float = 6.0

# -------------------------------------------------------------------------------------------------

@onready var map: WorldMap = %Map
@onready var note: Label = %Note
@onready var wipe: Button = %Wipe

var _save_data: SaveData = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the map's pin signals and the wipe button.
func _ready() -> void:
	map.marked.connect(_on_marked)
	map.cleared.connect(_on_cleared)
	wipe.pressed.connect(_on_wipe)
	pass

# Repaints the map from the run.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_paint()
	pass

# Puts keyboard focus on the first usable control.
func take_focus() -> void:
	wipe.grab_focus()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Redraws the marks — the tower, the party, the pins — and the note under them.
func _paint() -> void:
	if _save_data == null:
		return
	var roll: Array[MapMark] = [MapMark.of(Vector2.ZERO, "Tower", HOME_TINT, MARK_WIDE)]
	roll.append(MapMark.of(_save_data.world_position, "The party", PARTY_TINT, MARK_WIDE))
	map.show_marks(roll, _save_data.map_pins)
	var pins: Array[Vector2] = _save_data.map_pins
	note.text = "Day %d    %s    click the sands to set a pin, a pin to lift it" % [_save_data.day,
			"no pins yet" if pins.is_empty() else "%d pin%s set" % [pins.size(),
			"" if pins.size() == 1 else "s"]]
	wipe.disabled = _save_data.map_pins.is_empty()
	pass

# Sets a pin where the sands were clicked.
func _on_marked(at: Vector2) -> void:
	_save_data.map_pins.append(at)
	_paint()
	pass

# Lifts the pin that was clicked.
func _on_cleared(index: int) -> void:
	if index >= 0 and index < _save_data.map_pins.size():
		_save_data.map_pins.remove_at(index)
	_paint()
	pass

# Lifts every pin at once.
func _on_wipe() -> void:
	_save_data.map_pins.clear()
	_paint()
	pass
