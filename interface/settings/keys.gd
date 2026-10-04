class_name KeysPage
extends SettingsPage

# =================================================================================================
# ELEMENTS
# =================================================================================================

const LISTEN_NOTE: String = "Press a key or mouse button for %s"
const CALM_NOTE: String = "Pick a line, then press what you want on it."
const CLASH_NOTE: String = "Red lines answer to the same input in the same place: one press "\
		+ "would do both."
const SHARED_NOTE: String = "Yellow lines share a key with something used elsewhere (the "\
		+ "world, the menus, a fight), so they never meet."

# -------------------------------------------------------------------------------------------------

@onready var rows: VBoxContainer = %Rows
@onready var sensitivity: HSlider = %Sensitivity
@onready var share: Label = %Share
@onready var note: Label = %Note
@onready var reset: Button = %Reset

var _listening: StringName = &""
var _pips: Dictionary[StringName, Button] = {}

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the camera sensitivity slider and the restore button, and builds the binding rows.
func _ready() -> void:
	sensitivity.min_value = Settings.SENSITIVITY_LEAST
	sensitivity.max_value = Settings.SENSITIVITY_MOST
	sensitivity.value_changed.connect(_on_sensitivity)
	reset.pressed.connect(_on_reset)
	_build_rows()
	pass

# While listening for a key, takes the next event as the new binding.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _listening == &"":
		return
	if event is InputEventMouseMotion or not event.is_pressed():
		return
	get_viewport().set_input_as_handled()
	if event is InputEventKey and (event as InputEventKey).keycode == KEY_ESCAPE:
		AudioManager.play_press(&"back")
	else:
		AudioManager.play_press(&"equip" if Settings.rebind(_listening, event) else &"refuse")
	_listening = &""
	repaint()
	pass

# Repaints the camera sensitivity and every row's label: yellow for one that shares its key with
# an action used elsewhere, which is fine, red for one in conflict with an action used in the
# same place (Settings.overlap_of()), and a note saying which there are.
func repaint() -> void:
	sensitivity.set_value_no_signal(Settings.camera_sensitivity)
	share.text = "%d%%" % roundi(Settings.camera_sensitivity * 100.0)
	var worst: Settings.Overlap = Settings.Overlap.NONE
	for action: StringName in _pips:
		var pip: Button = _pips[action]
		var overlap: Settings.Overlap = Settings.overlap_of(action)
		worst = maxi(worst, overlap) as Settings.Overlap
		pip.text = "…" if action == _listening else Settings.label_for(action)
		if action == _listening:
			pip.theme_type_variation = &"Listening"
		elif overlap == Settings.Overlap.CONFLICT:
			pip.theme_type_variation = &"Warned"
		else:
			pip.theme_type_variation = &"Shared" if overlap == Settings.Overlap.SHARED else &""
	if _listening != &"":
		note.text = tr(LISTEN_NOTE) % tr(Settings.NAMES.get(_listening, String(_listening)))
	elif worst == Settings.Overlap.CONFLICT:
		note.text = tr(CLASH_NOTE)
	else:
		note.text = tr(SHARED_NOTE) if worst == Settings.Overlap.SHARED else tr(CALM_NOTE)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one row per bindable action, chained up and down from the camera slider through every
# row to the restore button, so stepping down walks the whole list (its scroll following) before
# it reaches the button, whatever the list's scroll hides.
func _build_rows() -> void:
	Widgets.clear(rows)
	_pips.clear()
	var chain: Array[Control] = [sensitivity]
	for action: StringName in Settings.BINDABLE:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 16)
		var called: Label = Label.new()
		called.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		called.text = Settings.NAMES.get(action, String(action))
		row.add_child(called)
		var pip: Button = Button.new()
		pip.custom_minimum_size = Vector2(220.0, 40.0)
		pip.focus_mode = Control.FOCUS_ALL
		pip.pressed.connect(_on_listen.bind(action))
		row.add_child(pip)
		rows.add_child(row)
		_pips[action] = pip
		chain.append(pip)
	chain.append(reset)
	for index: int in range(chain.size()):
		var above: Control = chain[index - 1] if index > 0 else chain[index]
		var below: Control = chain[index + 1] if index < chain.size() - 1 else chain[index]
		chain[index].focus_neighbor_top = chain[index].get_path_to(above)
		chain[index].focus_neighbor_bottom = chain[index].get_path_to(below)
	pass

# Sets the camera sensitivity as its slider moves.
func _on_sensitivity(level: float) -> void:
	Settings.set_camera_sensitivity(level)
	share.text = "%d%%" % roundi(Settings.camera_sensitivity * 100.0)
	pass

# Starts listening for the next key to bind to an action.
func _on_listen(action: StringName) -> void:
	_listening = action
	repaint()
	pass

# Drops every custom binding back to the project's own.
func _on_reset() -> void:
	Settings.reset_bindings()
	repaint()
	pass
