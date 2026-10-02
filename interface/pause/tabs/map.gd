class_name MapTab
extends MenuTab

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HOME_TINT: Color = Palette.TOWER
const PARTY_TINT: Color = Palette.MOON
const MARK_WIDE: float = 6.0

# -------------------------------------------------------------------------------------------------

@onready var map: WorldMap = %Map
@onready var note: Label = %Note
@onready var wipe: Button = %Wipe
@onready var closer: Button = %Closer
@onready var farther: Button = %Farther
@onready var whole: Button = %Whole

var _save_data: SaveData = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the map's pin signals and the zoom and wipe buttons.
func _ready() -> void:
	map.marked.connect(_on_marked)
	map.cleared.connect(_on_cleared)
	wipe.pressed.connect(_on_wipe)
	closer.pressed.connect(func() -> void: map.zoom_at(map.size * 0.5, WorldMap.ZOOM_STEP * 1.6))
	farther.pressed.connect(func() -> void: map.zoom_at(map.size * 0.5,
			1.0 / (WorldMap.ZOOM_STEP * 1.6)))
	whole.pressed.connect(map.reset_view)
	pass

# Repaints the map from the run.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_paint()
	pass

# Puts keyboard focus on the first usable control.
func take_focus() -> void:
	closer.grab_focus()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Redraws the marks — the tower, the party, the pins — and the note under them.
func _paint() -> void:
	if _save_data == null:
		return
	var roll: Array[MapMark] = [MapMark.of(Vector2.ZERO, tr("Tower"), HOME_TINT, MARK_WIDE)]
	roll.append(MapMark.of(_save_data.world_position, tr("The party"), PARTY_TINT,
			MARK_WIDE))
	map.show_marks(roll, _save_data.map_pins)
	var pins: Array[Vector2] = _save_data.map_pins
	var pinned: String = tr("no pins yet") if pins.is_empty() \
			else tr_n("%d pin set", "%d pins set", pins.size()) % pins.size()
	note.text = tr("%s    scroll or pinch to zoom, drag to move, click the sands to set a pin and a "
			+ "pin to lift it; on a controller the right stick moves the pointer and pressing it "
			+ "clicks") % pinned
	wipe.disabled = _save_data.map_pins.is_empty()
	pass

# Sets a pin where the sands were clicked.
func _on_marked(at: Vector2) -> void:
	_save_data.map_pins.append(at)
	AudioManager.play_press(AudioManager.PRESS_SOUND)
	_paint()
	pass

# Lifts the pin that was clicked.
func _on_cleared(index: int) -> void:
	if index >= 0 and index < _save_data.map_pins.size():
		_save_data.map_pins.remove_at(index)
		AudioManager.play_press(&"back")
	_paint()
	pass

# Lifts every pin at once.
func _on_wipe() -> void:
	_save_data.map_pins.clear()
	_paint()
	pass
