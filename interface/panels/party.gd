class_name PartyPanel
extends PanelContainer

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal closed()
signal changed()

# -------------------------------------------------------------------------------------------------

const FACE_SIZE: float = 56.0
const IN_TINT: Color = Palette.GOLD
const OUT_TINT: Color = Color(0.72, 0.70, 0.78)

# -------------------------------------------------------------------------------------------------

@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note
@onready var shut: Button = %Shut

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the party page over the run and shows the roster.
func open(save_data: SaveData) -> void:
	_save_data = save_data
	_build()
	show()
	_take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the close button. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	FocusKeeper.watch(self)
	shut.pressed.connect(func() -> void: closed.emit())
	AudioManager.give_sound(shut, &"back")
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one row per roster member.
func _build() -> void:
	Widgets.clear(rows)
	for one: Character in _save_data.roster:
		rows.add_child(_row(one))
	note.text = tr("Party  %d / %d") % [_save_data.party().size(), SaveData.PARTY_SIZE]
	pass

# One roster row: portrait, name, calling, scars and the march toggle.
func _row(one: Character) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var portrait: TextureRect = TextureRect.new()
	portrait.texture = one.portrait_image()
	portrait.custom_minimum_size = Vector2.ONE * FACE_SIZE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(portrait)
	var line: Label = Label.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.text = tr("%s\n%s  level %d   %d / %d life%s") % [one.display_name, one.calling(),
			one.level, one.life(), one.vitals().life, _scars(one)]
	row.add_child(line)
	var pip: Button = Button.new()
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = Vector2(160.0, 48.0)
	pip.text = tr("With you") if one.in_party else tr("At the tower")
	pip.add_theme_color_override(&"font_color", IN_TINT if one.in_party else OUT_TINT)
	pip.disabled = one == _save_data.leader()
	pip.pressed.connect(_on_toggled.bind(one))
	row.add_child(pip)
	return row

# A Character's scars as one short line, or empty.
func _scars(one: Character) -> String:
	var marks: PackedStringArray = []
	for scar: Scar in one.scars:
		marks.append(scar.line())
	return "   " + "  ".join(marks) if marks.size() > 0 else ""

# Marches or stands down a Character, refusing a full party, and announces the change.
func _on_toggled(one: Character) -> void:
	if _save_data.enlist(one, not one.in_party):
		changed.emit()
	else:
		AudioManager.play_press(&"refuse")
	_build()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Puts keyboard focus on the first usable control.
func _take_focus() -> void:
	Widgets.grab_first_focus(self)
	pass
