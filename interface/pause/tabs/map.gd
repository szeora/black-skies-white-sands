class_name MapTab
extends MenuTab

# The Map page: the aerial sheet over the whole screen, the Tower and the party marked on it, and
# the player's own pins. Its keys are named down the left panel, one to a line, as Elden Ring's map
# names them, never buttons: the wheel (or the triggers, or the page keys) zooms, a drag moves the
# sheet, the whole map comes back on its key, and every pin is lifted on another. Pins are set in
# marker mode, which its own key turns on and off (F, Square): the pointer becomes a ring, the
# right stick moves it on a controller (PadPointer), and Confirm (E, Cross) or a click sets a pin
# where it stands, or lifts the pin it stands on.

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
@onready var keys: VBoxContainer = %Keys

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

# Wires the map's pin signals.
func _ready() -> void:
	map.marked.connect(_on_marked)
	map.cleared.connect(_on_cleared)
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

# Redraws the marks — the Tower as a star, the party as an arrow the way the leader faces, the
# pins — and the note under them.
func _paint() -> void:
	if _save_data == null:
		return
	var roll: Array[MapMark] = [MapMark.of(Vector2.ZERO, MapMark.Mark.STAR, HOME_TINT,
			MARK_WIDE)]
	roll.append(MapMark.of(_save_data.world_position, MapMark.Mark.ARROW, PARTY_TINT,
			MARK_WIDE, _save_data.world_heading))
	map.show_marks(roll, _save_data.map_pins)
	var pins: Array[Vector2] = _save_data.map_pins
	note.text = tr("no pins yet") if pins.is_empty() \
			else tr_n("%d pin set", "%d pins set", pins.size()) % pins.size()
	_name_keys()
	pass

# Names the map's keys down the left panel, for what the map is doing (marking or not); the keys
# name themselves for the device in hand: on a keyboard and mouse the wheel zooms, on a controller
# the triggers.
func _name_keys() -> void:
	var pairs: Array[PackedStringArray] = []
	if map.marking:
		pairs.append(PackedStringArray(["ui_accept", tr("sets or lifts a pin")]))
		pairs.append(PackedStringArray(["feature", tr("stops marking")]))
	else:
		pairs.append(PackedStringArray(["feature", tr("places pins")]))
	pairs.append(PackedStringArray(["", tr("zoom"), "tab_left tab_right", tr("Scroll Wheel")]))
	pairs.append(PackedStringArray(["map_whole", tr("the whole map")]))
	pairs.append(PackedStringArray(["map_clear", tr("lifts every pin")]))
	Widgets.clear(keys)
	for pair: PackedStringArray in pairs:
		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", 10)
		keys.add_child(row)
		Widgets.prompt_row(row, [pair])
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
