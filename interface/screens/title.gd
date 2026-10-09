class_name Title
extends Node3D

# The title, before a set of its own (TitleStage, after Deadlock's main menu; Roberto, October
# 2026), always drawn at full quality whatever the player's graphics, since it costs little
# (Settings.hold_full_quality()): a black sky with a breath of purple over white sand, nothing
# standing in it, the dunes running evenly away, the twin moons in the sky and a clean,
# straight horizon between, where sky and sand meld into each other at either end (`%Flair`,
# horizon_flair.gdshader). "BLACK SKIES" stands in white on the sky and "WHITE SANDS" in black on
# the sand, all in capitals, each as far from the horizon as the other and both one width
# (`_lay_out()`); the menu runs
# down the middle under them, one choice under the other as Elden Ring lays its own out, each as
# the pause overlay's are but in the sand's inks and centred (words alone, and the one in focus
# on a plate of the sky with the twin moons at its head).
#
# The interface draws with what the world has (the drawn layer), sparingly: the night's chart
# round the moons, which stands in the set itself (TitleStage), and nothing on the sand; the
# stars of the Dreamer's constellation, which the sky itself holds from the start; and over the
# set, once a button is pressed, one star
# that falls across the sky and lands where the Dreamer's own star stands, from which the
# Dreamer's constellation unravels over the title (`%Falling`, FallingStar; `%Sign`): the one
# sign the Dreamer has whatever they are named, turned so its first star is on the left, away
# from the moons, that star in the colours of the Dreamer Continue would bring back (the
# authored Dreamer's with no save), as their Party page shows it; set by eye, what is drawn of
# it centred across the screen and resting just over the upper word.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Moment { WAITING, MENU, SAVES, ORIGIN, LEAVING }

const FACE: FontFile = preload("res://assets/fonts/Cinzel-Black.otf")

const TITLE_RATIO: float = 0.105
const GAP_RATIO: float = 0.014
const CAP_GLYPH: String = "H"
const MENU_GAP: float = 0.06
const MENU_WIDE: float = 0.22
const CHOICE_HIGH: float = 52.0
const PROMPT_DROP: float = 0.1
const FADE_TIME: float = 0.75
const SKY_INK: Color = Color(1.0, 1.0, 1.0)
const SAND_INK: Color = Palette.INK
const SIGN_CLEAR: float = 24.0
const FLAIR_REACH: float = 0.4
const FLAIR_SPEED: float = 0.04
const UNRAVEL_TIME: float = 1.25
const STAR_LEAST: float = 0.5

# -------------------------------------------------------------------------------------------------

@onready var stage: TitleStage = %Stage
@onready var upper: Label = %Upper
@onready var lower: Label = %Lower
@onready var prompt: Label = %Prompt
@onready var notice: Label = %Notice
@onready var menu: VBoxContainer = %Menu
@onready var saves: Control = %Saves
@onready var saves_rule: Hairline = %Rule
@onready var browser: SaveBrowser = %Browser
@onready var new_game: NewGamePanel = %NewGame
@onready var sky_sign: SkyChart = %Sign
@onready var drawn: Control = %Drawn
@onready var falling: FallingStar = %Falling
@onready var flair: ColorRect = %Flair

var _moment: Moment = Moment.WAITING
var _sign_foot: float = 0.0
var _flair_clock: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the main menu and hides the saves; the first time, on the button that leaves the prompt,
# the star falls and the Dreamer's constellation unravels from it.
func open_menu() -> void:
	var first: bool = _moment == Moment.WAITING
	_moment = Moment.MENU
	prompt.hide()
	saves.hide()
	new_game.hide()
	upper.show()
	lower.show()
	drawn.show()
	menu.show()
	_build_menu()
	_show_sign(first)
	pass

# Shows every journey's saves (SaveBrowser) in place of the main menu and the title's words, on
# a page of its own as the new-game page is: named over a rule that draws itself.
func open_saves() -> void:
	_moment = Moment.SAVES
	_step_aside()
	notice.text = ""
	saves.show()
	saves_rule.draw_in()
	browser.open()
	browser.take_focus()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Frames the set at full quality, lays the title out and starts the music.
func _ready() -> void:
	Settings.hold_full_quality(true)
	menu.hide()
	saves.hide()
	notice.text = ""
	for part: Control in [notice, prompt, menu]:
		Widgets.set_sand(part, true)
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
	falling.landed.connect(func() -> void: sky_sign.unravel(UNRAVEL_TIME))
	get_viewport().size_changed.connect(_frame)
	_cast_sign()
	sky_sign.show()
	sky_sign.withhold()
	_frame()
	pass

# Gives the drawing back to the player's own graphics as the title goes.
func _exit_tree() -> void:
	Settings.hold_full_quality(false)
	pass

# Carries the horizon's flair along on a clock of the title's own, which stands still while the
# interface does (Widgets.still), the smoke holding as it was.
func _process(delta: float) -> void:
	if not Widgets.still:
		_flair_clock += delta * FLAIR_SPEED
	(flair.material as ShaderMaterial).set_shader_parameter(&"phase", _flair_clock)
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

# Frames the set for the screen and lays the title out against it.
func _frame() -> void:
	stage.frame(get_viewport().get_visible_rect().size)
	_lay_out()
	pass

# Where the horizon falls on the screen, in pixels from the top.
func _horizon_y() -> float:
	return stage.horizon_y()

# Sizes and places every part of the title against the window and the set: the words split at the
# horizon, both in capitals so every letter is one height (Roberto, October 2026), "BLACK SKIES"
# standing on a baseline `gap` over it and "WHITE SANDS" hanging with its capitals `gap` under
# it, and the narrower of the two set a little wider apart so both are one width; the lines
# drawn over the set, the menu, the prompt, the notice and the constellation.
func _lay_out() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var line_y: float = _horizon_y()
	var huge: int = roundi(screen.y * TITLE_RATIO)
	var gap: float = screen.y * GAP_RATIO
	var rise: float = FACE.get_ascent(huge)
	var line: float = FACE.get_height(huge)
	var cap: float = _glyph_height(huge, CAP_GLYPH)
	var wide: float = maxf(_word_wide(upper, huge), _word_wide(lower, huge))
	upper.add_theme_constant_override(&"line_spacing", 0)
	lower.add_theme_constant_override(&"line_spacing", 0)
	upper.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_band(upper, line_y - gap - rise, line_y - gap - rise + line)
	upper.offset_left = float(_ink(upper, huge, SKY_INK, wide))
	lower.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_band(lower, line_y + gap + cap - rise, line_y + gap + cap - rise + line)
	lower.offset_left = float(_ink(lower, huge, SAND_INK, wide))
	_lay_lines(screen, line_y)
	var below: float = line_y + gap + cap + screen.y * MENU_GAP
	_lay_menu(screen, below)
	_centre_at(prompt, below + screen.y * PROMPT_DROP)
	_band(notice, below + _menu_high() + 12.0, below + _menu_high() + 12.0)
	_sign_foot = line_y - gap - cap - SIGN_CLEAR
	_seat_sign()
	pass

# Gives what is drawn in the set and over it what it needs of the screen: the chart's circles
# round the moons the sky's inks, with lines as thick as the interface draws its own; and the
# flair the horizon whose ends meld (the very row the sand is drawn up to, which it must be
# given exactly).
func _lay_lines(screen: Vector2, line_y: float) -> void:
	var paint: ShaderMaterial = flair.material as ShaderMaterial
	stage.ink_orbit(sky_sign.get_theme_color(&"line", &"SkyChart"),
			sky_sign.get_theme_color(&"star", &"SkyChart"),
			SkyChart.LINE * float(get_window().size.y) / screen.y)
	paint.set_shader_parameter(&"horizon", line_y / screen.y)
	paint.set_shader_parameter(&"reach", FLAIR_REACH)
	pass

# Lays the menu down the middle under the words, every choice as wide as the others.
func _lay_menu(screen: Vector2, below: float) -> void:
	var wide: float = screen.x * MENU_WIDE
	_place(menu, Rect2((screen.x - wide) * 0.5, below, wide, _menu_high()))
	for pip: Button in _choices():
		pip.custom_minimum_size = Vector2(wide, CHOICE_HIGH)
	pass

# How tall the menu stands, every choice and the gaps between them.
func _menu_high() -> float:
	var rows: int = maxi(_choices().size(), 1)
	return CHOICE_HIGH * float(rows) + float(menu.get_theme_constant(&"separation")) \
			* float(rows - 1)

# The menu's choices from the top down: its buttons, and not the keeper of its focus, which
# stands among its children (FocusKeeper.watch()) and is alone there until the menu is built.
func _choices() -> Array[Button]:
	var found: Array[Button] = []
	for child: Node in menu.get_children():
		if child is Button:
			found.append(child as Button)
	return found

# Stands the constellation in the sky by what is drawn of it (`SkyChart.sign_extent()`): centred
# across the screen whichever way its stars fell, its lowest point `SIGN_CLEAR` over the capitals
# of the title's upper word.
func _seat_sign() -> void:
	var screen: Vector2 = get_viewport().get_visible_rect().size
	var drawn_part: Rect2 = sky_sign.sign_extent()
	sky_sign.anchor = Vector2(0.5 - drawn_part.get_center().x / screen.x,
			(_sign_foot - drawn_part.end.y) / screen.y)
	sky_sign.queue_redraw()
	_light_sign()
	pass

# Has the sky itself hold a star where each star of the constellation stands, but its first
# (which is the one that falls): the lines then join stars of the sky's own, there from the
# start, the larger of the sign's the brighter (the smallest at `STAR_LEAST` of the brightest a
# star of the field comes).
func _light_sign() -> void:
	var sides: PackedFloat32Array = sky_sign.sides()
	var points: PackedVector2Array = []
	var lights: PackedFloat32Array = []
	for index: int in range(1, sides.size()):
		points.append(sky_sign.global_position + sky_sign.star_at(index))
		lights.append(lerpf(STAR_LEAST, 1.0, sides[index] / sides[1]))
	stage.light_stars(points, lights)
	pass

# How high a letter of the title face stands over its baseline at a size (a capital's height),
# measured off the font rather than guessed.
func _glyph_height(size: int, letter: String) -> float:
	var server: TextServer = TextServerManager.get_primary_interface()
	var rid: RID = FACE.get_rids()[0]
	var at: Vector2i = Vector2i(size, 0)
	var glyph: int = server.font_get_glyph_index(rid, size, letter.unicode_at(0), 0)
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

# Stands a control centred across the screen with its top at a height, as wide as it asks to be
# (a band as wide as its words).
func _centre_at(part: Control, top: float) -> void:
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

# Stands a control on a rect of the screen, in pixels from its top left.
func _place(part: Control, rect: Rect2) -> void:
	part.anchor_left = 0.0
	part.anchor_right = 0.0
	part.anchor_top = 0.0
	part.anchor_bottom = 0.0
	part.offset_left = rect.position.x
	part.offset_top = rect.position.y
	part.offset_right = rect.end.x
	part.offset_bottom = rect.end.y
	pass

# How wide a title word runs in capitals in its face at a size, its letters as the face sets them.
func _word_wide(part: Label, size: int) -> float:
	return FACE.get_string_size(part.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1.0, size).x

# Paints a title word in capitals in its face at a size and colour (Roberto's lettering, set by
# hand), its letters set so much further apart that it runs as wide as `wide`, and says how far
# apart that is: the face adds it after the last letter too, so the word's band is begun that
# much later to keep the letters in the middle.
func _ink(part: Label, size: int, tint: Color, wide: float) -> int:
	var words: String = part.text.to_upper()
	var spread: FontVariation = FontVariation.new()
	spread.base_font = FACE
	spread.spacing_glyph = roundi((wide - _word_wide(part, size))
			/ float(maxi(words.length() - 1, 1)))
	part.uppercase = true
	part.add_theme_font_override(&"font", spread)
	part.add_theme_font_size_override(&"font_size", size)
	part.add_theme_color_override(&"font_color", tint)
	part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return spread.spacing_glyph

# -------------------------------------------------------------------------------------------------

# Whether an event is a key or button press rather than a release or a move.
func _pressed(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	elif event is InputEventMouseButton:
		return event.pressed
	return event is InputEventJoypadButton and event.pressed

# Casts the Dreamer's constellation, its first star coloured from the Dreamer the newest save
# holds just as their Party page does it (CharacterProfile), or from the authored Dreamer with no
# save that reads; and says who that is. The sign is the same whoever they are, so asked for
# again it only takes the colour.
func _cast_sign() -> Character:
	var newest: SaveEntry = SaveManager.latest()
	var run: SaveData = SaveManager.load_save(newest.path) if newest != null else null
	var dreamer: Character = run.leader() if run != null \
			else Character.template(NewGamePanel.SUGGESTED)
	sky_sign.show_sign(dreamer.sign_key(), dreamer.star_tint(), dreamer.star_shines(),
			dreamer.sign_leads_left())
	return dreamer

# Stands the Dreamer's constellation in the sky over the title. It is cast from the start and
# held back, the sky holding its stars meanwhile (`_light_sign()`): arriving, the star falls to
# where its first star stands and the sign unravels from it as it lands; otherwise it is there
# whole, a star caught still falling landing at once.
func _show_sign(arriving: bool) -> void:
	var dreamer: Character = _cast_sign()
	sky_sign.show()
	_seat_sign()
	if arriving and not Widgets.still:
		falling.fall_to(sky_sign.global_position + sky_sign.lead_at(), dreamer.star_tint())
	elif falling.falling():
		falling.land()
	elif sky_sign.withheld():
		sky_sign.unravel(0.0)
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
	var choices: Array[Button] = _choices()
	if not choices.is_empty():
		choices[0].grab_focus()
	pass

# The menu, the title's words, its lines and the constellation step aside for a page laid over
# the view.
func _step_aside() -> void:
	menu.hide()
	upper.hide()
	lower.hide()
	drawn.hide()
	sky_sign.hide()
	pass

# -------------------------------------------------------------------------------------------------

# Loads the newest save and goes into the world.
func _on_continue(path: String) -> void:
	if not GameState.load_save(path):
		notice.text = tr("That save could not be read.")
		AudioManager.play_press(&"refuse")
		return
	AudioManager.play_press(&"start")
	_start()
	pass

# Goes into the world once the browser has loaded a save.
func _on_loaded() -> void:
	saves.hide()
	_start()
	pass

# Opens the new-game page over the view.
func _on_new() -> void:
	_moment = Moment.ORIGIN
	_step_aside()
	saves.hide()
	notice.text = ""
	new_game.open()
	pass

# Begins a new journey from the new-game page (saved at once, so it is listed from the start)
# and goes into the world.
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
		_step_aside()
	else:
		open_menu()
	pass

# Quits the game.
func _on_exit() -> void:
	get_tree().quit()
	pass

# Leaves for the world: the screen fades to black, the twin moons glowing in its corner while
# the world loads, and fades in on it (SceneManager). Nothing of the title moves meanwhile
# (Roberto, October 2026: no zoom into the desert).
func _start() -> void:
	_moment = Moment.LEAVING
	SceneManager.go_to(SceneManager.WORLD, FADE_TIME)
	pass

# -------------------------------------------------------------------------------------------------

# Empties a column of its buttons, leaving what else stands in it: the keeper of its focus,
# which a plain clearing would free with them, so that a focus lost over the menu was never
# given back.
func _wipe(nest: Control) -> void:
	for old: Node in nest.get_children():
		if old is Control:
			nest.remove_child(old)
			old.queue_free()
	pass

# One choice of the menu, wired to what it does, a soft light behind its words while it rests
# (WordGlow), since it stands on the sand with nothing under it.
func _pip(nest: Control, text: String, hit: Callable) -> Button:
	var pip: Button = Button.new()
	pip.text = text
	pip.focus_mode = Control.FOCUS_ALL
	pip.theme_type_variation = &"ChoiceCentred"
	pip.pressed.connect(hit)
	nest.add_child(pip)
	WordGlow.behind(pip)
	return pip
