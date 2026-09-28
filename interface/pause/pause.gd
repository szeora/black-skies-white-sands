extends CanvasLayer

# =================================================================================================
# ELEMENTS
# =================================================================================================

const HOME_PAGE: StringName = &"system"
const LIVE_TINT: Color = Palette.GOLD
const IDLE_TINT: Color = Palette.MUTED

# -------------------------------------------------------------------------------------------------

@onready var root: Control = %Root
@onready var pages: Control = %Pages
@onready var strip: HBoxContainer = %Strip
@onready var settings_window: SettingsWindow = %Settings

var active: bool = false

var _tabs: Array[MenuTab] = []
var _pips: Dictionary[StringName, Button] = {}
var _current: MenuTab = null

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the menu may open at all: a run exists, not on the title, not mid-fade.
func may_open() -> bool:
	return GameState.save_data != null and not (get_tree().current_scene is Title) \
			and not SceneManager.busy()

# Opens the menu, pauses the tree and turns to the home page.
func open() -> void:
	if active or not may_open():
		return
	active = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.muffle(true)
	root.show()
	_show_tab(HOME_PAGE if _find(HOME_PAGE) != null else _tabs.front().key)
	pass

# Closes the menu and lets the tree run again.
func close() -> void:
	if not active:
		return
	active = false
	root.hide()
	settings_window.hide()
	get_tree().paused = false
	AudioManager.muffle(false)
	pass

# Opens the settings window over the menu.
func open_settings() -> void:
	settings_window.open()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Gathers the pages, builds the strip and wires the buttons, starting hidden, and listens for a
# controller coming loose.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.hide()
	settings_window.closed.connect(_on_settings_closed)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for child: Node in pages.get_children():
		var tab: MenuTab = child as MenuTab
		if tab == null:
			continue
		_tabs.append(tab)
		tab.hide()
	var system: SystemTab = _find(&"system") as SystemTab
	if system != null:
		system.asked_title.connect(_on_title_asked)
		system.asked_world.connect(_on_world_asked)
	_build_strip()
	pass

# Pause opens and closes the menu; the tab and focus keys walk its pages.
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
	if event.is_action_pressed(&"cancel"):
		close()
	elif event.is_action_pressed(&"tab_left"):
		_cycle(-1)
	elif event.is_action_pressed(&"tab_right"):
		_cycle(1)
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The page with that key, or null.
func _find(key: StringName) -> MenuTab:
	for tab: MenuTab in _tabs:
		if tab.key == key:
			return tab
	return null

# Builds one button per page along the top.
func _build_strip() -> void:
	Widgets.clear(strip)
	_pips.clear()
	for tab: MenuTab in _tabs:
		var pip: Button = Button.new()
		pip.text = tab.title
		pip.flat = true
		pip.focus_mode = Control.FOCUS_ALL
		pip.custom_minimum_size = Vector2(180.0, 48.0)
		pip.pressed.connect(_show_tab.bind(tab.key))
		strip.add_child(pip)
		_pips[tab.key] = pip
	pass

# Shows one page, refreshes it from the run, tints its button and gives it focus.
func _show_tab(key: StringName) -> void:
	var wanted: MenuTab = _find(key)
	if wanted == null:
		return
	for tab: MenuTab in _tabs:
		tab.visible = tab == wanted
	_current = wanted
	wanted.refresh(GameState.save_data)
	wanted.take_focus()
	for mark: StringName in _pips:
		_pips[mark].add_theme_color_override(&"font_color",
				LIVE_TINT if mark == key else IDLE_TINT)
	pass

# Turns the menu one page along, wrapping.
func _cycle(step: int) -> void:
	if _tabs.is_empty():
		return
	var index: int = _tabs.find(_current)
	_show_tab(_tabs[posmod(index + step, _tabs.size())].key)
	pass

# Hides the settings window when it asks to close.
func _on_settings_closed() -> void:
	settings_window.hide()
	if not active:
		get_tree().paused = false
	pass

# A controller coming loose mid-game pauses it, as a console does, so a flat battery or a pulled
# cable never leaves the party walking into a pack on its own.
func _on_joy_connection_changed(_device: int, connected: bool) -> void:
	if not connected:
		open()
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
