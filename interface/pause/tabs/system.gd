class_name SystemTab
extends MenuTab

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal asked_title()
signal asked_world()

# -------------------------------------------------------------------------------------------------

const SLOTS: int = 3
const ROW_HIGH: float = 56.0
const PICK_SIZE: Vector2 = Vector2(140.0, 44.0)
const HEAD_TINT: Color = Palette.GOLD
const PLAIN_TINT: Color = Color(0.92, 0.90, 0.96)
const FIGHT_NOTE: String = "A battle cannot be saved or left. Finish it first."
const CALM_NOTE: String = "Saved games keep the day, the party and the sands you have walked."

# -------------------------------------------------------------------------------------------------

@onready var strip: TabStrip = %Strip
@onready var files: VBoxContainer = %Files
@onready var note: Label = %Note
@onready var leave: Button = %Leave
@onready var quit: Button = %Quit

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Turns its pocket strip one page along.
func cycle(step: int) -> void:
	strip.cycle(step)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the strip and the pages.
func _ready() -> void:
	leave.pressed.connect(func() -> void: asked_title.emit())
	quit.pressed.connect(func() -> void: get_tree().quit())
	strip.turned.connect(_on_turned)
	strip.gather()
	pass

# Repaints the page, rebuilding the save slots.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_build_files()
	leave.disabled = GameState.battle_request != null
	_on_turned(strip.current())
	pass

# Puts keyboard focus on the page currently shown in its strip.
func take_focus() -> void:
	var page: MenuTab = strip.current()
	if page != null:
		page.take_focus()
	pass

# The focus keys turn its pockets while the page is up.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"focus_right"):
		cycle(1)
	elif event.is_action_pressed(&"focus_left"):
		cycle(-1)
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints and focuses a pocket when the strip turns to it.
func _on_turned(page: MenuTab) -> void:
	if page == null:
		return
	page.refresh(_save_data)
	page.take_focus()
	pass

# Rebuilds the three save slot rows and the note under them.
func _build_files() -> void:
	Widgets.clear(files)
	for slot: int in range(1, SLOTS + 1):
		files.add_child(_file(slot))
	note.text = tr(FIGHT_NOTE) if GameState.battle_request != null else tr(CALM_NOTE)
	pass

# One save slot row: what is in it, and its Save and Load buttons.
func _file(slot: int) -> HBoxContainer:
	var fighting: bool = GameState.battle_request != null
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size = Vector2(0.0, ROW_HIGH)
	row.add_theme_constant_override(&"separation", 12)
	var line: Label = Label.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.text = tr("Slot %d    %s") % [slot, SaveManager.describe(slot)]
	line.add_theme_font_size_override(&"font_size", 18)
	line.add_theme_color_override(&"font_color",
			HEAD_TINT if slot == GameState.slot else PLAIN_TINT)
	row.add_child(line)
	row.add_child(_row_button(tr("Save"), fighting, func() -> void: _on_keep(slot)))
	row.add_child(_row_button(tr("Load"), fighting or not SaveManager.is_playable(slot),
			func() -> void: _on_recall(slot)))
	return row

# One button in a row, disabled when the action is blocked.
func _row_button(text: String, blocked: bool, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = PICK_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.disabled = blocked
	pip.text = text
	pip.pressed.connect(hit)
	return pip

# Saves the run to a slot and says whether it worked.
func _on_keep(slot: int) -> void:
	var done: bool = GameState.save(slot)
	_build_files()
	note.text = tr("Saved to slot %d.") % slot if done else tr("Save failed.")
	AudioManager.play_press(&"save" if done else &"refuse")
	pass

# Loads a slot and leaves for the world, or says it could not be read.
func _on_recall(slot: int) -> void:
	if not GameState.load_slot(slot):
		note.text = tr("That save could not be read.")
		AudioManager.play_press(&"refuse")
		return
	AudioManager.play_press(&"start")
	asked_world.emit()
	pass
