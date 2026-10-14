class_name NewGamePanel
extends Control

# The new-game page: on the left a few questions under small words, on the right the Dreamer
# they make, shown the way the Party page shows a Character (CharacterProfile): their model in
# the body chosen, their name as it is typed with a constellation of its own once it has stood a
# moment, their tags, and every attribute over the pool it feeds. Under the figures the pane
# writes out what the row in focus is about, as a card would (RulesText): the Dreamer's Identity
# (their affinities, their Passive and their four Actions), or what an attribute raises.
#
# It asks little at a time, so that someone who has just opened the game can start it: a name
# (one is suggested, and typing replaces it), a body, how the Dreamer's eight starting points are
# spread over their four attributes (SOURCE.md, Identity: each starts at 1), and a difficulty
# with what it costs. **A body or a difficulty is chosen only by pressing it** (the accept key, a
# click; Roberto, October 2026): the keys and the pointer walk the options freely, and what is
# chosen is underlined (Picked), as an open tab is. An attribute's row takes the focus whole, and
# left and right (or the minus and plus beside it) take a point from it or put one in, as long
# as points are left to put. Up and down land on what is chosen in the next row. A place is kept
# under Body for the customisation of the Dreamer's look, which does not exist yet.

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
@onready var scores: VBoxContainer = %Scores
@onready var points_left: Label = %Left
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

var _spread: Attributes = null
var _face: Texture2D = null
var _mode: SaveData.Difficulty = SaveData.Difficulty.TWILIGHT
var _described: int = -1
var _gives: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the page on a fresh Dreamer: the suggested name, the first body, the Dreamer's own
# spread of eight, and Twilight; the name holds the focus, chosen whole, so typing replaces it.
func open() -> void:
	var suggested: Character = Character.template(SUGGESTED)
	called.text = suggested.display_name if suggested != null else ""
	_mode = SaveData.Difficulty.TWILIGHT
	_spread = _suggested_spread(suggested)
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
	_described = -1
	_refresh()
	pass

# Puts a point into an attribute, or takes one out of it (-1): never under the base of 1, and
# never more points than the eight there are to spread.
func raise(kind: Attributes.Kind, step: int) -> bool:
	var now: int = _spread.value(kind)
	if (step < 0 and now <= 0) or (step > 0 and spread_left() <= 0):
		AudioManager.play_press(&"refuse")
		return false
	_spread = _spread.shifted(kind, step)
	AudioManager.play_press(&"raise" if step > 0 else &"back")
	_described = int(kind)
	_refresh()
	return true

# How many of the eight starting points are still to spread.
func spread_left() -> int:
	var given: int = 0
	for kind: Attributes.Kind in Attributes.NAMES:
		given += _spread.value(kind)
	return Character.SPREAD - given

# The points spread so far, over the base of 1.
func spread() -> Attributes:
	return _spread

# Chooses a difficulty, and says what it costs.
func pick_mode(index: int) -> void:
	_mode = index as SaveData.Difficulty
	_refresh()
	pass

# What the pane under the profile's figures describes: an attribute, or -1 for the Dreamer's
# Identity.
func described() -> int:
	return _described

# Whether a button of the page holds the answer of its row.
func picked(pip: Control) -> bool:
	return pip.theme_type_variation in [PICKED, PORTRAIT_PICKED]

# The Dreamer the answers make so far.
func made() -> Character:
	return Character.dreamer(called.text.strip_edges(), _face, _gender(), _spread)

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
	called.focus_entered.connect(_describe.bind(-1))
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

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds the bodies, the attributes and the difficulties, and chooses the first body.
func _build() -> void:
	Widgets.clear(faces)
	Widgets.clear(scores)
	Widgets.clear(modes)
	_face = load(FACES[0]) as Texture2D
	for path: String in FACES:
		var art: Texture2D = load(path) as Texture2D
		var pip: Button = _pip(faces, "", pick_face.bind(art), _describe.bind(-1))
		pip.theme_type_variation = PORTRAIT
		pip.custom_minimum_size = FACE_SIZE
		pip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pip.icon = art
		pip.expand_icon = true
	for kind: Attributes.Kind in Attributes.NAMES:
		scores.add_child(_score_row(kind))
	for index: int in range(SaveData.MODES.size()):
		_pip(modes, SaveData.MODES[index], pick_mode.bind(index), Callable())
	_described = -1
	_refresh()
	pass

# One attribute's row: a minus, the attribute and its score (which takes the focus, left and
# right moving a point), and a plus.
func _score_row(kind: Attributes.Kind) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var less: Button = Button.new()
	less.text = "−"
	less.focus_mode = Control.FOCUS_NONE
	less.custom_minimum_size = Vector2(PIP_HIGH, PIP_HIGH)
	less.pressed.connect(func() -> void: raise(kind, -1))
	row.add_child(less)
	var pip: Button = Button.new()
	pip.name = Attributes.NAMES[kind]
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = Vector2(0.0, PIP_HIGH)
	pip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pip.alignment = HORIZONTAL_ALIGNMENT_LEFT
	Widgets.dot_icon(pip, Attributes.TINTS[kind])
	pip.focus_entered.connect(_describe.bind(int(kind)))
	pip.gui_input.connect(_on_score_input.bind(kind))
	row.add_child(pip)
	var more: Button = Button.new()
	more.text = "+"
	more.focus_mode = Control.FOCUS_NONE
	more.custom_minimum_size = Vector2(PIP_HIGH, PIP_HIGH)
	more.pressed.connect(func() -> void: raise(kind, 1))
	row.add_child(more)
	return row

# Left and right on an attribute's row take a point from it or put one in.
func _on_score_input(event: InputEvent, kind: Attributes.Kind) -> void:
	for step: int in [-1, 1]:
		if event.is_action_pressed(&"ui_left" if step < 0 else &"ui_right", true):
			get_viewport().set_input_as_handled()
			raise(kind, step)
	pass

# The focusable button of every attribute's row, in the attributes' order.
func _score_pips() -> Array[Control]:
	var found: Array[Control] = []
	for row: Node in scores.get_children():
		found.append(row.get_child(1) as Control)
	return found

# Repaints the page: the chosen body and difficulty underlined, every attribute's score and the
# points left, what the difficulty costs, the way the keys walk from row to row, the Dreamer the
# answers make on the right and what the row in focus is about; and lets the journey begin once
# there is a name and every point is spread.
func _refresh() -> void:
	for pip: Node in faces.get_children():
		(pip as Button).theme_type_variation = PORTRAIT_PICKED if (pip as Button).icon == _face \
				else PORTRAIT
	var pips: Array[Control] = _score_pips()
	for kind: Attributes.Kind in Attributes.NAMES:
		(pips[int(kind)] as Button).text = "%s  %d" % [tr(Attributes.NAMES[kind]),
				Character.BASE_SCORE + _spread.value(kind)]
	points_left.text = tr_n("%d point left to spread", "%d points left to spread",
			spread_left()) % spread_left() if spread_left() > 0 else tr("Every point is spread")
	_light(modes, SaveData.MODES[_mode])
	mode.text = tr(SaveData.MODE_LINES[_mode])
	begin.disabled = called.text.strip_edges().is_empty() or spread_left() > 0
	begin.focus_mode = Control.FOCUS_NONE if begin.disabled else Control.FOCUS_ALL
	_wire()
	profile.show_character(made())
	_write_told()
	pass

# Turns the pane's account to what the focus has come to: an attribute, or the Dreamer's Identity
# for anything else that tells of them (the name, a body).
func _describe(about: int) -> void:
	_described = about
	_write_told()
	pass

# Writes out, under the profile's figures, what is described: an attribute and what it raises,
# or the Dreamer's Identity as their card would.
func _write_told() -> void:
	if _described >= 0:
		var kind: Attributes.Kind = _described as Attributes.Kind
		_say(tr("Attribute"), tr(Attributes.NAMES[kind]), RulesText.of_attribute(kind))
		told_hint.visible = true
		Widgets.prompt_row(told_hint, [PackedStringArray(["ui_left", tr("less")]),
				PackedStringArray(["ui_right", tr("more")])])
		return
	var shown: Character = made()
	_say(tr("Identity"), tr(shown.cognomen), RulesText.of_identity(shown))
	told_hint.visible = false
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
# chosen there, the attributes one row each; left and right along a row of choices.
func _wire() -> void:
	var face_on: Control = _lit(faces)
	var mode_on: Control = _lit(modes)
	var pips: Array[Control] = _score_pips()
	var last: Control = begin if not begin.disabled else back
	_join(called, called, face_on)
	_chain(faces, called, pips.front())
	for index: int in range(pips.size()):
		var over: Control = pips[index - 1] if index > 0 else face_on
		var under: Control = pips[index + 1] if index + 1 < pips.size() else mode_on
		_join(pips[index], over, under)
		pips[index].focus_neighbor_left = pips[index].get_path_to(pips[index])
		pips[index].focus_neighbor_right = pips[index].get_path_to(pips[index])
	_chain(modes, pips.back(), last)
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

# The button of a row that holds its answer; the first, should none hold it.
func _lit(nest: Container) -> Control:
	for pip: Node in nest.get_children():
		if picked(pip as Control):
			return pip as Control
	return nest.get_child(0) as Control if nest.get_child_count() > 0 else null

# The Dreamer's gender, which follows the body picked: the first is the man's.
func _gender() -> Character.Gender:
	return Character.Gender.MALE if _face != null and _face.resource_path == FACES[0] \
			else Character.Gender.FEMALE

# The Dreamer's own spread of eight, as their template has it, or two to each attribute.
func _suggested_spread(template: Character) -> Attributes:
	var start: Attributes = template.base if template != null and template.base != null \
			else Attributes.rolled(3, 3, 3, 3)
	var base: int = Character.BASE_SCORE
	return Attributes.rolled(start.strength - base, start.dexterity - base,
			start.intellect - base, start.psyche - base)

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
