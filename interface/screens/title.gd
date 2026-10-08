class_name Title
extends Node3D

# The title, over the world itself: the night sky with the moon in a corner and the white desert
# under it, seen from a spur of the mountains that drops away into the sands, after Sea of Stars'
# main menu — the party of the run last played standing small on its edge in the bottom left
# (on a spur at `overlook`, the crest a scan of the mountains' desert side picked for falling
# 14 m over the next 20 toward the open sand), looking out toward the horizon (with no save, the
# party a new run would start with). The sky takes the top of the screen and the desert the rest,
# the horizon where the camera's tilt puts it (`horizon_share`): "Black Skies" in white on the
# sky, "White Sands" in black on the sand, and the menu down the middle, one choice under the
# other, as Elden Ring lays its own out. Once the menu is up, the constellation of the Dreamer of
# the journey Continue would load draws itself in the sky over the title (`%Sign`, the shape their
# Party page shows, their star white and shining), the sky's own moons beside it: set by eye, what
# is drawn of it centred across the screen and resting just over the title's upper word.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Moment { WAITING, MENU, SAVES, ORIGIN, LEAVING }

const FACE: FontFile = preload("res://assets/fonts/Cinzel-Black.otf")
const BODY: PackedScene = preload("res://characters/avatar.tscn")

const TITLE_RATIO: float = 0.105
const GAP_RATIO: float = 0.014
const CAP_GLYPH: String = "H"
const PROMPT_RATIO: float = 0.028
const MENU_DROP: float = 0.2
const MENU_ROW: float = 0.055
const PAN_TIME: float = 1.75
const PAN_REACH: float = 48.0
const PAN_RISE: float = 6.0
const FADE_TIME: float = 0.75
const FAR: float = 5000.0
const CLEARANCE: float = 3.0
const TIP_STEP: float = 0.25
const TIP_GRID: float = 0.5
const TIP_LOOK: float = 2.0
const TIP_DROP: float = 1.2
const TIP_FALL: float = 0.6
const TIP_LEVEL: float = 1.5
const TIP_MARGIN: float = 0.5
const TIP_REACH: float = 8.0
const TIP_CLEAR: float = 0.75

const SKY_INK: Color = Color(1.0, 1.0, 1.0)
const SAND_INK: Color = Palette.INK
const SOFT_INK: Color = Palette.INK
const PILL_WIDE: float = 0.26
const PILL_HIGH: float = 0.046
const SIGN_CLEAR: float = 24.0

# -------------------------------------------------------------------------------------------------

@export var overlook: Vector2 = Vector2(-761.0, 222.0)
@export var toward: Vector2 = Vector2(120.0, 0.0)
@export var camera_back: float = 32.0
@export var camera_aside: float = 18.0
@export var camera_high: float = 13.0
@export var horizon_share: float = 0.38
@export var moon_at: Vector2 = Vector2(0.76, 0.16)

# -------------------------------------------------------------------------------------------------

@onready var terrain: Terrain = %Terrain
@onready var party: Node3D = %Party
@onready var camera: Camera3D = %Camera
@onready var moon: DirectionalLight3D = $Night/Moon
@onready var upper: Label = %Upper
@onready var lower: Label = %Lower
@onready var prompt: Label = %Prompt
@onready var notice: Label = %Notice
@onready var menu: VBoxContainer = %Menu
@onready var saves: Control = %Saves
@onready var browser: SaveBrowser = %Browser
@onready var new_game: NewGamePanel = %NewGame
@onready var sky_sign: SkyChart = %Sign

var _moment: Moment = Moment.WAITING
var _gaze: Vector3 = Vector3.FORWARD
var _tip: Vector3 = Vector3.ZERO
var _sign_foot: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the main menu and hides the saves.
func open_menu() -> void:
	_moment = Moment.MENU
	prompt.hide()
	saves.hide()
	new_game.hide()
	upper.show()
	lower.show()
	menu.show()
	_build_menu()
	_show_sign()
	pass

# Shows every journey's saves (SaveBrowser) over the view in place of the main menu and the
# title's words.
func open_saves() -> void:
	_moment = Moment.SAVES
	menu.hide()
	upper.hide()
	lower.hide()
	sky_sign.hide()
	notice.text = ""
	saves.show()
	browser.open()
	browser.take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Stands the party on the overlook, frames the view with the moon in its corner, lays the title
# out and starts the music.
func _ready() -> void:
	menu.hide()
	saves.hide()
	for part: Control in [prompt, menu]:
		Widgets.set_sand(part, true)
	notice.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.play_music(&"title")
	AudioManager.play_ambience(&"")
	FocusKeeper.watch(menu)
	FocusKeeper.watch(saves)
	browser.loaded.connect(_on_loaded)
	PauseMenu.settings_window.visibility_changed.connect(_on_settings_shown)
	browser.backed.connect(open_menu)
	new_game.begun.connect(_on_begun)
	new_game.dropped.connect(open_menu)
	get_viewport().size_changed.connect(_frame)
	_tip = _ledge()
	_stand_party()
	_frame()
	pass

# Any key past the prompt opens the menu; cancel backs out of the saves and the new game page.
func _unhandled_input(event: InputEvent) -> void:
	if _moment == Moment.LEAVING or PauseMenu.settings_window.visible:
		return
	if _moment == Moment.WAITING and _pressed(event):
		get_viewport().set_input_as_handled()
		AudioManager.play_press(&"open")
		open_menu()
	elif _moment in [Moment.SAVES, Moment.ORIGIN] and event.is_action_pressed(&"cancel"):
		AudioManager.play_press(&"back")
		open_menu()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Where the Dreamer stands: the very tip of the ledge. Of every spot round the overlook that is a
# brink (_is_brink()), the highest, stood a margin back from; with none within reach, the
# overlook itself.
func _ledge() -> Vector3:
	var out: Vector2 = (toward - overlook).normalized()
	var aside: Vector2 = Vector2(-out.y, out.x)
	var cells: int = roundi(TIP_REACH / TIP_GRID)
	var best: Vector2 = overlook + out * TIP_MARGIN
	var highest: float = -INF
	for along: int in range(-cells, cells + 1):
		for across: int in range(-cells, cells + 1):
			var here: Vector2 = overlook + (out * float(along) + aside * float(across)) * TIP_GRID
			var level: float = terrain.height_at(here.x, here.y)
			if level > highest and here.distance_to(overlook) <= TIP_REACH \
					and _is_brink(here, out):
				highest = level
				best = here
	var stand: Vector2 = best - out * TIP_MARGIN
	return terrain.ground_at(Vector3(stand.x, 0.0, stand.y))

# Whether a spot is the edge of a drop the way the party looks: ground about level with what
# lies a step behind it, falling away steeper than `TIP_FALL` the next step out (no slope on the
# land is sheer, so the edge is the crest of the steepest there is) and still falling a look
# beyond.
func _is_brink(here: Vector2, out: Vector2) -> bool:
	var level: float = terrain.height_at(here.x, here.y)
	var behind: Vector2 = here - out * TIP_STEP
	var next: Vector2 = here + out * TIP_STEP
	var beyond: Vector2 = here + out * TIP_LOOK
	return absf(terrain.height_at(behind.x, behind.y) - level) < TIP_STEP \
			and level - terrain.height_at(next.x, next.y) > TIP_STEP * TIP_FALL \
			and level - terrain.height_at(beyond.x, beyond.y) > TIP_DROP

# Where the camera sits for a party whose Dreamer stands at a point: behind it, to its right and
# above it, clear of the ground under itself.
func _camera_seat(tip: Vector3) -> Vector3:
	var out: Vector2 = (toward - overlook).normalized()
	var ahead: Vector3 = Vector3(out.x, 0.0, out.y)
	var right: Vector3 = ahead.cross(Vector3.UP).normalized()
	var seat: Vector3 = tip - ahead * camera_back + right * camera_aside
	seat.y = maxf(tip.y + camera_high, terrain.height_at(seat.x, seat.z) + CLEARANCE)
	return seat

# Stands the party of the last played run on the ledge, all looking out over the desert, away
# from the camera: the Dreamer at its very tip, the rest behind them in the diamond they march
# in out in the world, as far as the ledge and the view allow (_follower_spot()).
func _stand_party() -> void:
	Widgets.clear(party)
	var out: Vector2 = (toward - overlook).normalized()
	var ahead: Vector3 = Vector3(out.x, 0.0, out.y)
	var turn: float = atan2(-ahead.x, -ahead.z)
	var roll: Array[Character] = _marchers()
	for index: int in range(roll.size()):
		var one: Character = roll[index]
		var body: Avatar = BODY.instantiate() as Avatar
		party.add_child(body)
		body.dress(one)
		body.rest(one.linger() if index > 0 else &"")
		body.global_position = _tip if index == 0 else _follower_spot(_tip, turn, index)
		body.rotation.y = turn
	pass

# Where the follower at a place stands behind the Dreamer: its place in the marching diamond
# (PlayerBody.slot_behind()) or, where the ledge does not reach that far or standing there would
# hide the Dreamer from the camera, the nearest spot to it on the way in to the Dreamer's own
# line that is on the ledge and in nobody's way.
func _follower_spot(tip: Vector3, turn: float, place: int) -> Vector3:
	var slot: Vector3 = PlayerBody.slot_behind(tip, turn, place)
	var back: Vector3 = Vector3(sin(turn), 0.0, cos(turn))
	var line: Vector3 = tip + back * (slot - tip).dot(back)
	var steps: int = ceili(Walker.flat(line - slot).length() / TIP_GRID)
	for step: int in range(steps):
		var spot: Vector3 = slot.lerp(line, float(step) / float(steps))
		if absf(terrain.height_at(spot.x, spot.z) - tip.y) <= TIP_LEVEL \
				and not _hides_tip(spot, tip):
			return terrain.ground_at(spot)
	return terrain.ground_at(line)

# Whether someone standing at a spot would be between the camera and the Dreamer at the tip:
# nearer the camera, and within a body's width of the line between them.
func _hides_tip(spot: Vector3, tip: Vector3) -> bool:
	var sight: Vector3 = Walker.flat(_camera_seat(tip) - tip).normalized()
	var off: Vector3 = Walker.flat(spot - tip)
	var toward_camera: float = off.dot(sight)
	return toward_camera > 0.0 and (off - sight * toward_camera).length() < TIP_CLEAR

# The party of the run last played, or the one a new run starts with when there is none.
func _marchers() -> Array[Character]:
	var newest: SaveEntry = SaveManager.latest()
	var run: SaveData = SaveManager.load_save(newest.path) if newest != null else null
	if run == null:
		run = GameState.new_run()
	return run.party()

# Seats the camera behind the party and above them, to their right, so they stand small in the
# bottom left, tilted so the horizon falls at `horizon_share` of the screen's height; hangs the
# moon where `moon_at` says on the screen; and lays the words and the menu out round the horizon.
func _frame() -> void:
	var out: Vector2 = (toward - overlook).normalized()
	var ahead: Vector3 = Vector3(out.x, 0.0, out.y)
	var seat: Vector3 = _camera_seat(_tip)
	var tilt: float = atan((1.0 - 2.0 * horizon_share) * tan(deg_to_rad(camera.fov) * 0.5))
	_gaze = (ahead * cos(tilt) - Vector3.UP * sin(tilt)).normalized()
	camera.global_position = seat
	camera.look_at(seat + _gaze, Vector3.UP)
	camera.reset_physics_interpolation()
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var up_there: Vector3 = camera.project_ray_normal(screen * moon_at)
	moon.global_basis = Basis.looking_at(-up_there, Vector3.UP)
	_lay_out()
	pass

# Where the horizon falls on the screen, in pixels from the top.
func _horizon_y() -> float:
	var far: Vector3 = camera.global_position + Walker.flat(_gaze).normalized() * FAR
	return camera.unproject_position(far).y

# Sizes and places every part of the title against the window height and the horizon.
func _lay_out() -> void:
	var tall: float = get_viewport().get_visible_rect().size.y
	var line_y: float = _horizon_y()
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
	_band(upper, line_y - gap + sink - line, line_y - gap + sink)
	_ink(lower, huge, SAND_INK)
	lower.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_band(lower, line_y + gap + cap - rise, line_y + gap + cap - rise + line)
	var below: float = line_y + gap + cap + tall * MENU_DROP * 0.4
	var small: int = roundi(tall * PROMPT_RATIO)
	prompt.theme_type_variation = &"Kicker"
	_pill_at(prompt, below + tall * 0.08)
	var rows: int = maxi(menu.get_child_count(), 1)
	_band(menu, below, below + tall * MENU_ROW * float(rows))
	menu.add_theme_constant_override(&"separation", roundi(tall * (MENU_ROW - PILL_HIGH)))
	for pip: Node in menu.get_children():
		_dress(pip as Button, tall)
	var after: float = below + tall * MENU_ROW * float(maxi(menu.get_child_count(), 1))
	_line(notice, small, SOFT_INK)
	_band(notice, after + tall * 0.01, after + tall * 0.01 + float(small) * 1.6)
	_sign_foot = line_y - gap - cap - SIGN_CLEAR
	_seat_sign()
	pass

# Stands the constellation in the sky by what is drawn of it (`SkyChart.sign_extent()`): centred
# across the screen whichever way its stars fell, its lowest point `SIGN_CLEAR` over the capitals
# of the title's upper word.
func _seat_sign() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var drawn: Rect2 = sky_sign.sign_extent()
	sky_sign.anchor = Vector2(0.5 - drawn.get_center().x / screen.x,
			(_sign_foot - drawn.end.y) / screen.y)
	sky_sign.queue_redraw()
	pass

# The cap height of the title face at a size, measured off the font rather than guessed.
func _cap_height(size: int) -> float:
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = FACE.get_rids()[0]
	var at: Vector2i = Vector2i(size, 0)
	var glyph: int = server.font_get_glyph_index(rid, size, CAP_GLYPH.unicode_at(0), 0)
	server.font_render_glyph(rid, at, glyph)
	return -server.font_get_glyph_offset(rid, at, glyph).y

# Anchors a control to a horizontal band of the screen, from its top in pixels.
func _band(part: Control, top: float, bottom: float) -> void:
	part.anchor_left = 0.0
	part.anchor_right = 1.0
	part.anchor_top = 0.0
	part.anchor_bottom = 0.0
	part.offset_left = 0.0
	part.offset_right = 0.0
	part.offset_top = top
	part.offset_bottom = bottom
	pass

# Stands a pill centred across the screen with its top at a height, as wide as its words.
func _pill_at(part: Control, top: float) -> void:
	part.anchor_left = 0.5
	part.anchor_right = 0.5
	part.anchor_top = 0.0
	part.anchor_bottom = 0.0
	part.grow_horizontal = Control.GROW_DIRECTION_BOTH
	part.offset_left = 0.0
	part.offset_right = 0.0
	part.offset_top = top
	part.offset_bottom = top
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

# Sizes one menu pill against the window height, centred in its column.
func _dress(pip: Button, tall: float) -> void:
	if pip == null:
		return
	pip.custom_minimum_size = Vector2(tall * PILL_WIDE, tall * PILL_HIGH)
	pip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pass

# -------------------------------------------------------------------------------------------------

# Whether an event is a key or button press rather than a release or a move.
func _pressed(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	elif event is InputEventMouseButton:
		return event.pressed
	return event is InputEventJoypadButton and event.pressed

# Draws the constellation of the Dreamer of the newest save in the sky over the title, their
# star white and shining; nothing with no save.
func _show_sign() -> void:
	var newest: SaveEntry = SaveManager.latest()
	sky_sign.visible = newest != null
	if newest != null:
		var born: Race = GameState.dreamer()
		sky_sign.show_sign(Character.dreamer_sign(newest.leader), born.tint, born.shines)
		_seat_sign()
	pass

# Builds the main menu, one choice under the other: Continue (the newest save of any journey),
# New Game, Load Game, Settings and Exit.
func _build_menu() -> void:
	_wipe(menu)
	var newest: SaveEntry = SaveManager.latest()
	if newest != null:
		_pip(menu, tr("Continue"), _on_continue.bind(newest.path))
	_pip(menu, tr("New Game"), _on_new)
	if not SaveManager.journeys().is_empty():
		_pip(menu, tr("Load Game"), open_saves)
	_pip(menu, tr("Settings"), _on_settings)
	_pip(menu, tr("Exit"), _on_exit)
	_lay_out()
	var first: Button = menu.get_child(0) as Button if menu.get_child_count() > 0 else null
	if first != null:
		first.grab_focus()
	pass

# -------------------------------------------------------------------------------------------------

# Loads the newest save and flies into the world.
func _on_continue(path: String) -> void:
	if not GameState.load_save(path):
		notice.text = tr("That save could not be read.")
		AudioManager.play_press(&"refuse")
		return
	AudioManager.play_press(&"start")
	_start()
	pass

# Flies into the world once the browser has loaded a save.
func _on_loaded() -> void:
	saves.hide()
	_start()
	pass

# Opens the new-game page over the view.
func _on_new() -> void:
	_moment = Moment.ORIGIN
	menu.hide()
	saves.hide()
	upper.hide()
	lower.hide()
	sky_sign.hide()
	notice.text = ""
	new_game.open()
	pass

# Begins a new journey from the new-game page (saved at once, so it is listed from the start)
# and flies into the world.
func _on_begun(record: Character, mode: SaveData.Difficulty) -> void:
	var run: SaveData = GameState.new_run()
	run.difficulty = mode
	run.lead(record)
	GameState.begin_journey(run)
	new_game.hide()
	AudioManager.play_press(&"start")
	_start()
	pass

# Opens the settings page over the view.
func _on_settings() -> void:
	PauseMenu.open_settings()
	pass

# The settings page opening or closing over the menu: the menu and the title's words step aside
# while it is up, so they do not show through it, and come back once it closes.
func _on_settings_shown() -> void:
	if _moment != Moment.MENU:
		return
	if PauseMenu.settings_window.visible:
		menu.hide()
		upper.hide()
		lower.hide()
		sky_sign.hide()
	else:
		open_menu()
	pass

# Quits the game.
func _on_exit() -> void:
	get_tree().quit()
	pass

# The fly-in: the camera sweeps out over the party toward the desert, rising a little to clear
# the spur, the title fades, and the world loads.
func _start() -> void:
	_moment = Moment.LEAVING
	var fly: Tween = create_tween()
	fly.set_parallel(true)
	var goal: Vector3 = camera.global_position + Walker.flat(_gaze).normalized() * PAN_REACH \
			+ Vector3.UP * PAN_RISE
	fly.tween_property(camera, "global_position", goal, PAN_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for part: CanvasItem in [upper, lower, prompt, notice, menu, saves, sky_sign]:
		fly.tween_property(part, "modulate:a", 0.0, FADE_TIME)
	fly.chain().tween_callback(func() -> void: SceneManager.go_to(SceneManager.WORLD))
	pass

# -------------------------------------------------------------------------------------------------

# Empties a column of buttons.
func _wipe(nest: Control) -> void:
	Widgets.clear(nest)
	pass

# One choice of the menu, wired to what it does: the overlay's choice in the sand's inks, its
# words in the very middle.
func _pip(nest: Control, text: String, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.text = text
	pip.focus_mode = Control.FOCUS_ALL
	pip.theme_type_variation = &"ChoiceCentred"
	pip.pressed.connect(hit)
	nest.add_child(pip)
	return pip
