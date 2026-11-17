class_name SaveBrowser
extends Control

# Every journey's saves, after Baldur's Gate 3's load screen: the journeys down the left, one for
# each Dreamer begun from New Game, the one played last first; down the right the journey in
# focus named the way the pause overlay names the one in play (where it last stood, its Dreamer
# in the name's own face, and its level and time played), then its saves, newest
# first, each with the picture taken as it was made, how it was made, where, at what level, after
# how long, and when. Pressing a save loads it, asking first over a
# run in play; the delete key deletes the save or the whole journey in focus, asking first. Where
# the run may be saved (`saving`, the pause menu's System page), a new save heads the live
# journey's list, made with the `picture` its host took before the menu showed. Where it is
# a screen of its own (`spread`, the title's Load Game), its two sides stand on the panels
# every screen stands on (Layout): the journeys on the left one, the saves on one wide panel.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal loaded()
signal backed()

# -------------------------------------------------------------------------------------------------

const ROW_HIGH: float = 120.0
const JOURNEY_HIGH: float = 96.0
const PICTURE_SIZE: Vector2 = Vector2(168.0, 96.0)
const LINE_ROOM: float = 16.0
const MONTHS: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep",
		"Oct", "Nov", "Dec"]

# -------------------------------------------------------------------------------------------------

@export var saving: bool = false
@export var offers_back: bool = false
@export var spread: bool = false

# -------------------------------------------------------------------------------------------------

@onready var journey_rows: VBoxContainer = %JourneyRows
@onready var save_rows: VBoxContainer = %SaveRows
@onready var masthead: VBoxContainer = %Masthead
@onready var place: Label = %Place
@onready var leader_line: FitLine = %Leader
@onready var standing: Label = %Standing
@onready var note: Label = %Note
@onready var load_key: PromptButton = %LoadKey
@onready var delete_key: PromptButton = %DeleteKey
@onready var back_key: PromptButton = %BackKey
@onready var confirm: ConfirmBox = %Confirm

var picture: Image = null

var _journey: String = ""
var _journey_pips: Dictionary[String, Button] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Lists every journey afresh and opens the live one's saves, or the one played last.
func open() -> void:
	confirm.dismiss()
	var named: PackedStringArray = SaveManager.journeys()
	var live: String = _live_journey()
	if saving and GameState.save_data != null:
		_journey = live
	elif named.has(_journey):
		pass
	else:
		_journey = named[0] if not named.is_empty() else ""
	_build_journeys()
	_build_saves()
	_name_keys()
	pass

# Puts the focus on the first entry of the open journey's list, or on its row.
func take_focus() -> void:
	var first: Button = _first_entry()
	if first != null:
		first.grab_focus()
	elif _journey_pips.has(_journey):
		_journey_pips[_journey].grab_focus()
	pass

# Whether anything is listed at all.
func is_empty() -> bool:
	return _journey_pips.is_empty()

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the clickable keys along the foot, Back among them where the host wants it.
func _ready() -> void:
	if spread:
		_spread_over_panels()
	load_key.pressed.connect(_press_focused)
	delete_key.pressed.connect(_delete_focused)
	back_key.pressed.connect(func() -> void: backed.emit())
	back_key.visible = offers_back
	AudioManager.give_sound(back_key, &"back")
	masthead.resized.connect(func() -> void:
			leader_line.fit(leader_line.words, masthead.size.x))
	pass

# The delete key asks to delete the save or the journey in focus.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or confirm.visible:
		return
	if Settings.fresh_press(event, &"feature"):
		get_viewport().set_input_as_handled()
		_delete_focused()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Takes the two sides out of the row they share and lays each over its panel (Layout): the
# journeys on the left one, under where the screen's name stands, the saves on the wide one.
func _spread_over_panels() -> void:
	var row: Control = get_node(^"Split") as Control
	var left: Control = row.get_node(^"Left") as Control
	var right: Control = row.get_node(^"Right") as Control
	for side: Control in [left, right]:
		row.remove_child(side)
		add_child(side)
		move_child(side, 0)
	Layout.fit(left, Layout.Slot.LEFT, true)
	Layout.fit(right, Layout.Slot.WIDE, true)
	row.hide()
	pass

# The journey of the run in play, or empty with none.
func _live_journey() -> String:
	return GameState.save_data.journey if GameState.save_data != null else ""

# Rebuilds the journey rows down the left: every journey with a save, the one played last first,
# and, where the run may be saved, the live one even before its first save.
func _build_journeys() -> void:
	Widgets.clear(journey_rows)
	_journey_pips.clear()
	var grouped: Dictionary[String, Array] = {}
	for entry: SaveEntry in SaveManager.entries():
		grouped.get_or_add(entry.journey, []).append(entry)
	var live: String = _live_journey()
	if saving and GameState.save_data != null and not grouped.has(live):
		var pip: Button = _journey_row(live, [])
		journey_rows.add_child(pip)
		_journey_pips[live] = pip
	for journey: String in grouped:
		var listed: Array[SaveEntry] = []
		listed.assign(grouped[journey])
		var pip: Button = _journey_row(journey, listed)
		journey_rows.add_child(pip)
		_journey_pips[journey] = pip
	_chain(journey_rows.get_children())
	_mark_journeys()
	pass

# One journey's row: who leads it, their level and how many saves it holds, and when it was
# last played. Focusing it opens its saves on the right.
func _journey_row(journey: String, listed: Array[SaveEntry]) -> Button:
	var newest: SaveEntry = listed[0] if not listed.is_empty() else null
	var lines: PackedStringArray = []
	if newest == null:
		var run: SaveData = GameState.save_data
		lines.append(run.leader().display_name if run.leader() != null else tr("nobody"))
		lines.append(tr("Level %d") % run.leader().level)
		lines.append(tr("Not saved yet"))
	else:
		lines.append(newest.leader)
		var count: String = tr("1 save") if listed.size() == 1 \
				else tr("%d saves") % listed.size()
		lines.append(tr("Level %d    %s") % [newest.level, count])
		lines.append(tr("Last played %s") % _when(newest))
	var row: Button = _row(lines, JOURNEY_HIGH, null)
	row.set_meta(&"journey", journey)
	row.focus_entered.connect(_open_journey.bind(journey))
	row.pressed.connect(take_focus)
	return row

# Opens a journey's saves on the right, marking its row.
func _open_journey(journey: String) -> void:
	if journey == _journey:
		return
	_journey = journey
	_build_saves()
	_mark_journeys()
	pass

# Marks the open journey's row in bold.
func _mark_journeys() -> void:
	for journey: String in _journey_pips:
		var called: Label = _journey_pips[journey].find_child("Line0", true, false) as Label
		if called != null:
			called.theme_type_variation = &"Heading" if journey == _journey else &"Strong"
	pass

# Rebuilds the open journey's saves down the right, newest first, under a new save where the run
# may be saved; every entry leads left to the journey's row.
func _build_saves() -> void:
	Widgets.clear(save_rows)
	var listed: Array[SaveEntry] = []
	if not _journey.is_empty():
		listed = SaveManager.entries(_journey)
	var live: bool = saving and GameState.save_data != null and _journey == _live_journey()
	_name_journey(listed[0] if not listed.is_empty() else null, live)
	if live:
		var fresh: Button = Button.new()
		fresh.text = tr("New Save")
		fresh.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		fresh.custom_minimum_size = Vector2(0.0, JOURNEY_HIGH * 0.5)
		fresh.focus_mode = Control.FOCUS_ALL
		fresh.disabled = not GameState.can_save()
		fresh.pressed.connect(_on_new_save)
		AudioManager.give_sound(fresh, AudioManager.SILENT)
		save_rows.add_child(fresh)
	for entry: SaveEntry in listed:
		save_rows.add_child(_save_row(entry))
	_chain(save_rows.get_children())
	var back: Button = _journey_pips.get(_journey, null)
	for child: Node in save_rows.get_children():
		var entry_pip: Button = child as Button
		if entry_pip != null and back != null:
			entry_pip.focus_neighbor_left = entry_pip.get_path_to(back)
	var first: Button = _first_entry()
	for journey: String in _journey_pips:
		var pip: Button = _journey_pips[journey]
		pip.focus_neighbor_right = pip.get_path_to(first) if first != null else NodePath(".")
	note.text = ""
	pass

# Names the open journey over its saves, as the pause overlay names the one in play: where its
# newest save was made, its Dreamer as large as the column allows, and its level and time
# played; the live run's own when it has no save yet.
func _name_journey(newest: SaveEntry, live: bool) -> void:
	var run: SaveData = GameState.save_data
	masthead.visible = newest != null or live
	if not masthead.visible:
		return
	place.text = newest.place if newest != null else GameState.place_name()
	place.visible = not place.text.is_empty()
	leader_line.fit(newest.leader if newest != null else run.leader().display_name,
			masthead.size.x)
	standing.text = tr("Level %d    %s") % [newest.level if newest != null
			else run.leader().level, Widgets.time_played(newest.play_time if newest != null
			else run.play_time)]
	pass

# One save's row: the picture taken as it was made, then how it was made and where, the level
# and the time played, and when.
func _save_row(entry: SaveEntry) -> Button:
	var lines: PackedStringArray = [
		"%s    %s" % [tr(SaveEntry.NAMES[entry.kind]), entry.place if not entry.place.is_empty()
				else tr("Somewhere")],
		tr("Level %d    %s") % [entry.level, Widgets.time_played(entry.play_time)],
		_when(entry) if entry.readable else tr("This save could not be read"),
	]
	var row: Button = _row(lines, ROW_HIGH, SaveManager.picture_of(entry))
	row.set_meta(&"entry", entry)
	row.disabled = not entry.playable()
	row.pressed.connect(_on_entry.bind(entry))
	AudioManager.give_sound(row, AudioManager.SILENT)
	return row

# A row button of up to three lines (a heading, a detail and a note), behind a picture when one
# is given, turning over onto the sand while it holds the focus (which the pointer coming over it
# gives it, HoverFocus, so the keys along the foot act on what the pointer is on).
func _row(lines: PackedStringArray, high: float, shot: Texture2D) -> Button:
	var row: Button = Button.new()
	row.theme_type_variation = &"Row"
	row.focus_mode = Control.FOCUS_ALL
	row.custom_minimum_size = Vector2(0.0, high)
	Widgets.sand_on_focus(row)
	var split: HBoxContainer = HBoxContainer.new()
	split.set_anchors_preset(Control.PRESET_FULL_RECT)
	split.offset_left = 12.0
	split.offset_right = -12.0
	split.add_theme_constant_override(&"separation", 16)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(split)
	if high >= ROW_HIGH:
		var frame: PanelContainer = PanelContainer.new()
		frame.theme_type_variation = &"Frame"
		frame.custom_minimum_size = PICTURE_SIZE
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var view: TextureRect = TextureRect.new()
		view.texture = shot
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		view.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(view)
		split.add_child(frame)
	var words: VBoxContainer = VBoxContainer.new()
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	split.add_child(words)
	var styles: Array[StringName] = [&"Strong", &"Detail", &"Note"]
	for index: int in range(lines.size()):
		var line: Label = Widgets.text_in(lines[index], styles[mini(index, styles.size() - 1)])
		line.name = "Line%d" % index
		line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.custom_minimum_size.x = LINE_ROOM
		words.add_child(line)
	return row

# Chains a list's buttons up and down in order, so stepping walks the whole list whatever its
# scroll hides, and stops at either end.
func _chain(nodes: Array[Node]) -> void:
	var pips: Array[Button] = []
	for node: Node in nodes:
		if node is Button:
			pips.append(node as Button)
	for index: int in range(pips.size()):
		var above: Button = pips[maxi(index - 1, 0)]
		var below: Button = pips[mini(index + 1, pips.size() - 1)]
		pips[index].focus_neighbor_top = pips[index].get_path_to(above)
		pips[index].focus_neighbor_bottom = pips[index].get_path_to(below)
	pass

# The first entry of the open journey's list that can take the focus, or null.
func _first_entry() -> Button:
	for child: Node in save_rows.get_children():
		var pip: Button = child as Button
		if pip != null and pip.focus_mode != Control.FOCUS_NONE:
			return pip
	return null

# Names the keys along the foot, which keep themselves named for the device in hand.
func _name_keys() -> void:
	load_key.name_key(&"ui_accept", tr("Load"))
	delete_key.name_key(&"feature", tr("Delete"))
	back_key.name_key(&"cancel", tr("Back"))
	pass

# -------------------------------------------------------------------------------------------------

# Makes a new save of the live run, with the picture its host took, and lists it.
func _on_new_save() -> void:
	var made: SaveEntry = GameState.save_game(SaveEntry.Kind.MANUAL, picture)
	if made == null:
		AudioManager.play_press(&"refuse")
		note.text = tr("Save failed.")
		return
	AudioManager.play_press(&"save")
	_journey = made.journey
	_build_journeys()
	_build_saves()
	note.text = tr("Saved.")
	var row: Button = _row_of(made.path)
	if row != null:
		row.grab_focus()
	pass

# Loads a save on its press, asking first over a run in play.
func _on_entry(entry: SaveEntry) -> void:
	if not entry.playable():
		AudioManager.play_press(&"refuse")
		return
	if saving and GameState.save_data != null:
		confirm.ask(tr("Load this save?"), tr("Anything since your last save is lost."),
				tr("Load"), _load.bind(entry))
		return
	_load(entry)
	pass

# Loads a save and says so, or that it could not be read.
func _load(entry: SaveEntry) -> void:
	if not GameState.load_save(entry.path):
		note.text = tr("That save could not be read.")
		AudioManager.play_press(&"refuse")
		return
	AudioManager.play_press(&"start")
	loaded.emit()
	pass

# Presses whatever holds the focus in the lists, for the clickable load key.
func _press_focused() -> void:
	var focused: Button = get_viewport().gui_get_focus_owner() as Button
	if focused != null and is_ancestor_of(focused) and not focused.disabled:
		focused.pressed.emit()
	pass

# Asks to delete the save or the journey in focus.
func _delete_focused() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == null or not is_ancestor_of(focused):
		return
	if focused.has_meta(&"entry"):
		confirm.ask(tr("Delete this save?"), tr("It cannot be brought back."), tr("Delete"),
				_delete.bind(focused.get_meta(&"entry") as SaveEntry))
	elif focused.has_meta(&"journey") and _journey_has_saves(str(focused.get_meta(&"journey"))):
		confirm.ask(tr("Delete this whole journey?"), tr("Every one of its saves is lost."),
				tr("Delete"), _delete_journey.bind(str(focused.get_meta(&"journey"))))
	pass

# Whether a journey has any save on disk.
func _journey_has_saves(journey: String) -> bool:
	return not journey.is_empty() and not SaveManager.entries(journey).is_empty()

# Deletes a save and lists the journey again, the focus on the row that took its place.
func _delete(entry: SaveEntry) -> void:
	var spot: int = maxi(_row_index(entry.path), 0)
	SaveManager.delete(entry.path)
	AudioManager.play_press(&"unequip")
	open()
	var rows: Array[Node] = save_rows.get_children()
	if not rows.is_empty():
		(rows[mini(spot, rows.size() - 1)] as Button).grab_focus()
	elif _journey_pips.has(_journey):
		_journey_pips[_journey].grab_focus()
	else:
		take_focus()
	pass

# Deletes a whole journey and lists what is left.
func _delete_journey(journey: String) -> void:
	SaveManager.delete_journey(journey)
	AudioManager.play_press(&"unequip")
	_journey = ""
	open()
	if not _journey_pips.is_empty():
		_journey_pips[_journey_pips.keys()[0]].grab_focus()
	pass

# The row of the save at a path, or null.
func _row_of(path: String) -> Button:
	var spot: int = _row_index(path)
	return save_rows.get_child(spot) as Button if spot >= 0 else null

# Where the row of the save at a path sits in the list, or -1.
func _row_index(path: String) -> int:
	for index: int in range(save_rows.get_child_count()):
		var child: Node = save_rows.get_child(index)
		if child.has_meta(&"entry") and (child.get_meta(&"entry") as SaveEntry).path == path:
			return index
	return -1

# -------------------------------------------------------------------------------------------------

# When a save was made, in the player's own time: the day, the month and the year, and the hour.
func _when(entry: SaveEntry) -> String:
	var bias: int = int(Time.get_time_zone_from_system().get("bias", 0))
	var at: Dictionary = Time.get_datetime_dict_from_unix_time(
			floori(float(entry.saved_at) / 1000.0) + bias * 60)
	return tr("%d %s %d, %02d:%02d") % [int(at["day"]), tr(MONTHS[int(at["month"]) - 1]),
			int(at["year"]), int(at["hour"]), int(at["minute"])]
