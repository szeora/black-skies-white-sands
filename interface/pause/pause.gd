extends CanvasLayer

# The pause menu, after Elden Ring's: pause opens an overlay over the world, whose air goes on
# moving (its tide, its wind, everyone's idling) while the party and every pack are held still
# (`shown`, which the overworld answers). Everything it shows stands on panels laid to one plan
# (PanelLayout, Layout; Roberto, November 2026: a left panel, a centre one and a right one, and
# no gradients): the pages listed down the left panel, then quitting to the title or the
# desktop, under the journey's name (where the party stands, who leads it, how far it has
# come), the night's chart behind the list (SkyChart) and a star riding the spine beside it to
# the choice in focus (Hairline); the Sora the party carries at the bottom right, where the
# world's HUD shows it. A page takes the left panel in place of the list and stands on the
# others as it asks (MenuTab.view): a docked page (Party, Inventory, Journal) lets the world
# run on, only its panel, opened from it, pausing the game; any other page pauses it. A page
# whose centre is optional has it left out and put back on the menu-view key, so the leader is
# seen between its sides. The map key opens the Map from anywhere and closes it again. The
# rule under a page's name is as wide as the column under it. The keys are named along the
# foot of the screen, under the panels, in the words that stand on the world. Back steps out
# one layer at a time; pause closes it all from anywhere. The settings window opens over any
# of it. The quick save and quick load keys answer here too, the menu open or not, and a line
# at the top says what they did. A page the overlay does not list (MenuTab.on_overlay off: the
# Grimoire and the tree of skills; Roberto, November 2026: spells are written and levels
# bought at a site to rest at, not anywhere) is opened by itself from a place in the world
# (`open_station_page()`); back leaves it and says so (`station_page_closed`), for the page
# that opened it to come back, and pause closes it as it closes everything.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal shown(open: bool)
signal travel_wanted(site: StringName)
signal station_page_closed(key: StringName, by_back: bool)

# -------------------------------------------------------------------------------------------------

enum Layer { CLOSED, OVERLAY, DOCK, PANEL, PAGE }

const HOME_PAGE: StringName = &"system"
const MAP_PAGE: StringName = &"map"
const TOAST_TIME: float = 2.0
const CHOICE_SIZE: Vector2 = Vector2(320.0, 56.0)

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
@onready var masthead: VBoxContainer = %Journey
@onready var place: Label = %Place
@onready var dreamer: Label = %Dreamer
@onready var standing: Label = %Standing
@onready var spine: Hairline = %Spine
@onready var chart: SkyChart = %Chart
@onready var dock_rule: Hairline = %DockRule
@onready var page_rule: Hairline = %PageRule
@onready var panels: PanelLayout = %Panels
@onready var veil: Panel = %Veil

var active: bool = false
var layer_shown: Layer = Layer.CLOSED

var snapshot: Image = null

var _tabs: Array[MenuTab] = []
var _picks: Dictionary[StringName, Button] = {}
var _current: MenuTab = null
var _last_key: StringName = &""
var _toast_left: float = 0.0
var _centre_out: bool = false
var _right_out: bool = true
var _station: bool = false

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
	layer_shown = Layer.PAGE
	overlay.hide()
	page.show()
	_hold(true)
	_show_tab(wanted.key)
	_show_panels(wanted)
	page_rule.draw_in()
	pass

# Opens a page by itself from a place in the world (a site to rest at, the Tower's lectern),
# pausing the game as a page does, with no overlay to step back to: back leaves it and says so.
func open_station_page(key: StringName) -> void:
	if not may_open() or _find(key) == null:
		return
	_station = true
	open_page(key)
	pass

# Whether a page opened by itself from a place in the world is up.
func stationed() -> bool:
	return _station and active

# Steps back one layer: from a panel to its page, from a page to the overlay; from a page opened
# from a place in the world, out.
func back() -> void:
	if layer_shown == Layer.PAGE and _station:
		AudioManager.play_press(&"back")
		_leave_station(true)
		return
	if layer_shown == Layer.PANEL:
		_close_panel()
	elif layer_shown == Layer.DOCK or layer_shown == Layer.PAGE:
		_show_overlay()
	else:
		return
	AudioManager.play_press(&"back")
	pass

# Closes the menu and lets the game run again; a page opened from a place in the world says
# it was closed.
func close() -> void:
	if not active:
		return
	if _station:
		_leave_station(false)
		return
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	active = false
	layer_shown = Layer.CLOSED
	root.hide()
	settings_window.hide()
	confirm.dismiss()
	_hold(false)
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

# Closes the menu and asks the world to travel to a site to rest at (the Map's rows): the
# world answers, refusing while a fight is on (Overworld.travel_to()).
func travel(site: StringName) -> void:
	close()
	travel_wanted.emit(site)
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
			tab.lay_out()
			tab.hide()
			tab.panel_wanted.connect(_on_panel_wanted.bind(tab))
	var system: SystemTab = _find(&"system") as SystemTab
	if system != null:
		system.asked_world.connect(_on_world_asked)
	choices.sort_children.connect(_lay_spine)
	_build_choices()
	pass

# Lets a passing line at the top fade away.
func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		toast.modulate.a = clampf(_toast_left / 0.5, 0.0, 1.0)
		toast.visible = _toast_left > 0.0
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
	if event.is_action_pressed(&"map") and not settings_window.visible and not confirm.visible \
			and not _station:
		get_viewport().set_input_as_handled()
		if current() != null and current().key == MAP_PAGE:
			close()
		elif may_open():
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
	if event.is_action_pressed(&"feature") and current() != null \
			and (current().centre_optional or current().right_optional):
		get_viewport().set_input_as_handled()
		_turn_panel()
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

# Leaves a page opened from a place in the world, closing the menu, and says so: by back, for
# whoever opened it to come back, or by pause, which closes everything.
func _leave_station(by_back: bool) -> void:
	var key: StringName = _current.key if _current != null else &""
	_station = false
	close()
	station_page_closed.emit(key, by_back)
	pass

# Shows the overlay, the game running under it, the list of pages and the party, the focus on
# the page it came back from.
func _show_overlay() -> void:
	var from: StringName = _current.key if _current != null else _last_key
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
	dock_rule.hide()
	masthead.show()
	spine.show()
	chart.show()
	_hold(false)
	_current = null
	_show_panels(null)
	_build_summary()
	_name_journey()
	_name_keys(overlay_hint, &"ui_accept", tr("opens"))
	var focused: Button = _picks.get(from, null) if not from.is_empty() else null
	if focused == null and not _tabs.is_empty():
		focused = _picks.get(_tabs.front().key, null)
	if focused != null:
		focused.grab_focus()
	_arrive()
	pass

# Opens a docked page on the overlay's left, the world running on beside it; one that keeps its
# panel up covers the right side from the start, the party list stepping aside.
func _open_dock(tab: MenuTab) -> void:
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	layer_shown = Layer.DOCK
	page.hide()
	overlay.show()
	choices.hide()
	masthead.hide()
	spine.hide()
	chart.hide()
	summary.visible = not tab.keeps_panel
	_hold(false)
	for other: MenuTab in _tabs:
		other.visible = other == tab
	_current = tab
	_last_key = tab.key
	_show_panels(tab)
	dock_heading.text = tab.title
	dock_heading.show()
	dock_rule.show()
	dock_rule.draw_in()
	_name_keys(overlay_hint, &"cancel", tr("goes back"))
	tab.refresh(GameState.save_data)
	tab.take_focus()
	_span_dock_rule()
	_span_dock_rule.call_deferred()
	pass

# Draws the rule under a docked page's name exactly as wide as the page's column, now and again
# once the page it was just filled has been laid out.
func _span_dock_rule() -> void:
	if _current != null and docking() and _current.column_wide() > 0.0:
		dock_rule.size.x = _current.column_wide()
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
	AudioManager.play_press(&"open")
	tab.open_panel()
	pass

# Closes a docked page's right panel, the world running again beside the page.
func _close_panel() -> void:
	layer_shown = Layer.DOCK
	var keeps: bool = _current != null and _current.keeps_panel
	summary.visible = not keeps
	_hold(false)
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

# Names the keys along the foot: the one given and what it does, the menu-view key on a page
# whose centre may be left out, then pause closing it all.
func _name_keys(row: HBoxContainer, action: StringName, does: String) -> void:
	var pairs: Array[PackedStringArray] = [PackedStringArray([String(action), does])]
	if _current != null and _current.centre_optional:
		pairs.append(PackedStringArray(["feature", tr("shows the centre") if _centre_out
				else tr("hides the centre")]))
	elif _current != null and _current.right_optional:
		pairs.append(PackedStringArray(["feature", tr("shows the list") if _right_out
				else tr("hides the list")]))
	pairs.append(PackedStringArray(["pause", tr("closes")]))
	Widgets.prompt_row(row, pairs, true)
	pass

# Shows the panels a page stands on (the left one alone for the overlay's own list), its
# centre left out when the page lets it be and the player has it so, and veils the world
# under a page that asks.
func _show_panels(tab: MenuTab) -> void:
	var wanted: PanelLayout.View = tab.view if tab != null else PanelLayout.View.LEFT
	var out: bool = tab != null and tab.centre_optional and _centre_out
	var bare: bool = tab != null and tab.right_optional and _right_out
	panels.show_view(PanelLayout.View.LEFT if bare else (PanelLayout.View.SIDES if out
			else wanted))
	veil.visible = tab != null and tab.veiled
	if tab != null and tab.centre_optional:
		tab.leave_centre_out(out)
	if tab != null and tab.right_optional:
		tab.leave_right_out(bare)
	pass

# Leaves the panel the page that is up can do without out (its centre, or its right one), or
# puts it back, and names the key anew.
func _turn_panel() -> void:
	if _current != null and _current.right_optional:
		_right_out = not _right_out
	else:
		_centre_out = not _centre_out
	_show_panels(_current)
	_name_keys(overlay_hint if docking() else page_hint, &"cancel", tr("goes back"))
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	pass

# The page with that key, or null.
func _find(key: StringName) -> MenuTab:
	for tab: MenuTab in _tabs:
		if tab.key == key:
			return tab
	return null

# Builds the overlay's list of pages down the left, one large choice each, the one in focus on
# the sand with the moon at its side; a page it does not list is left off it.
func _build_choices() -> void:
	Widgets.clear(choices)
	_picks.clear()
	for tab: MenuTab in _tabs:
		if not tab.on_overlay:
			continue
		var pick: Button = Button.new()
		pick.text = tab.title
		pick.theme_type_variation = &"Choice"
		pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
		pick.focus_mode = Control.FOCUS_ALL
		pick.custom_minimum_size = CHOICE_SIZE
		pick.pressed.connect(open_page.bind(tab.key))
		pick.focus_entered.connect(_ride_spine.bind(pick))
		choices.add_child(pick)
		_picks[tab.key] = pick
	_choice(tr("Quit to Title"), _ask_quit.bind(true))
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
	pick.focus_entered.connect(_ride_spine.bind(pick))
	choices.add_child(pick)
	return pick

# Stands the spine beside the list, from its first choice down to its last, and its star at the
# choice in focus, whenever the list is laid out.
func _lay_spine() -> void:
	if choices.get_child_count() == 0:
		return
	var first: Control = choices.get_child(0) as Control
	var last: Control = choices.get_child(choices.get_child_count() - 1) as Control
	spine.position.y = choices.position.y + first.position.y
	spine.size.y = last.position.y + last.size.y - first.position.y
	var held: Control = get_viewport().gui_get_focus_owner()
	if held != null and held.get_parent() == choices:
		_ride_spine(held)
	pass

# Sends the spine's star to a choice of the list.
func _ride_spine(pick: Control) -> void:
	spine.ride_to(choices.position.y + pick.position.y + pick.size.y * 0.5 - spine.position.y)
	pass

# Names the journey over the list: where the party stands, who leads it, and how far it has come
# (its level and the time played).
func _name_journey() -> void:
	var run: SaveData = GameState.save_data
	if run == null or run.leader() == null:
		masthead.hide()
		return
	place.text = GameState.place_name()
	place.visible = not place.text.is_empty()
	dreamer.text = tr(run.leader().display_name)
	standing.text = tr("Level %d    %s") % [run.leader().level,
			Widgets.time_played(run.play_time)]
	pass

# Brings the overlay in: the list's choices one after another, its spine drawing itself.
func _arrive() -> void:
	var parts: Array[Control] = [masthead]
	for pick: Node in choices.get_children():
		parts.append(pick as Control)
	Widgets.arrive(parts)
	spine.draw_in()
	pass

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
		say(tr("The journey cannot be saved here."))
		return
	AudioManager.play_press(&"save")
	say(tr("Quick saved."))
	pass

# Loads the live journey's newest quick save, the menu open or not, and walks into it.
func _quick_load() -> void:
	if not may_open():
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


# Builds what the overlay shows at its bottom right: the Sora the party carries (SoraCounter),
# where the world's HUD shows it. The party's vitals are no longer here: they are on the HUD
# (Roberto, November 2026).
func _build_summary() -> void:
	Widgets.clear(summary)
	var run: SaveData = GameState.save_data
	if run == null:
		return
	var purse: SoraCounter = SoraCounter.of(run)
	purse.name = "Purse"
	summary.add_child(purse)
	pass

# Shows one whole page under its name, refreshes it from the run and gives it focus.
func _show_tab(key: StringName) -> void:
	var wanted: MenuTab = _find(key)
	if wanted == null:
		return
	for tab: MenuTab in _tabs:
		tab.visible = tab == wanted
	_current = wanted
	_last_key = wanted.key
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

# Closes the menu and goes out to the world, after a load; a page opened from a place in the
# world is left with nothing to come back to.
func _on_world_asked() -> void:
	_station = false
	close()
	SceneManager.go_to(SceneManager.WORLD)
	pass

# Closes the menu and goes back to the title.
func _on_title_asked() -> void:
	_station = false
	close()
	SceneManager.go_to(SceneManager.TITLE)
	pass
