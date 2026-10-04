class_name MapTab
extends MenuTab

# The Map page: the aerial sheet over the whole screen, the Tower and the party marked on it,
# and the player's own pins. Its keys are named along the foot, as Elden Ring's map names them,
# never buttons: the wheel (or the triggers, or the page keys) zooms, a drag moves the sheet, the
# whole map comes back on its key, and every pin is lifted on another. Pins are set in marker
# mode, which its own key turns on and off (F, Square): the pointer becomes a ring, the right
# stick moves it on a controller (PadPointer), and Confirm (E, Cross) or a click sets a pin where
# it stands, or lifts the pin it stands on.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HOME_TINT: Color = Palette.TOWER
const PARTY_TINT: Color = Palette.MOON
const MARK_WIDE: float = 6.0
const RING: Texture2D = preload("res://interface/marks/ring.svg")
const RING_MIDDLE: Vector2 = Vector2(16.0, 16.0)
const TRIGGER_ZOOM: float = 1.6

# -------------------------------------------------------------------------------------------------

@onready var map: WorldMap = %Map
@onready var note: Label = %Note
@onready var keys: HBoxContainer = %Keys

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Turns marker mode on or off: the ring for a pointer while it is on.
func set_marking(on: bool) -> void:
	map.marking = on
	Input.set_custom_mouse_cursor(RING if on else null, Input.CURSOR_ARROW, RING_MIDDLE)
	_name_keys()
	pass

# Whether marker mode is on.
func marking() -> bool:
	return map.marking

# Sets a pin where the pointer stands, or lifts the one it stands on.
func mark_here() -> void:
	map.mark_at(map.get_local_mouse_position())
	pass

# Lifts every pin at once.
func lift_pins() -> void:
	_save_data.map_pins.clear()
	AudioManager.play_press(&"back")
	_paint()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the map's pin signals, and names the keys again when the other device is picked up.
func _ready() -> void:
	map.marked.connect(_on_marked)
	map.cleared.connect(_on_cleared)
	Settings.device_changed.connect(func(_pad: bool) -> void: _name_keys())
	visibility_changed.connect(func() -> void:
			if not is_visible_in_tree() and map.marking:
				set_marking(false))
	pass

# Repaints the map from the run, out of marker mode.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	set_marking(false)
	_paint()
	pass

# The page has no buttons to focus: its keys are its own.
func take_focus() -> void:
	var holder: Control = get_viewport().gui_get_focus_owner()
	if holder != null:
		holder.release_focus()
	pass

# The map's keys: marker mode, a pin set in it, the zoom, the whole map, every pin lifted; back
# leaves marker mode before it leaves the page.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _save_data == null:
		return
	if event.is_action_pressed(&"feature"):
		set_marking(not map.marking)
		AudioManager.play_press(AudioManager.PRESS_SOUND)
	elif map.marking and event.is_action_pressed(&"ui_accept"):
		mark_here()
	elif map.marking and event.is_action_pressed(&"cancel"):
		set_marking(false)
		AudioManager.play_press(&"back")
	elif Settings.fresh_press(event, &"tab_right"):
		map.zoom_at(map.size * 0.5, TRIGGER_ZOOM)
	elif Settings.fresh_press(event, &"tab_left"):
		map.zoom_at(map.size * 0.5, 1.0 / TRIGGER_ZOOM)
	elif event.is_action_pressed(&"map_whole"):
		map.reset_view()
	elif event.is_action_pressed(&"map_clear"):
		lift_pins()
	else:
		return
	get_viewport().set_input_as_handled()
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
	note.text = tr("no pins yet") if pins.is_empty() \
			else tr_n("%d pin set", "%d pins set", pins.size()) % pins.size()
	_name_keys()
	pass

# Names the map's keys along the foot, in the words of the device last touched: on a keyboard
# and mouse the wheel zooms, on a controller the triggers.
func _name_keys() -> void:
	var pairs: Array[PackedStringArray] = []
	if map.marking:
		pairs.append(PackedStringArray([Settings.hint_for(&"ui_accept"), tr("sets or lifts a pin")]))
		pairs.append(PackedStringArray([Settings.hint_for(&"feature"), tr("stops marking")]))
	else:
		pairs.append(PackedStringArray([Settings.hint_for(&"feature"), tr("places pins")]))
	var zoom_keys: String = "%s %s" % [Settings.hint_for(&"tab_left"),
			Settings.hint_for(&"tab_right")] if Settings.pad_active else tr("Scroll Wheel")
	pairs.append(PackedStringArray([zoom_keys, tr("zoom")]))
	pairs.append(PackedStringArray([Settings.hint_for(&"map_whole"), tr("the whole map")]))
	pairs.append(PackedStringArray([Settings.hint_for(&"map_clear"), tr("lifts every pin")]))
	Widgets.prompt_row(keys, pairs)
	pass

# Sets a pin where the sands were marked.
func _on_marked(at: Vector2) -> void:
	_save_data.map_pins.append(at)
	AudioManager.play_press(AudioManager.PRESS_SOUND)
	_paint()
	pass

# Lifts the pin that was marked.
func _on_cleared(index: int) -> void:
	if index >= 0 and index < _save_data.map_pins.size():
		_save_data.map_pins.remove_at(index)
		AudioManager.play_press(&"back")
	_paint()
	pass
