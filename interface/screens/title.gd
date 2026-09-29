class_name Title
extends Node2D

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Moment { WAITING, MENU, SLOTS, ORIGIN, LEAVING }

const SLOTS: int = 3
const FACE: FontFile = preload("res://assets/fonts/Cinzel-Black.otf")

const TITLE_RATIO: float = 0.115
const GAP_RATIO: float = 0.014
const CAP_GLYPH: String = "H"
const PROMPT_RATIO: float = 0.028
const MENU_RATIO: float = 0.024
const MENU_DROP: float = 0.30
const PAN_TIME: float = 1.75
const PAN_DROP: float = 400.0
const PAN_ZOOM: float = 1.2
const FADE_TIME: float = 0.75

const SKY_INK: Color = Color(1.0, 1.0, 1.0)
const SAND_INK: Color = Color(0.07, 0.05, 0.05)
const SOFT_INK: Color = Color(0.20, 0.15, 0.12)

# -------------------------------------------------------------------------------------------------

@onready var camera: Camera2D = %Camera
@onready var upper: Label = %Upper
@onready var lower: Label = %Lower
@onready var prompt: Label = %Prompt
@onready var notice: Label = %Notice
@onready var menu: HBoxContainer = %Menu
@onready var slate: HBoxContainer = %Slate
@onready var new_game: NewGamePanel = %NewGame

var _moment: Moment = Moment.WAITING

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the main menu row and hides the save slots.
func open_menu() -> void:
	_moment = Moment.MENU
	prompt.hide()
	slate.hide()
	new_game.hide()
	menu.show()
	_build_menu()
	pass

# Shows the three save slots in place of the main menu.
func open_slots() -> void:
	_moment = Moment.SLOTS
	menu.hide()
	slate.show()
	_build_slots()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lays the title out, builds the menu and picks up the newest save.
func _ready() -> void:
	menu.hide()
	slate.hide()
	notice.text = ""
	AudioManager.play_music(&"title")
	AudioManager.play_ambience(&"")
	new_game.begun.connect(_on_begun)
	new_game.dropped.connect(open_menu)
	get_viewport().size_changed.connect(_lay_out)
	_lay_out()
	pass

# Any key past the prompt opens the menu; cancel backs out of the slots.
func _unhandled_input(event: InputEvent) -> void:
	if _moment == Moment.LEAVING or PauseMenu.settings_window.visible:
		return
	if _moment == Moment.WAITING and _pressed(event):
		get_viewport().set_input_as_handled()
		open_menu()
	elif _moment in [Moment.SLOTS, Moment.ORIGIN] and event.is_action_pressed(&"cancel"):
		open_menu()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Sizes and places every part of the title against the window height, so it scales.
func _lay_out() -> void:
	var tall: float = get_viewport().get_visible_rect().size.y
	var huge: int = roundi(tall * TITLE_RATIO)
	var gap: float = tall * GAP_RATIO
	var rise: float = FACE.get_ascent(huge)
	var sink: float = FACE.get_descent(huge)
	var line: float = FACE.get_height(huge)
	var cap: float = _cap_height(huge)

	upper.add_theme_constant_override(&"line_spacing", 0)
	lower.add_theme_constant_override(&"line_spacing", 0)
	_ink(upper, huge, SKY_INK)
	upper.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_band(upper, -gap + sink - line, -gap + sink)

	_ink(lower, huge, SAND_INK)
	lower.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_band(lower, gap + cap - rise, gap + cap - rise + line)

	var small: int = roundi(tall * PROMPT_RATIO)
	_line(prompt, small, SOFT_INK)
	_band(prompt, tall * MENU_DROP, tall * MENU_DROP + float(small) * 1.6)
	_line(notice, small, SOFT_INK)
	_band(notice, tall * (MENU_DROP + 0.09), tall * (MENU_DROP + 0.09) + float(small) * 1.6)

	for row: HBoxContainer in [menu, slate]:
		_band(row, tall * MENU_DROP, tall * MENU_DROP + tall * 0.07)
		row.add_theme_constant_override(&"separation", roundi(tall * 0.02))
		for pip: Node in row.get_children():
			_dress(pip as Button, tall)
	pass

# The cap height of the title face at a size, measured off the font rather than guessed.
func _cap_height(size: int) -> float:
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = FACE.get_rids()[0]
	var at: Vector2i = Vector2i(size, 0)
	var glyph: int = server.font_get_glyph_index(rid, size, CAP_GLYPH.unicode_at(0), 0)
	server.font_render_glyph(rid, at, glyph)
	return -server.font_get_glyph_offset(rid, at, glyph).y

# Anchors a control to a horizontal band of the screen.
func _band(part: Control, top: float, bottom: float) -> void:
	part.anchor_left = 0.0
	part.anchor_right = 1.0
	part.anchor_top = 0.5
	part.anchor_bottom = 0.5
	part.offset_left = 0.0
	part.offset_right = 0.0
	part.offset_top = top
	part.offset_bottom = bottom
	pass

# Paints a title word at a size and colour.
func _ink(part: Label, size: int, tint: Color) -> void:
	part.add_theme_font_override(&"font", FACE)
	_line(part, size, tint)
	pass

# Paints a small line of text at a size and colour.
func _line(part: Label, size: int, tint: Color) -> void:
	part.add_theme_font_size_override(&"font_size", size)
	part.add_theme_color_override(&"font_color", tint)
	part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pass

# Sizes one menu button against the window height.
func _dress(pip: Button, tall: float) -> void:
	if pip == null:
		return
	pip.add_theme_font_size_override(&"font_size", roundi(tall * MENU_RATIO))
	pip.custom_minimum_size = Vector2(tall * 0.26, tall * 0.06)
	pass

# -------------------------------------------------------------------------------------------------

# Whether an event is a key or button press rather than a release or a move.
func _pressed(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	elif event is InputEventMouseButton:
		return event.pressed
	return event is InputEventJoypadButton and event.pressed

# Builds the main menu row: Continue, New Game, Settings and Quit.
func _build_menu() -> void:
	_wipe(menu)
	var kept: int = _newest()
	if kept > 0:
		_pip(menu, tr("Continue"), _on_load.bind(kept))
	_pip(menu, tr("New Game"), _on_new)
	if kept > 0:
		_pip(menu, tr("Load Game"), open_slots)
	_pip(menu, tr("Settings"), _on_settings)
	_pip(menu, tr("Exit"), _on_exit)
	_lay_out()
	pass

# Builds the three save slot buttons and a Back.
func _build_slots() -> void:
	_wipe(slate)
	for slot: int in range(1, SLOTS + 1):
		var pip: Button = _pip(slate, tr("Slot %d  %s") % [slot, _slot_line(slot)],
				_on_load.bind(slot))
		pip.disabled = not _usable(slot)
	_pip(slate, tr("Back"), open_menu)
	_lay_out()
	pass

# What one save slot reads as.
func _slot_line(slot: int) -> String:
	return SaveManager.describe(slot)

# Whether a slot holds a run that can be continued.
func _usable(slot: int) -> bool:
	return SaveManager.is_playable(slot)

# The first slot with a playable run, or 0.
func _newest() -> int:
	for slot: int in range(1, SLOTS + 1):
		if _usable(slot):
			return slot
	return 0

# -------------------------------------------------------------------------------------------------

# Loads a slot and flies into the world.
func _on_load(slot: int) -> void:
	if not GameState.load_slot(slot):
		notice.text = tr("That save could not be read.")
		return
	_start()
	pass

# Opens the new-game page over the starfield.
func _on_new() -> void:
	_moment = Moment.ORIGIN
	menu.hide()
	slate.hide()
	notice.text = ""
	new_game.open()
	pass

# Starts a fresh run from the new-game page and flies into the world.
func _on_begun(record: Character, mode: SaveData.Difficulty) -> void:
	var run: SaveData = GameState.new_run()
	run.difficulty = mode
	run.lead(record)
	GameState.start_run(run)
	GameState.slot = _open_slot()
	GameState.save()
	new_game.hide()
	_start()
	pass

# Opens the settings window.
func _on_settings() -> void:
	PauseMenu.open_settings()
	pass

# Quits the game.
func _on_exit() -> void:
	get_tree().quit()
	pass

# The fly-in: the camera drops and zooms, the title fades, and the world loads.
func _start() -> void:
	_moment = Moment.LEAVING
	var fly: Tween = create_tween()
	fly.set_parallel(true)
	fly.tween_property(camera, "position:y", camera.position.y + PAN_DROP, PAN_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fly.tween_property(camera, "zoom", Vector2.ONE * PAN_ZOOM, PAN_TIME).set_trans(Tween.TRANS_SINE)
	for part: CanvasItem in [upper, lower, prompt, notice, menu, slate]:
		fly.tween_property(part, "modulate:a", 0.0, FADE_TIME)
	fly.chain().tween_callback(func() -> void: SceneManager.go_to(SceneManager.WORLD))
	pass

# The slot a new run should take: an empty one first, then an unplayable one.
func _open_slot() -> int:
	for slot: int in range(1, SLOTS + 1):
		if not SaveManager.has_save(slot):
			return slot
	for slot: int in range(1, SLOTS + 1):
		if not _usable(slot):
			return slot
	return 1

# -------------------------------------------------------------------------------------------------

# Empties a row of buttons.
func _wipe(nest: Control) -> void:
	Widgets.clear(nest)
	pass

# One menu button in a row, wired to what it does.
func _pip(nest: Control, text: String, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.text = text
	pip.focus_mode = Control.FOCUS_ALL
	pip.flat = true
	pip.add_theme_color_override(&"font_color", SAND_INK)
	pip.add_theme_color_override(&"font_hover_color", Color(0.45, 0.22, 0.10))
	pip.add_theme_color_override(&"font_disabled_color", Color(0.45, 0.40, 0.34))
	pip.pressed.connect(hit)
	nest.add_child(pip)
	return pip
