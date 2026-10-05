class_name NewGamePanel
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal begun(dreamer: Character, difficulty: SaveData.Difficulty)
signal dropped()

# -------------------------------------------------------------------------------------------------

const FACES: Array[String] = ["res://assets/textures/portraits/player_male_portrait.png",
		"res://assets/textures/portraits/player_female_portrait.png"]

const FACE_SIZE: float = 168.0
const PIP_SIZE: Vector2 = Vector2(148.0, 56.0)

# -------------------------------------------------------------------------------------------------

@onready var called: LineEdit = %Called
@onready var kinds: HBoxContainer = %Kinds
@onready var paths: GridContainer = %Paths
@onready var faces: HBoxContainer = %Faces
@onready var blurb: Label = %Blurb
@onready var begin: Button = %Begin
@onready var back: Button = %Back
@onready var modes: HBoxContainer = %Modes
@onready var mode: Label = %Mode

var _kind: Vocation = null
var _path: Archetype = null
var _face: Texture2D = null
var _mode: SaveData.Difficulty = SaveData.Difficulty.TWILIGHT

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the new-game page fresh, with nothing picked yet.
func open() -> void:
	called.text = ""
	_build()
	show()
	called.grab_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the name field, the buttons and the start button. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(self)
	called.text_changed.connect(func(_text: String) -> void: _refresh())
	begin.pressed.connect(_on_begin)
	back.pressed.connect(func() -> void: dropped.emit())
	AudioManager.give_sound(back, &"back")
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds the vocation, archetype, portrait and difficulty pickers: every archetype is offered
# whatever the class (Roberto, October 2026), a row of them under each class's name.
func _build() -> void:
	_clear(kinds)
	_clear(paths)
	_clear(faces)
	_clear(modes)
	_path = null
	for index: int in range(SaveData.MODES.size()):
		_pip(modes, SaveData.MODES[index]).pressed.connect(_pick_mode.bind(index))
	_mode = SaveData.Difficulty.TWILIGHT
	var roll: Array[Vocation] = GameState.vocations()
	for one: Vocation in roll:
		_pip(kinds, one.display_name).pressed.connect(func() -> void: _pick_kind(one))
		var heading: Label = Widgets.text_in(one.display_name, &"Label")
		paths.add_child(heading)
		for path: Archetype in GameState.archetypes(one):
			_pip(paths, path.display_name).pressed.connect(func() -> void: _pick_path(path))
	_face = load(FACES[0]) as Texture2D
	for path: String in FACES:
		var pip: Button = Button.new()
		pip.theme_type_variation = &"Portrait"
		pip.focus_mode = Control.FOCUS_ALL
		pip.custom_minimum_size = Vector2.ONE * FACE_SIZE
		pip.icon = load(path) as Texture2D
		pip.expand_icon = true
		pip.pressed.connect(func() -> void: _pick_face(load(path) as Texture2D))
		faces.add_child(pip)
	_pick_kind(roll.front() if not roll.is_empty() else null)
	pass

# Takes a vocation, keeping the archetype picked; with none picked yet, the first of the class's
# own.
func _pick_kind(one: Vocation) -> void:
	_kind = one
	if _path == null and one != null:
		var own: Array[Archetype] = GameState.archetypes(one)
		_path = own.front() if not own.is_empty() else null
	_refresh()
	pass

# Takes an archetype.
func _pick_path(one: Archetype) -> void:
	_path = one
	_refresh()
	pass

# Takes a difficulty and shows what it costs.
func _pick_mode(index: int) -> void:
	_mode = index as SaveData.Difficulty
	_refresh()
	pass

# Takes a portrait.
func _pick_face(one: Texture2D) -> void:
	_face = one
	_refresh()
	pass

# The Dreamer's gender, which follows the face picked: the first face is the man's.
func _gender() -> Character.Gender:
	return Character.Gender.MALE if _face != null and _face.resource_path == FACES[0] \
			else Character.Gender.FEMALE

# Repaints the page and enables Start once name, vocation and archetype are all in.
func _refresh() -> void:
	_light(kinds, _kind.display_name if _kind != null else "")
	_light(paths, _path.display_name if _path != null else "")
	_light(modes, SaveData.MODES[_mode])
	mode.text = SaveData.MODE_LINES[_mode]
	for pip: Node in faces.get_children():
		(pip as Button).modulate.a = 1.0 if (pip as Button).icon == _face else 0.55
	blurb.text = _preview()
	begin.disabled = called.text.strip_edges().is_empty() or _path == null or _face == null
	pass

# The stat line under the pickers, from a Dreamer built out of what is picked so far.
func _preview() -> String:
	if _kind == null or _path == null:
		return ""
	var made: Character = Character.dreamer("", _kind, _path, _face, _gender(),
			GameState.dreamer())
	var whole: Vitals = made.vitals()
	var skilled: PackedStringArray = []
	for skill: Action in made.skills():
		skilled.append(tr(skill.display_name))
	return tr("%s\n%s     Life %d  Guard %d  Power %d  Essence %d") % [", ".join(skilled),
			made.attributes().line(), whole.life, whole.guard, whole.power, whole.essence]

# Builds the Dreamer and hands them out to start the run.
func _on_begin() -> void:
	if begin.disabled:
		return
	begun.emit(Character.dreamer(called.text.strip_edges(), _kind, _path, _face, _gender(),
			GameState.dreamer()), _mode)
	pass

# -------------------------------------------------------------------------------------------------

# One picker button in a row.
func _pip(nest: Container, text: String) -> Button:
	var pip: Button = Button.new()
	pip.text = text
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = PIP_SIZE
	nest.add_child(pip)
	return pip

# Holds the picked button in a row down, on the sand, and lets the rest up.
func _light(nest: Container, picked: String) -> void:
	for pip: Node in nest.get_children():
		var button: Button = pip as Button
		if button == null:
			continue
		button.toggle_mode = true
		button.set_pressed_no_signal(button.text == picked)
	pass

# Empties a picker row.
func _clear(nest: Container) -> void:
	Widgets.clear(nest)
	pass
