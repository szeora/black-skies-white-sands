extends CanvasLayer

# The pause menu, after Elden Ring's: pause opens an overlay over the world, which goes on
# running (the party held still, `shown`), dark at both sides — the pages listed down the left,
# the day, the Sora and the marching party down the right. Choosing a page opens it whole, over
# a shade, and only then does the game pause; going back from a page returns to the overlay, and
# pause closes it all from anywhere. The settings window opens over either.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal shown(open: bool)

# -------------------------------------------------------------------------------------------------

enum Layer { CLOSED, OVERLAY, PAGE }

const HOME_PAGE: StringName = &"system"
const LIVE_TINT: Color = Palette.GOLD
const IDLE_TINT: Color = Palette.MUTED
const CHOICE_TEXT: int = 30
const CHOICE_SIZE: Vector2 = Vector2(300.0, 52.0)
const SUMMARY_TEXT: int = 20
const MEMBER_FACE: float = 44.0
const MEMBER_BAR: Vector2 = Vector2(180.0, 8.0)

# -------------------------------------------------------------------------------------------------

@onready var root: Control = %Root
@onready var overlay: Control = %Overlay
@onready var choices: VBoxContainer = %Choices
@onready var summary: VBoxContainer = %Summary
@onready var page: Control = %Page
@onready var pages: Control = %Pages
@onready var strip: HBoxContainer = %Strip
@onready var settings_window: SettingsWindow = %Settings

var active: bool = false
var layer_shown: Layer = Layer.CLOSED

var _tabs: Array[MenuTab] = []
var _pips: Dictionary[StringName, Button] = {}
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
	_show_overlay()
	shown.emit(true)
	pass

# Opens one page whole and pauses the game, from the overlay or from nothing.
func open_page(key: StringName) -> void:
	if not active:
		if not may_open():
			return
		active = true
		root.show()
		shown.emit(true)
	layer_shown = Layer.PAGE
	overlay.hide()
	page.show()
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.muffle(true)
	_show_tab(key if _find(key) != null else _tabs.front().key)
	pass

# Steps back from a page to the overlay, letting the world run again.
func back() -> void:
	if layer_shown != Layer.PAGE:
		return
	_show_overlay()
	pass

# Closes the menu and lets the game run again.
func close() -> void:
	if not active:
		return
	active = false
	layer_shown = Layer.CLOSED
	root.hide()
	settings_window.hide()
	get_tree().paused = false
	AudioManager.muffle(false)
	shown.emit(false)
	pass

# Whether a page is open, pausing the game, rather than the overlay.
func paging() -> bool:
	return layer_shown == Layer.PAGE

# Opens the settings window over the menu.
func open_settings() -> void:
	settings_window.open()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Gathers the pages, builds the strip and the choices and wires the buttons, starting hidden,
# and listens for a controller coming loose.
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
	_build_choices()
	pass

# Pause opens and closes the menu; back steps from a page to the overlay and from the overlay
# out; the tab keys walk a page's neighbours.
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
		if paging():
			back()
		else:
			close()
	elif paging() and event.is_action_pressed(&"tab_left"):
		_cycle(-1)
	elif paging() and event.is_action_pressed(&"tab_right"):
		_cycle(1)
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows the overlay, the game running under it, and the summary of the run on the right.
func _show_overlay() -> void:
	var from: StringName = _current.key if _current != null and paging() else &""
	layer_shown = Layer.OVERLAY
	page.hide()
	overlay.show()
	get_tree().paused = false
	AudioManager.muffle(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_summary()
	var focused: Button = _picks.get(from, null) if not from.is_empty() else null
	if focused == null and not _tabs.is_empty():
		focused = _picks.get(_tabs.front().key, null)
	if focused != null:
		focused.grab_focus()
	pass

# The page with that key, or null.
func _find(key: StringName) -> MenuTab:
	for tab: MenuTab in _tabs:
		if tab.key == key:
			return tab
	return null

# Builds one button per page along the top of an open page.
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

# Builds the overlay's list of pages down the left, one large button each, gold in focus.
func _build_choices() -> void:
	Widgets.clear(choices)
	_picks.clear()
	for tab: MenuTab in _tabs:
		var pick: Button = Button.new()
		pick.text = tab.title
		pick.flat = true
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.focus_mode = Control.FOCUS_ALL
		pick.custom_minimum_size = CHOICE_SIZE
		pick.add_theme_font_size_override(&"font_size", CHOICE_TEXT)
		pick.add_theme_color_override(&"font_color", Palette.MUTED)
		pick.add_theme_color_override(&"font_focus_color", LIVE_TINT)
		pick.add_theme_color_override(&"font_hover_color", LIVE_TINT)
		pick.pressed.connect(func() -> void: AudioManager.play_sound(&"pick"))
		pick.pressed.connect(open_page.bind(tab.key))
		choices.add_child(pick)
		_picks[tab.key] = pick
	pass

# Builds the overlay's right side: the day and the Sora, then every marcher with their Life.
func _build_summary() -> void:
	Widgets.clear(summary)
	var run: SaveData = GameState.save_data
	if run == null:
		return
	summary.add_child(_summary_line(tr("Day %d") % run.day, Palette.GOLD))
	summary.add_child(_summary_line(tr("%d Sora") % run.inventory.currency, Palette.MUTED))
	for one: Character in run.party():
		summary.add_child(_member(one))
	pass

# One right-aligned line of the overlay's summary.
func _summary_line(text: String, tint: Color) -> Label:
	var line: Label = Label.new()
	line.text = text
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_theme_font_size_override(&"font_size", SUMMARY_TEXT)
	line.add_theme_color_override(&"font_color", tint)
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
			Color.WHITE))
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

# Turns an open page one along, wrapping.
func _cycle(step: int) -> void:
	if _tabs.is_empty():
		return
	var index: int = _tabs.find(_current)
	_show_tab(_tabs[posmod(index + step, _tabs.size())].key)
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
