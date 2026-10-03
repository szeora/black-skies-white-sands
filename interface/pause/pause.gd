extends CanvasLayer

# The pause menu, after Elden Ring's: pause opens an overlay over the world, which goes on
# running, dark at both sides: the pages listed down the left, then quitting to the title or the
# desktop, and the marching party down the right, with the corner map and the Sora standing over
# it (WorldHud). While the overlay is up the party may still walk (`walking`), on the walking keys
# and the left stick only: the arrow keys, the D-pad and the pointer work the menu, which never
# sees the walking keys. A docked page (Party, Inventory, Journal) takes the overlay's left side
# in place of the list and holds the party still (`shown`), the world running on; only its right
# panel, opened from it, pauses the game and covers the right side (`covered`), where the map and
# the Sora step aside. The Map and System pages cover the screen whole and pause it; the map key
# opens the Map from anywhere and closes it again. Back steps out one layer at a time; pause closes
# it all from anywhere. The settings window opens over any of it. The quick save and quick load
# keys answer here too, the menu open or not, and a line at the top says what they did.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal shown(open: bool)
signal covered(on: bool)
signal walking(on: bool)

# -------------------------------------------------------------------------------------------------

enum Layer { CLOSED, OVERLAY, DOCK, PANEL, PAGE }

const HOME_PAGE: StringName = &"system"
const MAP_PAGE: StringName = &"map"
const TOAST_TIME: float = 2.0
const CHOICE_SIZE: Vector2 = Vector2(320.0, 56.0)
const MEMBER_FACE: float = 48.0
const MEMBER_BAR: Vector2 = Vector2(180.0, 6.0)

# -------------------------------------------------------------------------------------------------

@onready var root: Control = %Root
@onready var overlay: Control = %Overlay
@onready var choices: VBoxContainer = %Choices
@onready var summary: VBoxContainer = %Summary
@onready var dock: Control = %Dock
@onready var dock_heading: Label = %DockHeading
@onready var page: Control = %Page
@onready var pages: Control = %Pages
@onready var heading: Label = %Heading
@onready var overlay_hint: HBoxContainer = %OverlayHint
@onready var page_hint: HBoxContainer = %PageHint
@onready var settings_window: SettingsWindow = %Settings
@onready var confirm: ConfirmBox = %Confirm
@onready var toast: PanelContainer = %Toast
@onready var toast_words: Label = %ToastWords

var active: bool = false
var layer_shown: Layer = Layer.CLOSED

var snapshot: Image = null

var _tabs: Array[MenuTab] = []
var _picks: Dictionary[StringName, Button] = {}
var _current: MenuTab = null
var _quit_title: Button = null
var _toast_left: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the menu may open at all: a run exists, not on the title, not mid-fade.
func may_open() -> bool:
	return GameState.save_data != null and not (get_tree().current_scene is Title) \
			and not SceneManager.busy()

# Opens the overlay over the running world: the pages down the left, the party down the right.
func open() -> void:
	if active or not may_open():
		return
	snapshot = SaveManager.capture(get_viewport())
	active = true
	root.show()
	shown.emit(true)
	_show_overlay()
	AudioManager.play_press(&"open")
	pass

# Opens one page: a docked one on the overlay's left, the world running on; any other whole,
# pausing the game. Opens the menu first when it is closed.
func open_page(key: StringName) -> void:
	if not active:
		if not may_open():
			return
		snapshot = SaveManager.capture(get_viewport())
		active = true
		root.show()
		shown.emit(true)
	var wanted: MenuTab = _find(key) if _find(key) != null else _tabs.front()
	if wanted.docked:
		_open_dock(wanted)
		return
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	_set_layer(Layer.PAGE)
	overlay.hide()
	page.show()
	_hold(true)
	covered.emit(true)
	_show_tab(wanted.key)
	pass

# Steps back one layer: from a panel to its page, from a page to the overlay.
func back() -> void:
	if layer_shown == Layer.PANEL:
		_close_panel()
	elif layer_shown == Layer.DOCK or layer_shown == Layer.PAGE:
		_show_overlay()
	else:
		return
	AudioManager.play_press(&"back")
	pass

# Closes the menu and lets the game run again.
func close() -> void:
	if not active:
		return
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	active = false
	_set_layer(Layer.CLOSED)
	root.hide()
	settings_window.hide()
	confirm.dismiss()
	_hold(false)
	covered.emit(false)
	AudioManager.play_press(&"close")
	shown.emit(false)
	pass

# Whether the game is paused under a whole page or a docked page's panel.
func paging() -> bool:
	return layer_shown == Layer.PAGE or layer_shown == Layer.PANEL

# Whether a docked page is up on the overlay's left, with or without its panel.
func docking() -> bool:
	return layer_shown == Layer.DOCK or layer_shown == Layer.PANEL

# The page that is open, or null on the overlay.
func current() -> MenuTab:
	return _current if layer_shown != Layer.OVERLAY and layer_shown != Layer.CLOSED else null

# Opens the settings window over the menu.
func open_settings() -> void:
	settings_window.open()
	AudioManager.play_press(&"open")
	pass

# Shows a passing line at the top of the screen.
func say(words: String) -> void:
	toast_words.text = words
	toast.show()
	toast.modulate.a = 1.0
	_toast_left = TOAST_TIME
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Gathers the pages, builds the choices and wires the buttons, starting hidden, keeps the focus
# alive in the menu and the settings window (FocusKeeper), and listens for a controller coming
# loose.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	FocusKeeper.watch(root)
	FocusKeeper.watch(settings_window)
	root.hide()
	settings_window.closed.connect(_on_settings_closed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for holder: Control in [dock, pages]:
		for child: Node in holder.get_children():
			var tab: MenuTab = child as MenuTab
			if tab == null:
				continue
			_tabs.append(tab)
			tab.hide()
			tab.panel_wanted.connect(_on_panel_wanted.bind(tab))
	var system: SystemTab = _find(&"system") as SystemTab
	if system != null:
		system.asked_world.connect(_on_world_asked)
	_build_choices()
	pass

# Keeps the walking keys and the left stick away from the overlay's menu while the party walks
# under it, so only the arrows, the D-pad and the pointer move its focus.
func _input(event: InputEvent) -> void:
	if layer_shown == Layer.OVERLAY and not settings_window.visible and not confirm.visible \
			and Settings.is_walk_event(event):
		get_viewport().set_input_as_handled()
	pass

# Lets a passing line at the top fade away, and takes the overlay down when the party is carried
# off under it (a fight, a door).
func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		toast.modulate.a = clampf(_toast_left / 0.5, 0.0, 1.0)
		toast.visible = _toast_left > 0.0
	if layer_shown == Layer.OVERLAY and SceneManager.busy():
		close()
	pass

# Pause opens and closes the menu; the map key opens the Map and closes it; the quick keys save
# and load; back steps out one layer, and from the overlay out.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"quick_save"):
		get_viewport().set_input_as_handled()
		_quick_save()
		return
	if event.is_action_pressed(&"quick_load"):
		get_viewport().set_input_as_handled()
		_quick_load()
		return
	if event.is_action_pressed(&"map") and not settings_window.visible and not confirm.visible:
		get_viewport().set_input_as_handled()
		if current() != null and current().key == MAP_PAGE:
			close()
		elif may_open() and GameState.battle_request == null:
			open_page(MAP_PAGE)
		return
	if event.is_action_pressed(&"pause"):
		if settings_window.visible:
			_on_settings_closed()
		elif active:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
		return
	if not active or settings_window.visible:
		return
	if not event.is_action_pressed(&"cancel"):
		return
	if layer_shown == Layer.OVERLAY:
		close()
	else:
		back()
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows the overlay, the game running under it, the list of pages and the party, the focus on
# the page it came back from.
func _show_overlay() -> void:
	var from: StringName = _current.key if _current != null else &""
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	_set_layer(Layer.OVERLAY)
	page.hide()
	overlay.show()
	for tab: MenuTab in _tabs:
		tab.hide()
	choices.show()
	summary.show()
	dock_heading.hide()
	_hold(false)
	covered.emit(false)
	_build_summary()
	if _quit_title != null:
		_quit_title.disabled = GameState.battle_request != null
	_name_keys(overlay_hint, &"ui_accept", tr("opens"))
	var focused: Button = _picks.get(from, null) if not from.is_empty() else null
	if focused == null and not _tabs.is_empty():
		focused = _picks.get(_tabs.front().key, null)
	if focused != null:
		focused.grab_focus()
	pass

# Opens a docked page on the overlay's left, the world running on beside it.
func _open_dock(tab: MenuTab) -> void:
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	_set_layer(Layer.DOCK)
	page.hide()
	overlay.show()
	choices.hide()
	summary.show()
	_hold(false)
	covered.emit(false)
	for other: MenuTab in _tabs:
		other.visible = other == tab
	_current = tab
	dock_heading.text = tab.title
	dock_heading.show()
	_name_keys(overlay_hint, &"cancel", tr("goes back"))
	tab.refresh(GameState.save_data)
	tab.take_focus()
	pass

# A docked page asking for its right panel, or to close it.
func _on_panel_wanted(wanted: bool, tab: MenuTab) -> void:
	if tab != _current or not docking():
		return
	if not wanted:
		if layer_shown == Layer.PANEL:
			_close_panel()
		return
	if layer_shown == Layer.PANEL:
		return
	_set_layer(Layer.PANEL)
	summary.hide()
	_hold(true)
	covered.emit(true)
	AudioManager.play_press(&"open")
	tab.open_panel()
	pass

# Closes a docked page's right panel, the world running again beside the page.
func _close_panel() -> void:
	_set_layer(Layer.DOCK)
	summary.show()
	_hold(false)
	covered.emit(false)
	_build_summary()
	if _current != null:
		_current.close_panel()
	pass

# Moves to a layer, saying whether the party may walk under it: only under the overlay.
func _set_layer(wanted: Layer) -> void:
	var was_walking: bool = layer_shown == Layer.OVERLAY
	layer_shown = wanted
	if was_walking != (wanted == Layer.OVERLAY):
		walking.emit(wanted == Layer.OVERLAY)
	pass

# Pauses the game and muffles the music, or lets it run again.
func _hold(paused: bool) -> void:
	get_tree().paused = paused
	AudioManager.muffle(paused)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	pass

# Names the keys along the foot: the one given and what it does, then pause closing it all.
func _name_keys(row: HBoxContainer, action: StringName, does: String) -> void:
	Widgets.prompt_row(row, [PackedStringArray([Settings.hint_for(action), does]),
			PackedStringArray([Settings.hint_for(&"pause"), tr("closes")])])
	pass

# The page with that key, or null.
func _find(key: StringName) -> MenuTab:
	for tab: MenuTab in _tabs:
		if tab.key == key:
			return tab
	return null

# Builds the overlay's list of pages down the left, one large choice each, the one in focus on
# the sand with the moon at its side.
func _build_choices() -> void:
	Widgets.clear(choices)
	_picks.clear()
	for tab: MenuTab in _tabs:
		var pick: Button = Button.new()
		pick.text = tab.title
		pick.theme_type_variation = &"Choice"
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.focus_mode = Control.FOCUS_ALL
		pick.custom_minimum_size = CHOICE_SIZE
		pick.pressed.connect(open_page.bind(tab.key))
		choices.add_child(pick)
		_picks[tab.key] = pick
	_quit_title = _choice(tr("Quit to Title"), _ask_quit.bind(true))
	_choice(tr("Quit to Desktop"), _ask_quit.bind(false))
	pass

# One choice of the overlay's list, under the pages, for something that is not a page.
func _choice(words: String, hit: Callable) -> Button:
	var pick: Button = Button.new()
	pick.text = words
	pick.theme_type_variation = &"Choice"
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	pick.focus_mode = Control.FOCUS_ALL
	pick.custom_minimum_size = CHOICE_SIZE
	pick.pressed.connect(hit)
	choices.add_child(pick)
	return pick

# Asks before quitting to the title or the desktop, saying how long ago the journey was last
# saved, since quitting does not save it.
func _ask_quit(to_title: bool) -> void:
	confirm.ask(tr("Quit to the title?") if to_title else tr("Quit to the desktop?"),
			_since_saved(), tr("Quit to Title") if to_title else tr("Quit"),
			_on_title_asked if to_title else get_tree().quit)
	pass

# How long ago the live journey was last saved, as the quit question says it.
func _since_saved() -> String:
	var journey: String = GameState.save_data.journey if GameState.save_data != null else ""
	var newest: SaveEntry = SaveManager.latest(journey) if not journey.is_empty() else null
	if newest == null:
		return tr("This journey has not been saved yet.")
	var minutes: int = floori((Time.get_unix_time_from_system() * 1000.0 - newest.saved_at)
			/ 60000.0)
	if minutes < 1:
		return tr("It was saved moments ago.")
	return tr("It was last saved a minute ago.") if minutes == 1 \
			else tr("It was last saved %d minutes ago.") % minutes

# Quick saves the run, the menu open or not, and says how it went.
func _quick_save() -> void:
	if not may_open():
		return
	var made: SaveEntry = GameState.quick_save()
	if made == null:
		AudioManager.play_press(&"refuse")
		say(tr("A battle cannot be saved.") if GameState.battle_request != null
				else tr("The journey cannot be saved here."))
		return
	AudioManager.play_press(&"save")
	say(tr("Quick saved."))
	pass

# Loads the live journey's newest quick save, the menu open or not, and walks into it.
func _quick_load() -> void:
	if not may_open() or GameState.battle_request != null:
		AudioManager.play_press(&"refuse")
		return
	var journey: String = GameState.save_data.journey
	var newest: SaveEntry = SaveManager.latest(journey, SaveEntry.Kind.QUICK) \
			if not journey.is_empty() else null
	if newest == null or not GameState.load_save(newest.path):
		AudioManager.play_press(&"refuse")
		say(tr("There is no quick save to load."))
		return
	AudioManager.play_press(&"start")
	say(tr("Quick loaded."))
	_on_world_asked()
	pass


# Builds the overlay's right side: every marcher with their Life. The Sora and the map are the
# world HUD's, standing over the menu.
func _build_summary() -> void:
	Widgets.clear(summary)
	var run: SaveData = GameState.save_data
	if run == null:
		return
	for one: Character in run.party():
		summary.add_child(_member(one))
	pass

# One right-aligned line of the overlay's summary, in one of the theme's styles.
func _summary_line(text: String, style: StringName) -> Label:
	var line: Label = Widgets.text_in(text, style)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return line

# One marcher on the overlay: their name and Life over a bar, beside their portrait.
func _member(one: Character) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var words: VBoxContainer = VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var whole: int = one.vitals().life
	words.add_child(_summary_line("%s   %d / %d" % [tr(one.display_name), one.life(), whole],
			&"Strong"))
	var bar: ProgressBar = ProgressBar.new()
	bar.custom_minimum_size = MEMBER_BAR
	bar.size_flags_horizontal = Control.SIZE_SHRINK_END
	bar.show_percentage = false
	bar.max_value = maxi(whole, 1)
	bar.value = one.life()
	words.add_child(bar)
	row.add_child(words)
	var face: TextureRect = TextureRect.new()
	face.texture = one.portrait_image()
	face.custom_minimum_size = Vector2.ONE * MEMBER_FACE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(face)
	return row

# Shows one whole page under its name, refreshes it from the run and gives it focus.
func _show_tab(key: StringName) -> void:
	var wanted: MenuTab = _find(key)
	if wanted == null:
		return
	for tab: MenuTab in _tabs:
		tab.visible = tab == wanted
	_current = wanted
	heading.text = wanted.title
	_name_keys(page_hint, &"cancel", tr("goes back"))
	if wanted is SystemTab:
		(wanted as SystemTab).set_picture(snapshot)
	wanted.refresh(GameState.save_data)
	wanted.take_focus()
	pass

# Hides the settings window when it asks to close.
func _on_settings_closed() -> void:
	settings_window.hide()
	if not paging():
		get_tree().paused = false
	pass

# A controller coming loose mid-game pauses it, as a console does, on the home page, so a flat
# battery or a pulled cable never leaves the party walking into a pack on its own.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		open_page(HOME_PAGE)
	pass

# Closes the menu and goes out to the world, after a load.
func _on_world_asked() -> void:
	close()
	SceneManager.go_to(SceneManager.WORLD)
	pass

# Closes the menu and goes back to the title.
func _on_title_asked() -> void:
	close()
	SceneManager.go_to(SceneManager.TITLE)
	pass
