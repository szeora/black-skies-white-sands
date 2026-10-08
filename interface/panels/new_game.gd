class_name NewGamePanel
extends Control

# The new-game page, over the title's world: on the left a few questions under small words, on
# the right the Dreamer they make, shown the way the Party page shows a Character
# (CharacterProfile): their model in the body and the class chosen, their name as it is typed
# with a constellation of its own once it has stood a moment, their tags, and every attribute
# over the pool it feeds, moving as the answers do. Under the figures the pane writes out what
# the choice last looked at gives, as its card would (RulesText): the Dreamer's own Passives, a
# class's Skills, an archetype's Passive and Skill.
#
# It asks little at a time, so that someone who has just opened the game can start it: a name
# (one is suggested, and typing replaces it), a body, one of four classes, one of the six
# archetypes of that class, and a difficulty with what it costs. Every archetype is still
# offered whatever the class (Roberto, October 2026), but behind a key: `focus_left` and
# `focus_right` (the button beside the heading, for the pointer) turn the six on show to
# another class's. Up and down walk the questions and never change an answer, landing on what
# is already chosen; left and right answer the one in focus, and whatever holds the focus is the
# answer. A place is kept under Body for the customisation of the Dreamer's look, which does
# not exist yet.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal begun(dreamer: Character, difficulty: SaveData.Difficulty)
signal dropped()

# -------------------------------------------------------------------------------------------------

enum Subject { RACE, CLASS, ARCHETYPE }

# -------------------------------------------------------------------------------------------------

const FACES: Array[String] = ["res://assets/textures/portraits/player_male_portrait.png",
		"res://assets/textures/portraits/player_female_portrait.png"]
const FACE_SIZE: Vector2 = Vector2(104.0, 104.0)
const PIP_HIGH: float = 48.0
const TOLD_SIZES: Array[int] = [18, 17, 16, 15, 14]
const SUGGESTED: StringName = &"dreamer"

# -------------------------------------------------------------------------------------------------

@onready var called: LineEdit = %Called
@onready var faces: HBoxContainer = %Faces
@onready var kinds: HBoxContainer = %Kinds
@onready var paths: GridContainer = %Paths
@onready var path_head: Label = %PathHead
@onready var family: PromptButton = %Family
@onready var modes: HBoxContainer = %Modes
@onready var mode: Label = %Mode
@onready var begin: Button = %Begin
@onready var back: PromptButton = %Back
@onready var profile: CharacterProfile = %Profile
@onready var rule: Hairline = %Rule

var told_kind: Label = null
var told_name: Label = null
var told_words: RichTextLabel = null

var _kind: Vocation = null
var _family: Vocation = null
var _path: Archetype = null
var _face: Texture2D = null
var _mode: SaveData.Difficulty = SaveData.Difficulty.TWILIGHT
var _told: Subject = Subject.RACE
var _gives: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the page on a fresh Dreamer: the suggested name, the first body, the first class with
# its first archetype, and Twilight; the name holds the focus, chosen whole, so typing replaces
# it.
func open() -> void:
	var suggested: Character = Character.template(SUGGESTED)
	called.text = suggested.display_name if suggested != null else ""
	_mode = SaveData.Difficulty.TWILIGHT
	_told = Subject.RACE
	_build()
	show()
	rule.draw_in()
	profile.arrive()
	called.grab_focus()
	called.select_all()
	pass

# Takes a body, by its portrait.
func pick_face(one: Texture2D) -> void:
	_told = Subject.RACE
	_face = one
	_refresh()
	pass

# Takes a class, and with it the first of its own archetypes, the six on show turning to its.
func pick_kind(one: Vocation) -> void:
	_told = Subject.CLASS
	if one != _kind or _family != one:
		_kind = one
		_family = one
		_path = _first_path(one)
		_show_paths()
	_refresh()
	pass

# Takes an archetype, of whichever class.
func pick_path(one: Archetype) -> void:
	_told = Subject.ARCHETYPE
	_path = one
	if one != null and one.vocation != _family:
		_family = one.vocation
		_show_paths()
	_refresh()
	pass

# Turns the six archetypes on show to the next class's (or the one before, -1), taking the
# first of them.
func turn_family(step: int) -> void:
	var roll: Array[Vocation] = GameState.vocations()
	if roll.is_empty():
		return
	var held: bool = paths.is_ancestor_of(get_viewport().gui_get_focus_owner()) \
			if get_viewport().gui_get_focus_owner() != null else false
	_told = Subject.ARCHETYPE
	_family = roll[posmod(roll.find(_family) + step, roll.size())]
	_path = _first_path(_family)
	_show_paths()
	_refresh()
	if held:
		_lit(paths).grab_focus()
	pass

# Takes a difficulty and says what it costs.
func pick_mode(index: int) -> void:
	_mode = index as SaveData.Difficulty
	_refresh()
	pass

# The class whose six archetypes are on show.
func family_shown() -> Vocation:
	return _family

# The Dreamer the answers make so far.
func made() -> Character:
	return Character.dreamer(called.text.strip_edges(), _kind, _path, _face, _gender(),
			GameState.dreamer())

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the name field and the buttons, names the keys of those that have one, and lays the
# lines the pane writes a choice out in under the profile's figures. Keeps its focus alive
# (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(self)
	called.text_changed.connect(func(_text: String) -> void: _refresh())
	called.text_submitted.connect(func(_text: String) -> void: _on_named())
	called.focus_entered.connect(_tell.bind(Subject.RACE))
	begin.pressed.connect(_on_begin)
	back.pressed.connect(func() -> void: dropped.emit())
	back.name_key(&"cancel", tr("Back"))
	AudioManager.give_sound(back, &"back")
	family.name_key(&"focus_right", tr("other classes"))
	family.pressed.connect(turn_family.bind(1))
	AudioManager.give_sound(family, AudioManager.PAGE_SOUND)
	told_kind = Widgets.text_in("", &"Kicker")
	told_kind.uppercase = true
	told_name = Widgets.text_in("", &"Name")
	told_words = RichTextLabel.new()
	told_words.bbcode_enabled = true
	told_words.fit_content = true
	told_words.scroll_active = false
	told_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	told_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	told_words.theme_type_variation = &"CardText"
	for part: Control in [told_kind, told_name, told_words]:
		part.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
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

# Builds the bodies, the classes and the difficulties, which never change, and takes the first
# class, which lays its archetypes out.
func _build() -> void:
	Widgets.clear(faces)
	Widgets.clear(kinds)
	Widgets.clear(modes)
	_face = load(FACES[0]) as Texture2D
	for path: String in FACES:
		var art: Texture2D = load(path) as Texture2D
		var pip: Button = _pip(faces, "", pick_face.bind(art))
		pip.theme_type_variation = &"Portrait"
		pip.custom_minimum_size = FACE_SIZE
		pip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pip.icon = art
		pip.expand_icon = true
	var roll: Array[Vocation] = GameState.vocations()
	for one: Vocation in roll:
		_pip(kinds, one.display_name, pick_kind.bind(one))
	for index: int in range(SaveData.MODES.size()):
		_pip(modes, SaveData.MODES[index], pick_mode.bind(index))
	_kind = null
	_family = null
	pick_kind(roll.front() if not roll.is_empty() else null)
	_told = Subject.RACE
	_refresh()
	pass

# Lays out the six archetypes of the class on show.
func _show_paths() -> void:
	Widgets.clear(paths)
	if _family == null:
		return
	for path: Archetype in GameState.archetypes(_family):
		_pip(paths, path.display_name, pick_path.bind(path))
	pass

# Repaints the page: what is chosen held down in every row, the heading over the archetypes,
# what the difficulty costs, the way the keys walk from row to row, the Dreamer the answers
# make on the right and what the choice last looked at gives; and lets the journey begin once
# there is a name.
func _refresh() -> void:
	for pip: Node in faces.get_children():
		(pip as Button).set_pressed_no_signal((pip as Button).icon == _face)
	_light(kinds, _kind.display_name if _kind != null else "")
	_light(paths, _path.display_name if _path != null else "")
	_light(modes, SaveData.MODES[_mode])
	path_head.text = tr("Archetype") if _family == _kind or _family == null \
			else tr("Archetype of the %s") % tr(_family.display_name)
	mode.text = tr(SaveData.MODE_LINES[_mode])
	begin.disabled = called.text.strip_edges().is_empty() or _kind == null or _path == null
	begin.focus_mode = Control.FOCUS_NONE if begin.disabled else Control.FOCUS_ALL
	_wire()
	if _kind != null and _path != null:
		profile.show_character(made())
	_write_told()
	pass

# Turns the pane's account to one of the Dreamer's cards, when the focus comes to what it is
# about.
func _tell(what: Subject) -> void:
	_told = what
	_write_told()
	pass

# Writes out, under the profile's figures, what the choice last looked at gives: the Dreamer's
# own Passives, the class's Skills, or the archetype's Passive and Skill.
func _write_told() -> void:
	var race: Race = GameState.dreamer()
	match _told:
		Subject.CLASS when _kind != null:
			_say(tr("Class"), tr(_kind.display_name), RulesText.of_class(_kind))
		Subject.ARCHETYPE when _path != null:
			_say(tr("Archetype"), tr(_path.display_name), RulesText.of_archetype(_path))
		_ when race != null:
			_say(tr("Race"), tr(race.display_name), RulesText.of_race(race))
	pass

# Sets the three lines of the pane's account: what kind of thing it is, its name, and what it
# gives.
func _say(kind: String, named: String, gives: String) -> void:
	told_kind.text = kind
	told_name.text = named
	_gives = gives
	_fit_told()
	pass

# Writes what the choice gives at the largest size at which it ends before the Dreamer's name
# (CharacterProfile.aside_room()), as a card's back fits its own words.
func _fit_told() -> void:
	var room: float = profile.aside_room() - told_words.position.y
	for points: int in TOLD_SIZES:
		told_words.text = "[font_size=%d]%s[/font_size]" % [points, _gives]
		if room <= 0.0 or told_words.get_content_height() <= room:
			break
	pass

# Sets where the keys go from every control: up and down from row to row, onto whatever is
# chosen there, so walking the page changes nothing; left and right along a row, the six
# archetypes one row to the keys though they stand in two.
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

# The button held down in a row, which is its answer; the first, should none be.
func _lit(nest: Container) -> Control:
	for pip: Node in nest.get_children():
		if (pip as Button).button_pressed:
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

# One answer in a row, sharing the row's width: taking the focus or a press chooses it.
func _pip(nest: Container, text: String, chosen: Callable) -> Button:
	var pip: Button = Button.new()
	pip.text = text
	pip.toggle_mode = true
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = Vector2(0.0, PIP_HIGH)
	pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pip.clip_text = true
	pip.focus_entered.connect(chosen)
	pip.pressed.connect(chosen)
	nest.add_child(pip)
	return pip

# Holds the chosen button in a row down, on the sand, and lets the rest up.
func _light(nest: Container, picked: String) -> void:
	for pip: Node in nest.get_children():
		(pip as Button).set_pressed_no_signal((pip as Button).text == picked)
	pass
