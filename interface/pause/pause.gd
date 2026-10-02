extends CanvasLayer

# The pause menu, after Elden Ring's: pause opens an overlay over the world, which goes on
# running (the party held still, `shown`), dark at both sides: the pages listed down the left and
# the marching party down the right, with the corner map and the Sora standing over it (WorldHud).
# A docked page (Party, Inventory, Journal) takes the overlay's left side in place of the list,
# the world still running; only its right panel, opened from it, pauses the game and covers the
# right side (`covered`), where the map and the Sora step aside. The Map and System pages cover
# the screen whole and pause it. Back steps out one layer at a time; pause closes it all from
# anywhere. The settings window opens over any of it.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal shown(open: bool)
signal covered(on: bool)

# -------------------------------------------------------------------------------------------------

enum Layer { CLOSED, OVERLAY, DOCK, PANEL, PAGE }

const HOME_PAGE: StringName = &"system"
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

var active: bool = false
var layer_shown: Layer = Layer.CLOSED

var _tabs: Array[MenuTab] = []
var _picks: Dictionary[StringName, Button] = {}
var _current: MenuTab = null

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
		active = true
		root.show()
		shown.emit(true)
	var wanted: MenuTab = _find(key) if _find(key) != null else _tabs.front()
	if wanted.docked:
		_open_dock(wanted)
		return
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	layer_shown = Layer.PAGE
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
	layer_shown = Layer.CLOSED
	root.hide()
	settings_window.hide()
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
		system.asked_title.connect(_on_title_asked)
		system.asked_world.connect(_on_world_asked)
	_build_choices()
	pass

# Pause opens and closes the menu; back steps out one layer, and from the overlay out.
func _unhandled_input(event: InputEvent) -> void:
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
	layer_shown = Layer.OVERLAY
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
	layer_shown = Layer.DOCK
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
	layer_shown = Layer.PANEL
	summary.hide()
	_hold(true)
	covered.emit(true)
	AudioManager.play_press(&"open")
	tab.open_panel()
	pass

# Closes a docked page's right panel, the world running again beside the page.
func _close_panel() -> void:
	layer_shown = Layer.DOCK
	summary.show()
	_hold(false)
	covered.emit(false)
	_build_summary()
	if _current != null:
		_current.close_panel()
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
