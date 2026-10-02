extends CanvasLayer

# The pause menu, after Elden Ring's: pause opens an overlay over the world, which goes on
# running (the party held still, `shown`), dark at both sides — the pages listed down the left,
# the day, the Sora and the marching party down the right. Choosing a page opens it whole, over
# a shade and under its name, and only then does the game pause; going back from a page returns
# to the overlay, which is the one place the pages are chosen, so a page keeps every key for
# itself. Pause closes it all from anywhere. The settings window opens over either.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal shown(open: bool)

# -------------------------------------------------------------------------------------------------

enum Layer { CLOSED, OVERLAY, PAGE }

const HOME_PAGE: StringName = &"system"
const CHOICE_SIZE: Vector2 = Vector2(320.0, 56.0)
const MEMBER_FACE: float = 48.0
const MEMBER_BAR: Vector2 = Vector2(180.0, 6.0)

# -------------------------------------------------------------------------------------------------

@onready var root: Control = %Root
@onready var overlay: Control = %Overlay
@onready var choices: VBoxContainer = %Choices
@onready var summary: VBoxContainer = %Summary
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
	_show_overlay()
	AudioManager.play_press(&"open")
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
	AudioManager.play_press(&"back")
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
	AudioManager.play_press(&"close")
	shown.emit(false)
	pass

# Whether a page is open, pausing the game, rather than the overlay.
func paging() -> bool:
	return layer_shown == Layer.PAGE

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
	_build_choices()
	pass

# Pause opens and closes the menu; back steps from a page to the overlay and from the overlay
# out.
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
	if paging():
		back()
	else:
		close()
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
	Widgets.prompt_row(overlay_hint, [PackedStringArray([Settings.hint_for(&"ui_accept"),
			tr("opens")]), PackedStringArray([Settings.hint_for(&"pause"), tr("closes")])])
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

# Builds the overlay's right side: the day and the Sora, then every marcher with their Life.
func _build_summary() -> void:
	Widgets.clear(summary)
	var run: SaveData = GameState.save_data
	if run == null:
		return
	summary.add_child(_summary_line(tr("Day %d") % run.day, &"Display"))
	var sora: Label = _summary_line(tr("%d Sora") % run.inventory.currency, &"Strong")
	sora.modulate = Palette.SORA
	summary.add_child(sora)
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

# Shows one page under its name, refreshes it from the run and gives it focus.
func _show_tab(key: StringName) -> void:
	var wanted: MenuTab = _find(key)
	if wanted == null:
		return
	for tab: MenuTab in _tabs:
		tab.visible = tab == wanted
	_current = wanted
	heading.text = wanted.title
	Widgets.prompt_row(page_hint, [PackedStringArray([Settings.hint_for(&"cancel"),
			tr("goes back")]), PackedStringArray([Settings.hint_for(&"pause"), tr("closes")])])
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
