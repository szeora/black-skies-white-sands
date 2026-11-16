class_name MapTab
extends MenuTab

# The Map page: the aerial sheet over the whole screen, the Tower and the party marked on it, and
# the player's own pins. Its keys are named down the left panel, one to a line, as Elden Ring's map
# names them, never buttons: the wheel (or the triggers, or the page keys) zooms, a drag moves the
# sheet, the whole map comes back on its key, and every pin is lifted on another. Pins are set in
# marker mode, which its own key turns on and off (F, Square): the pointer becomes a ring, the
# right stick moves it on a controller (PadPointer), and Confirm (E, Cross) or a click sets a pin
# where it stands, or lifts the pin it stands on. Under the keys stand the sites found to rest at
# (RestSite; the Tower first), the page's only buttons, each marked on the sheet as a dot (the
# Tower is its star): a row in focus centres the sheet on its site, and a row pressed, or a site's
# mark clicked, asks to travel there (Roberto, November 2026, after Elden Ring), which is refused
# while a fight is on.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HOME_TINT: Color = Palette.TOWER
const PARTY_TINT: Color = Palette.MOON
const MARK_WIDE: float = 6.0
const RING: Texture2D = preload("res://interface/marks/ring.svg")
const RING_MIDDLE: Vector2 = Vector2(16.0, 16.0)
const TRIGGER_ZOOM: float = 1.6
const SITE_TINT: Color = Palette.SAND
const SITE_ZOOM: float = 2.5
const ROW_HIGH: float = 44.0
const ROW_INSET: float = 12.0

# -------------------------------------------------------------------------------------------------

@onready var map: WorldMap = %Map
@onready var note: Label = %Note
@onready var keys: VBoxContainer = %Keys
@onready var sites: VBoxContainer = %Sites

var _save_data: SaveData = null
var _site_keys: Array[StringName] = []
var _site_spots: Array[Vector2] = []
var _site_names: PackedStringArray = []
var _quiet: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Turns marker mode on or off: the ring for a pointer while it is on, and the rows out of the
# focus's reach, so Confirm sets a pin and nothing hands the focus back to a row meanwhile
# (FocusKeeper).
func set_marking(on: bool) -> void:
	map.marking = on
	Input.set_custom_mouse_cursor(RING if on else null, Input.CURSOR_ARROW, RING_MIDDLE)
	for row: Node in sites.get_children():
		(row as Control).focus_mode = Control.FOCUS_NONE if on else Control.FOCUS_ALL
	if on:
		take_focus()
	_name_keys()
	pass

# Asks to travel to one of the sites listed, by its row: refused while a fight is on, with a
# line saying so; otherwise a question, and the world takes the party there on a yes.
func ask_travel(index: int) -> void:
	if map.marking or index < 0 or index >= _site_keys.size():
		return
	if AggroWatch.fight_on(get_tree()):
		PauseMenu.say(tr("Not while something is after the party."))
		AudioManager.play_press(&"back")
		return
	PauseMenu.confirm.ask(tr("Travel to %s?") % _site_names[index], "", tr("Travel"),
			PauseMenu.travel.bind(_site_keys[index]))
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

# Wires the map's pin signals and the click on a site's mark.
func _ready() -> void:
	map.marked.connect(_on_marked)
	map.cleared.connect(_on_cleared)
	map.touched.connect(_on_touched)
	visibility_changed.connect(func() -> void:
			if not is_visible_in_tree() and map.marking:
				set_marking(false))
	pass

# Repaints the map from the run, out of marker mode, with the sites found listed anew.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_list_sites()
	set_marking(false)
	_paint()
	pass

# The focus goes to the first site's row, the sheet staying as it is, or nowhere in marker mode,
# whose keys are the page's own.
func take_focus() -> void:
	if not map.marking and sites.get_child_count() > 0:
		_quiet = true
		(sites.get_child(0) as Control).grab_focus()
		_quiet = false
		return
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
		if not map.marking:
			take_focus()
		AudioManager.play_press(AudioManager.PRESS_SOUND)
	elif map.marking and event.is_action_pressed(&"ui_accept"):
		mark_here()
	elif map.marking and event.is_action_pressed(&"cancel"):
		set_marking(false)
		take_focus()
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

# Redraws the marks — the Tower as a star, the party as an arrow the way the leader faces, a
# dot for every other site found, the pins — and the note under them.
func _paint() -> void:
	if _save_data == null:
		return
	var roll: Array[MapMark] = [MapMark.of(Vector2.ZERO, MapMark.Mark.STAR, HOME_TINT,
			MARK_WIDE)]
	roll.append(MapMark.of(_save_data.world_position, MapMark.Mark.ARROW, PARTY_TINT,
			MARK_WIDE, _save_data.world_heading))
	for index: int in range(_site_keys.size()):
		if _site_keys[index] != SaveData.TOWER_SITE:
			roll.append(MapMark.of(_site_spots[index], MapMark.Mark.DOT, SITE_TINT, MARK_WIDE))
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
	if not map.marking and not _site_keys.is_empty():
		pairs.append(PackedStringArray(["ui_accept", tr("travels to the site in focus")]))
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

# Lists the sites the party may travel to as rows: the Tower, always known, then every site of
# the world running now that the journey has found, in the world's order.
func _list_sites() -> void:
	_site_keys.clear()
	_site_spots.clear()
	_site_names.clear()
	Widgets.clear(sites)
	_add_site(SaveData.TOWER_SITE, tr(GameState.TOWER_PLACE), Vector2.ZERO)
	for node: Node in get_tree().get_nodes_in_group(RestSite.GROUP):
		var site: RestSite = node as RestSite
		if site != null and _save_data.knows_site(site.key):
			_add_site(site.key, tr(site.display_name), site.spot())
	var listed: Array[Node] = sites.get_children()
	for index: int in range(listed.size()):
		var row: Button = listed[index] as Button
		row.focus_neighbor_top = row.get_path_to(listed[maxi(index - 1, 0)])
		row.focus_neighbor_bottom = row.get_path_to(listed[mini(index + 1, listed.size() - 1)])
	pass

# Adds one site's row, its name a label of its own so it is inked for the sand the row turns
# over onto while it holds the focus: in focus it centres the sheet on the site, pressed it asks
# to travel.
func _add_site(site: StringName, called: String, spot: Vector2) -> void:
	var index: int = _site_keys.size()
	_site_keys.append(site)
	_site_spots.append(spot)
	_site_names.append(called)
	var row: Button = Button.new()
	row.theme_type_variation = &"Row"
	row.custom_minimum_size = Vector2(0.0, ROW_HIGH)
	row.focus_mode = Control.FOCUS_NONE if map.marking else Control.FOCUS_ALL
	Widgets.sand_on_focus(row)
	var words: Label = Widgets.text_in(called, &"Strong")
	words.name = "Called"
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.offset_left = ROW_INSET
	words.offset_right = -ROW_INSET
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	row.add_child(words)
	row.focus_entered.connect(_on_site_focused.bind(index))
	row.pressed.connect(ask_travel.bind(index))
	sites.add_child(row)
	pass

# A site's row came into focus by the player's hand: the sheet centres on the site.
func _on_site_focused(index: int) -> void:
	if not _quiet:
		map.centre_on(_site_spots[index], SITE_ZOOM)
	pass

# A click on the sheet out of marker mode: on a site's mark, it asks to travel there.
func _on_touched(spot: Vector2) -> void:
	for index: int in range(_site_spots.size()):
		if map.to_pixels(_site_spots[index]).distance_to(spot) <= WorldMap.PIN_GRAB:
			_quiet = true
			(sites.get_child(index) as Control).grab_focus()
			_quiet = false
			ask_travel(index)
			return
	pass

# Lifts the pin that was marked.
func _on_cleared(index: int) -> void:
	if index >= 0 and index < _save_data.map_pins.size():
		_save_data.map_pins.remove_at(index)
		AudioManager.play_press(&"back")
	_paint()
	pass
