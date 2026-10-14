extends CanvasLayer

# The pause menu, after Elden Ring's: pause opens an overlay over the world, whose air goes on
# moving (its tide, its wind, everyone's idling) while the party and every pack are held still
# (`shown`, which the overworld answers), dark at both sides: the pages listed down the left,
# then quitting to the title or the desktop, and the marching party in the middle of the right,
# under its name and level, the Sora it carries at its foot (the one place the Sora is shown
# outside a shop; Roberto, October 2026). The dark is drawn on: the night's chart
# stands behind the list (SkyChart), whose journey is named above it (where the party stands,
# who leads it, how far it has come), and a star rides the spine beside the list to the choice
# in focus (Hairline). A docked page (Party, Inventory, Journal) takes the overlay's left side in
# place of the list, the world running on; only its right panel, opened from it, pauses the game
# and covers the right side. The Map and
# System pages cover the screen whole and pause it; the map key opens the Map from anywhere and
# closes it again. Behind the System page the night's chart stands cropped into the corner below
# and right of everything on it (`%PageChart`), so the page's black is never empty; the Map has
# the world's own picture. The rule under a page's name is as wide as what stands under it: a
# docked page's column (MenuTab.column_wide()), a whole page's width between its margins. Back
# steps out one layer at a time; pause closes it all from anywhere. The settings window opens
# over any of it. The quick save and quick load keys answer here too, the menu open or not, and a
# line at the top says what they did.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal shown(open: bool)

# -------------------------------------------------------------------------------------------------

enum Layer { CLOSED, OVERLAY, DOCK, PANEL, PAGE }

const HOME_PAGE: StringName = &"system"
const MAP_PAGE: StringName = &"map"
const TOAST_TIME: float = 2.0
const CHOICE_SIZE: Vector2 = Vector2(320.0, 56.0)
const MEMBER_FACE: float = 72.0
const MEMBER_LINES: float = 212.0
const MEMBER_GAP: int = 12
const LINE_GAP: int = 3
const COIN_SIDE: float = 18.0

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
@onready var page_chart: SkyChart = %PageChart

var active: bool = false
var layer_shown: Layer = Layer.CLOSED

var snapshot: Image = null

var _tabs: Array[MenuTab] = []
var _picks: Dictionary[StringName, Button] = {}
var _current: MenuTab = null
var _return_dock: MenuTab = null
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
	layer_shown = Layer.PAGE
	overlay.hide()
	page.show()
	_hold(true)
	_show_tab(wanted.key)
	page_chart.visible = wanted.key == HOME_PAGE
	page_rule.size.x = root.size.x - page_rule.position.x * 2.0
	page_rule.draw_in()
	pass

# Steps back one layer: from a panel to its page, from a page to the overlay, or to the docked
# page and panel it was opened from (the web of principia from the Party page).
func back() -> void:
	if layer_shown == Layer.PANEL:
		_close_panel()
	elif layer_shown == Layer.PAGE and _return_dock != null:
		var dock_tab: MenuTab = _return_dock
		_return_dock = null
		_open_dock(dock_tab)
		_on_panel_wanted(true, dock_tab)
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
			tab.page_wanted.connect(_on_page_wanted.bind(tab))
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
	if event.is_action_pressed(&"map") and not settings_window.visible and not confirm.visible:
		get_viewport().set_input_as_handled()
		if current() != null and current().key == MAP_PAGE:
			close()
		elif may_open() and not GameState.in_battle():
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
	_return_dock = null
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
	dock_rule.hide()
	masthead.show()
	spine.show()
	chart.show()
	_hold(false)
	_build_summary()
	_name_journey()
	if _quit_title != null:
		_quit_title.disabled = GameState.in_battle()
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

# A page asking for another to open in its place: the web of principia, from the Party page, on
# whoever that page shows; back then returns to it.
func _on_page_wanted(key: StringName, from: MenuTab) -> void:
	var wanted: MenuTab = _find(key)
	if wanted == null:
		return
	if wanted is WebTab and from is SheetTab:
		(wanted as WebTab).show_member((from as SheetTab).shown())
	_return_dock = from if from.docked else null
	if layer_shown == Layer.PANEL and _current != null:
		_current.close_panel()
	open_page(key)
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

# Names the keys along the foot: the one given and what it does, then pause closing it all.
func _name_keys(row: HBoxContainer, action: StringName, does: String) -> void:
	Widgets.prompt_row(row, [PackedStringArray([String(action), does]),
			PackedStringArray(["pause", tr("closes")])])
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
		pick.focus_entered.connect(_ride_spine.bind(pick))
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
# (its level, its difficulty and the time played).
func _name_journey() -> void:
	var run: SaveData = GameState.save_data
	if run == null or run.leader() == null:
		masthead.hide()
		return
	place.text = GameState.place_name()
	place.visible = not place.text.is_empty()
	dreamer.text = tr(run.leader().display_name)
	standing.text = tr("Level %d    %s    %s") % [run.party_level(),
			tr(SaveData.MODES[run.difficulty]), Widgets.time_played(run.play_time)]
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
		say(tr("A battle cannot be saved.") if GameState.in_battle()
				else tr("The journey cannot be saved here."))
		return
	AudioManager.play_press(&"save")
	say(tr("Quick saved."))
	pass

# Loads the live journey's newest quick save, the menu open or not, and walks into it.
func _quick_load() -> void:
	if not may_open() or GameState.in_battle():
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


# Builds the overlay's right side, which stands in the middle of its height: "Party" where a
# hairline sets out and the party's level where it ends, the row as wide as what stands under
# it, then every marcher with their four pools, and the Sora the party carries.
func _build_summary() -> void:
	Widgets.clear(summary)
	var run: SaveData = GameState.save_data
	if run == null:
		return
	var head: HBoxContainer = HBoxContainer.new()
	head.custom_minimum_size = Vector2(MEMBER_LINES + float(MEMBER_GAP) + MEMBER_FACE, 0.0)
	head.size_flags_horizontal = Control.SIZE_SHRINK_END
	head.add_theme_constant_override(&"separation", MEMBER_GAP)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_summary_word(tr("Party")))
	var rule: Hairline = Hairline.new()
	rule.start = Hairline.End.STAR
	rule.finish = Hairline.End.TICK
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rule.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(rule)
	head.add_child(_summary_word(tr("Level %d") % run.party_level()))
	summary.add_child(head)
	rule.draw_in()
	for one: Character in run.party():
		summary.add_child(_member(one))
	var purse: HBoxContainer = HBoxContainer.new()
	purse.name = "Purse"
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.add_theme_constant_override(&"separation", MEMBER_GAP)
	purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	purse.add_child(Badge.of(Palette.SORA, COIN_SIDE))
	var held: Label = Widgets.text_in(tr("%d Sora") % run.inventory.currency, &"Strong")
	held.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	purse.add_child(held)
	summary.add_child(purse)
	pass

# One small word of the overlay's summary, in capitals, already in the player's language.
func _summary_word(text: String) -> Label:
	var word: Label = Widgets.text_in(text, &"Kicker")
	word.uppercase = true
	word.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return word

# One marcher on the overlay, as their card reads in a fight: their name, then their four pools
# a line each (PoolLine) — Life as it was left, Guard and Power whole, as every fight finds them,
# and Essence as it was left — beside their portrait.
func _member(one: Character) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override(&"separation", MEMBER_GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines: VBoxContainer = VBoxContainer.new()
	lines.custom_minimum_size = Vector2(MEMBER_LINES, 0.0)
	lines.add_theme_constant_override(&"separation", LINE_GAP)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var called: Label = Widgets.text_in(tr(one.display_name), &"Strong")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(called)
	var whole: Vitals = one.vitals()
	var held: Dictionary[Vitals.Pool, Vector2i] = {
		Vitals.Pool.LIFE: Vector2i(whole.life, one.pool_left(Vitals.Pool.LIFE)),
		Vitals.Pool.GUARD: Vector2i(whole.guard, one.pool_left(Vitals.Pool.GUARD)),
		Vitals.Pool.POWER: Vector2i(whole.power, one.pool_left(Vitals.Pool.POWER)),
		Vitals.Pool.ESSENCE: Vector2i(whole.essence, one.pool_left(Vitals.Pool.ESSENCE)),
	}
	for pool: Vitals.Pool in PartyCards.POOLS:
		var line: PoolLine = PoolLine.of(pool)
		lines.add_child(line)
		line.show_count(held[pool].x, held[pool].y)
	row.add_child(lines)
	var face: TextureRect = TextureRect.new()
	face.texture = one.portrait_image()
	face.custom_minimum_size = Vector2.ONE * MEMBER_FACE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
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
