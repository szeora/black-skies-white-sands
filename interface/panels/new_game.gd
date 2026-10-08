class_name NewGamePanel
extends Control

# The new-game page: on the left a few questions under small words, on the right the Dreamer
# they make, shown the way the Party page shows a Character (CharacterProfile): their model in
# the body and the class chosen, their name as it is typed with a constellation of its own once
# it has stood a moment, their tags, and every attribute over the pool it feeds. Under the
# figures the pane writes out what the option in focus gives, as its card would (RulesText):
# the Dreamer's own Passives, a class's Skills, an archetype's Passive and Skill, with the key
# that chooses it beside its name while it is not the one chosen.
#
# It asks little at a time, so that someone who has just opened the game can start it: a name
# (one is suggested, and typing replaces it), a body, one of four classes, an archetype and a
# difficulty with what it costs. **An answer is chosen only by pressing it** (the accept key,
# a click; Roberto, October 2026): the keys and the pointer walk the options freely, the pane
# describing whatever they rest on, and nothing chosen changes until a press. What is chosen
# is underlined (Picked), as an open tab is. Up and down land on what is already chosen in the
# next row. **Any class can follow any archetype**, which the page says beside the heading: the
# archetypes are shown six at a time, a tab to each class they come from, and `focus_left` and
# `focus_right` (or a click on a tab) turn the six on show; choosing a class keeps the archetype
# chosen. A place is kept under Body for the customisation of the Dreamer's look, which does
# not exist yet.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal begun(dreamer: Character, difficulty: SaveData.Difficulty)
signal dropped()

# -------------------------------------------------------------------------------------------------

const FACES: Array[String] = ["res://assets/textures/portraits/player_male_portrait.png",
		"res://assets/textures/portraits/player_female_portrait.png"]
const FACE_SIZE: Vector2 = Vector2(96.0, 96.0)
const PIP_HIGH: float = 48.0
const TOLD_SIZES: Array[int] = [18, 17, 16, 15, 14]
const TOLD_GAP: int = 16
const SUGGESTED: StringName = &"dreamer"
const PICKED: StringName = &"Picked"
const PORTRAIT: StringName = &"Portrait"
const PORTRAIT_PICKED: StringName = &"PortraitPicked"

# -------------------------------------------------------------------------------------------------

@onready var called: LineEdit = %Called
@onready var faces: HBoxContainer = %Faces
@onready var kinds: HBoxContainer = %Kinds
@onready var families: HBoxContainer = %Families
@onready var paths: GridContainer = %Paths
@onready var free_note: Label = %Free
@onready var modes: HBoxContainer = %Modes
@onready var mode: Label = %Mode
@onready var begin: Button = %Begin
@onready var back: PromptButton = %Back
@onready var profile: CharacterProfile = %Profile
@onready var rule: Hairline = %Rule

var told_kind: Label = null
var told_name: Label = null
var told_hint: HBoxContainer = null
var told_words: RichTextLabel = null

var _kind: Vocation = null
var _family: Vocation = null
var _path: Archetype = null
var _face: Texture2D = null
var _mode: SaveData.Difficulty = SaveData.Difficulty.TWILIGHT
var _described: Resource = null
var _gives: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the page on a fresh Dreamer: the suggested name, the first body, the first class with
# the first of its own archetypes, and Twilight; the name holds the focus, chosen whole, so
# typing replaces it.
func open() -> void:
	var suggested: Character = Character.template(SUGGESTED)
	called.text = suggested.display_name if suggested != null else ""
	_mode = SaveData.Difficulty.TWILIGHT
	_build()
	show()
	rule.draw_in()
	profile.arrive()
	called.grab_focus()
	called.select_all()
	pass

# Chooses a body, by its portrait.
func pick_face(one: Texture2D) -> void:
	_face = one
	_described = null
	_refresh()
	pass

# Chooses a class, keeping the archetype chosen: any class can follow any archetype.
func pick_kind(one: Vocation) -> void:
	_kind = one
	_described = one
	_refresh()
	pass

# Chooses an archetype, of whichever class it comes from.
func pick_path(one: Archetype) -> void:
	_path = one
	_described = one
	_refresh()
	pass

# Chooses a difficulty, and says what it costs.
func pick_mode(index: int) -> void:
	_mode = index as SaveData.Difficulty
	_refresh()
	pass

# Turns the six archetypes on show to those of the next class (or the one before, -1), choosing
# nothing; a focus that was on one of them moves to its place among the new six.
func turn_family(step: int) -> void:
	var roll: Array[Vocation] = GameState.vocations()
	if roll.is_empty():
		return
	show_family(roll[posmod(roll.find(_family) + step, roll.size())])
	pass

# Shows the six archetypes of one class, choosing nothing.
func show_family(one: Vocation) -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	var spot: int = focused.get_index() if focused != null and focused.get_parent() == paths \
			else -1
	_family = one
	_show_paths()
	_refresh()
	if spot >= 0 and paths.get_child_count() > 0:
		(paths.get_child(mini(spot, paths.get_child_count() - 1)) as Control).grab_focus()
	pass

# The class whose six archetypes are on show.
func family_shown() -> Vocation:
	return _family

# What the pane under the profile's figures describes: a class, an archetype, or null for the
# Dreamer's race.
func described() -> Resource:
	return _described

# Whether a button of the page holds the answer of its row.
func picked(pip: Control) -> bool:
	return pip.theme_type_variation in [PICKED, PORTRAIT_PICKED]

# The Dreamer the answers make so far.
func made() -> Character:
	return Character.dreamer(called.text.strip_edges(), _kind, _path, _face, _gender(),
			GameState.dreamer())

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the name field and the buttons, names the keys of those that have one, and lays the
# lines the pane writes an option out in under the profile's figures. Keeps its focus alive
# (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(self)
	called.text_changed.connect(func(_text: String) -> void: _refresh())
	called.text_submitted.connect(func(_text: String) -> void: _on_named())
	called.focus_entered.connect(_describe.bind(null))
	begin.pressed.connect(_on_begin)
	back.pressed.connect(func() -> void: dropped.emit())
	back.name_key(&"cancel", tr("Back"))
	AudioManager.give_sound(back, &"back")
	told_kind = Widgets.text_in("", &"Kicker")
	told_kind.uppercase = true
	var head: HBoxContainer = HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override(&"separation", TOLD_GAP)
	told_name = Widgets.text_in("", &"Name")
	head.add_child(told_name)
	told_hint = HBoxContainer.new()
	told_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	told_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Widgets.prompt_row(told_hint, [PackedStringArray(["ui_accept", tr("chooses")])])
	head.add_child(told_hint)
	told_words = RichTextLabel.new()
	told_words.bbcode_enabled = true
	told_words.fit_content = true
	told_words.scroll_active = false
	told_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	told_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	told_words.theme_type_variation = &"CardText"
	for part: Control in [told_kind, told_name, told_words]:
		part.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	for part: Control in [told_kind, head, told_words]:
		profile.aside.add_child(part)
	profile.aside.resized.connect(_fit_told)
	hide()
	pass

# The keys that turn the archetypes on show to another class's, from anywhere on the page but
# the name field, which takes them as letters.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for step: int in [-1, 1]:
		if event.is_action_pressed(&"focus_left" if step < 0 else &"focus_right"):
			get_viewport().set_input_as_handled()
			AudioManager.play_press(AudioManager.PAGE_SOUND)
			turn_family(step)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds the bodies, the classes, the tabs of the archetypes and the difficulties, and chooses
# the first body, the first class and the first of its own archetypes.
func _build() -> void:
	Widgets.clear(faces)
	Widgets.clear(kinds)
	Widgets.clear(families)
	Widgets.clear(modes)
	_face = load(FACES[0]) as Texture2D
	for path: String in FACES:
		var art: Texture2D = load(path) as Texture2D
		var pip: Button = _pip(faces, "", pick_face.bind(art), _describe.bind(null))
		pip.theme_type_variation = PORTRAIT
		pip.custom_minimum_size = FACE_SIZE
		pip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pip.icon = art
		pip.expand_icon = true
	var roll: Array[Vocation] = GameState.vocations()
	families.add_child(Widgets.action_cap(&"focus_left"))
	for one: Vocation in roll:
		_pip(kinds, one.display_name, pick_kind.bind(one), _describe.bind(one))
		var tab: Button = Button.new()
		tab.text = one.display_name
		tab.focus_mode = Control.FOCUS_NONE
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.pressed.connect(show_family.bind(one))
		AudioManager.give_sound(tab, AudioManager.PAGE_SOUND)
		families.add_child(tab)
	families.add_child(Widgets.action_cap(&"focus_right"))
	for index: int in range(SaveData.MODES.size()):
		_pip(modes, SaveData.MODES[index], pick_mode.bind(index), Callable())
	_kind = roll.front() if not roll.is_empty() else null
	_family = _kind
	_path = _first_path(_kind)
	_described = null
	_show_paths()
	_refresh()
	pass

# Lays out the six archetypes of the class on show.
func _show_paths() -> void:
	Widgets.clear(paths)
	if _family == null:
		return
	for path: Archetype in GameState.archetypes(_family):
		_pip(paths, path.display_name, pick_path.bind(path), _describe.bind(path))
	pass

# Repaints the page: what is chosen underlined in every row and the class on show among the
# tabs, what the difficulty costs, the way the keys walk from row to row, the Dreamer the
# answers make on the right and what the option in focus gives; and lets the journey begin
# once there is a name.
func _refresh() -> void:
	for pip: Node in faces.get_children():
		(pip as Button).theme_type_variation = PORTRAIT_PICKED if (pip as Button).icon == _face \
				else PORTRAIT
	_light(kinds, _kind.display_name if _kind != null else "")
	_light(paths, _path.display_name if _path != null else "")
	_light(modes, SaveData.MODES[_mode])
	for tab: Node in families.get_children():
		if tab is Button:
			(tab as Button).theme_type_variation = &"PocketOn" \
					if _family != null and (tab as Button).text == _family.display_name \
					else &"PocketOff"
	mode.text = tr(SaveData.MODE_LINES[_mode])
	begin.disabled = called.text.strip_edges().is_empty() or _kind == null or _path == null
	begin.focus_mode = Control.FOCUS_NONE if begin.disabled else Control.FOCUS_ALL
	_wire()
	if _kind != null and _path != null:
		profile.show_character(made())
	_write_told()
	pass

# Turns the pane's account to what the focus has come to: a class, an archetype, or the
# Dreamer's race for anything else that tells of them (the name, a body).
func _describe(about: Resource) -> void:
	_described = about
	_write_told()
	pass

# Writes out, under the profile's figures, what is described gives, as its card would, with the
# key that chooses it beside its name while it is not the one chosen.
func _write_told() -> void:
	var race: Race = GameState.dreamer()
	var chosen: bool = true
	if _described is Vocation:
		var kind: Vocation = _described as Vocation
		_say(tr("Class"), tr(kind.display_name), RulesText.of_class(kind))
		chosen = kind == _kind
	elif _described is Archetype:
		var path: Archetype = _described as Archetype
		_say(tr("Archetype"), tr(path.display_name), RulesText.of_archetype(path))
		chosen = path == _path
	elif race != null:
		_say(tr("Race"), tr(race.display_name), RulesText.of_race(race))
	told_hint.visible = not chosen
	pass

# Sets the three lines of the pane's account: what kind of thing it is, its name, and what it
# gives.
func _say(kind: String, named: String, gives: String) -> void:
	told_kind.text = kind
	told_name.text = named
	_gives = gives
	_fit_told()
	pass

# Writes what an option gives at the largest size at which it ends before the Dreamer's name
# (CharacterProfile.aside_room()), as a card's back fits its own words.
func _fit_told() -> void:
	var room: float = profile.aside_room() - told_words.position.y
	for points: int in TOLD_SIZES:
		told_words.text = "[font_size=%d]%s[/font_size]" % [points, _gives]
		if room <= 0.0 or told_words.get_content_height() <= room:
			break
	pass

# Sets where the keys go from every control: up and down from row to row, onto whatever is
# chosen there; left and right along a row, the six archetypes one row to the keys though they
# stand in two.
func _wire() -> void:
	var face_on: Control = _lit(faces)
	var kind_on: Control = _lit(kinds)
	var path_on: Control = _lit(paths)
	var mode_on: Control = _lit(modes)
	var last: Control = begin if not begin.disabled else back
	_join(called, called, face_on)
	_chain(faces, called, kind_on)
	_chain(kinds, face_on, path_on)
	_chain(paths, kind_on, mode_on)
	_chain(modes, path_on, last)
	_join(begin, mode_on, begin)
	_join(back, mode_on, back)
	begin.focus_neighbor_left = begin.get_path_to(begin)
	begin.focus_neighbor_right = begin.get_path_to(back)
	back.focus_neighbor_left = back.get_path_to(last)
	back.focus_neighbor_right = back.get_path_to(back)
	pass

# Joins one control to what stands over it and under it.
func _join(part: Control, over: Control, under: Control) -> void:
	if over != null:
		part.focus_neighbor_top = part.get_path_to(over)
	if under != null:
		part.focus_neighbor_bottom = part.get_path_to(under)
	pass

# Joins every button of a row to what stands over and under the row, and to the buttons either
# side of it, the ends of the row stopping the keys.
func _chain(nest: Container, over: Control, under: Control) -> void:
	var row: Array[Node] = nest.get_children()
	for index: int in range(row.size()):
		var pip: Control = row[index] as Control
		_join(pip, over, under)
		pip.focus_neighbor_left = pip.get_path_to(row[maxi(index - 1, 0)])
		pip.focus_neighbor_right = pip.get_path_to(row[mini(index + 1, row.size() - 1)])
	pass

# The button of a row that holds its answer; the first, should none be on show (an archetype
# of another class's six).
func _lit(nest: Container) -> Control:
	for pip: Node in nest.get_children():
		if picked(pip as Control):
			return pip as Control
	return nest.get_child(0) as Control if nest.get_child_count() > 0 else null

# The Dreamer's gender, which follows the body picked: the first is the man's.
func _gender() -> Character.Gender:
	return Character.Gender.MALE if _face != null and _face.resource_path == FACES[0] \
			else Character.Gender.FEMALE

# The first of a class's own archetypes.
func _first_path(one: Vocation) -> Archetype:
	var own: Array[Archetype] = GameState.archetypes(one) if one != null else []
	return own.front() if not own.is_empty() else null

# A name was entered: on to the button that begins, when there is a name to begin with.
func _on_named() -> void:
	if not begin.disabled:
		begin.grab_focus()
	pass

# Builds the Dreamer and hands them out to start the journey.
func _on_begin() -> void:
	if begin.disabled:
		return
	begun.emit(made(), _mode)
	pass

# -------------------------------------------------------------------------------------------------

# One option in a row, sharing the row's width: a press chooses it, and the focus coming to it
# has the pane describe what it would give.
func _pip(nest: Container, text: String, chosen: Callable, told: Callable) -> Button:
	var pip: Button = Button.new()
	pip.text = text
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = Vector2(0.0, PIP_HIGH)
	pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pip.clip_text = true
	pip.pressed.connect(chosen)
	if told.is_valid():
		pip.focus_entered.connect(told)
	nest.add_child(pip)
	return pip

# Underlines the button of a row that holds its answer, and lets the rest be.
func _light(nest: Container, chosen: String) -> void:
	for pip: Node in nest.get_children():
		(pip as Button).theme_type_variation = PICKED if (pip as Button).text == chosen else &""
	pass
