class_name PartyPanel
extends PageFrame

# Who marches: the whole roster, one row to each, with a switch that sets them marching with
# the Dreamer or leaves them at the Tower; how many march is counted over the rows. A page as
# every panel of the Tower is (PageFrame).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal changed()

# -------------------------------------------------------------------------------------------------

const FACE_SIZE: float = 56.0
const SWITCH_SIZE: Vector2 = Vector2(176.0, 48.0)

# -------------------------------------------------------------------------------------------------

@onready var facts: HBoxContainer = %Facts
@onready var rows: VBoxContainer = %Rows

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Opens the party page over the run and shows the roster.
func open(save_data: SaveData) -> void:
	_save_data = save_data
	_build()
	show()
	arrive()
	_take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden. Keeps its focus alive (FocusKeeper).
func _ready() -> void:
	super()
	FocusKeeper.watch(self)
	hide()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one row per roster member, and counts who marches.
func _build() -> void:
	Widgets.clear(rows)
	for one: Character in _save_data.roster:
		rows.add_child(_row(one))
	for one: Character in GameState.cast():
		if _save_data.member(one.id) == null:
			rows.add_child(_unmet_row(one))
	set_facts(facts, [[tr("Marching"), "%d / %d" % [_save_data.party().size(),
			SaveData.PARTY_SIZE]], [tr("On the Roster"), str(_save_data.roster.size())]])
	pass

# One roster row: portrait, name over calling, level and Life, and the march switch.
func _row(one: Character) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 16)
	row.add_child(Face.of(one, FACE_SIZE))
	var told: VBoxContainer = VBoxContainer.new()
	told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	told.alignment = BoxContainer.ALIGNMENT_CENTER
	told.add_theme_constant_override(&"separation", 0)
	var called: Label = Widgets.text_in(one.display_name, &"Strong")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	told.add_child(called)
	var line: Label = Widgets.text_in(tr("%s  level %d   %d / %d life") % [one.calling(),
			one.level, one.life_left(), one.vitals().life], &"Note")
	line.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	told.add_child(line)
	row.add_child(told)
	var pip: Button = Button.new()
	pip.focus_mode = Control.FOCUS_ALL
	pip.custom_minimum_size = SWITCH_SIZE
	pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pip.text = tr("With You") if one.in_party else tr("At the Tower")
	pip.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	pip.toggle_mode = true
	pip.set_pressed_no_signal(one.in_party)
	pip.disabled = one == _save_data.leader()
	pip.pressed.connect(_on_toggled.bind(one))
	row.add_child(pip)
	return row

# The row of someone the party has not met: their shape alone, no name, and nothing to
# press or to put the focus on (Roberto, November 2026).
func _unmet_row(one: Character) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Unmet%s" % String(one.id).to_pascal_case()
	row.add_theme_constant_override(&"separation", 16)
	row.add_child(Face.of(one, FACE_SIZE, false))
	var told: Label = Widgets.text_in(tr("Not met yet"), &"Note")
	told.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	told.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(told)
	return row

# Marches or stands down a Character, refusing a full party, and announces the change.
func _on_toggled(one: Character) -> void:
	if _save_data.enlist(one, not one.in_party):
		changed.emit()
	else:
		AudioManager.play_press(&"refuse")
	_build()
	pass

# Puts keyboard focus on the first usable control.
func _take_focus() -> void:
	Widgets.grab_first_focus(body)
	pass
