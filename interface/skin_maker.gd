class_name SkinMaker
extends SceneTree

# Writes the interface's two themes from the palette and the fonts: `skin.tres`, the sky, which is
# the project's theme and dresses every control in the game, and `sand.tres`, the same controls
# on sand, which a part of the interface wears as its own `theme` while it is the one in focus
# (Widgets.SAND), so everything inside it turns over at once. Every look the interface has is
# made here: a screen picks one by its type variation (`Name`, `Caption`, `Plate`, `Pill` and
# the rest) and never overrides it. The coloured pictures a theme needs (the slider's grabber,
# the toggles) are drawn here from the palette too and written as SVG files under
# `interface/marks/`, beside the white shapes a control tints itself. Run it after changing
# anything here or in Palette:
#
#   Godot --headless --path . --script res://interface/skin_maker.gd
#
# When it has drawn a mark anew it says so and saves nothing: import the project, so the engine
# knows the new files, and run it again.
# The interface probe checks that the saved themes still match what this builds.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Ground { SKY, SAND }

# -------------------------------------------------------------------------------------------------

const SKY_PATH: String = "res://interface/skin.tres"
const SAND_PATH: String = "res://interface/sand.tres"
const READ_FACE: String = "res://assets/fonts/Spectral-Regular.ttf"
const READ_STRONG_FACE: String = "res://assets/fonts/Spectral-SemiBold.ttf"
const READ_ITALIC_FACE: String = "res://assets/fonts/Spectral-Italic.ttf"
const SLAB_FACE: String = "res://assets/fonts/ZillaSlab-Bold.ttf"
const SLAB_QUIET_FACE: String = "res://assets/fonts/ZillaSlab-Medium.ttf"
const DISPLAY_FACE: String = "res://assets/fonts/Cinzel-Variable.ttf"
const MARKS: String = "res://interface/marks/%s.svg"
const DISC_MARK: String = "res://interface/marks/disc.svg"
const CHEVRON_MARK: String = "res://interface/marks/chevron.svg"

const DISPLAY_SIZE: int = 48
const HEADING_SIZE: int = 32
const NAME_SIZE: int = 24
const READ_SIZE: int = 20
const CARD_SIZE: int = 18
const LABEL_SIZE: int = 16
const PILL_ROUND: int = 64
const CAPTION_SPACING: int = 2
const DISPLAY_SPACING: int = 3
const DISPLAY_WEIGHT: int = 600
const GRABBER_SIZE: float = 20.0
const TOGGLE_SIZE: Vector2 = Vector2(44.0, 24.0)
const BAND_ALPHA: float = 0.92
const SURFACE_SIDE: int = 96
const BRACKET_LENGTH: int = 18
const SLANT: Vector2 = Vector2(0.18, 0.0)

# -------------------------------------------------------------------------------------------------

static var _drawn_anew: PackedStringArray = []

# -------------------------------------------------------------------------------------------------

# The colours and faces a theme is built with: the same names on either ground, different inks.
class Kit:
	var text: Color = Palette.MOON
	var second: Color = Palette.DUSK
	var plate: Color = Palette.NIGHT
	var lifted: Color = Palette.NIGHT_LIFTED
	var well: Color = Palette.SKY
	var fill: Color = Palette.MOON
	var ground: Color = Palette.SKY
	var focus: Color = Palette.SAND
	var focus_text: Color = Palette.INK
	var chip: Color = Palette.NIGHT
	var rule: Color = Palette.STONE
	var called: String = "sky"
	var plate_top: Color = Palette.NIGHT_HIGH
	var plate_bottom: Color = Palette.NIGHT
	var lifted_top: Color = Palette.NIGHT_HIGH.lightened(0.08)
	var lifted_bottom: Color = Palette.NIGHT_LIFTED
	var focus_top: Color = Palette.SAND_LIT
	var focus_bottom: Color = Palette.DUNE_DEEP
	var deep_top: Color = Color(Palette.SKY, 0.96)
	var deep_bottom: Color = Color(Palette.HORIZON, 0.96)
	var glint: Color = Color(Palette.MOON, 0.22)
	var rim: Color = Color(Palette.DUSK, 0.5)
	var read: Font = null
	var read_strong: Font = null
	var read_italic: Font = null
	var slab: Font = null
	var slab_quiet: Font = null
	var spaced: Font = null
	var figures: Font = null
	var display: Font = null
	var disc: Texture2D = null
	var chevron: Texture2D = null

# =================================================================================================
# METHODS
# =================================================================================================

# The theme of one ground, built from scratch.
static func build(ground: Ground) -> Theme:
	var kit: Kit = _kit(ground)
	var made: Theme = Theme.new()
	made.default_font = kit.read
	made.default_font_size = READ_SIZE
	_labels(made, kit)
	_bands(made, kit)
	_buttons(made, kit)
	_choices(made, kit)
	_panels(made, kit)
	_gauges(made, kit)
	_toggles(made, kit, ground)
	_fields(made, kit)
	_lists(made, kit)
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# Writes both themes and quits, for a run with --script; or, when a mark was drawn anew, says
# to import the project first.
func _initialize() -> void:
	var sky: Theme = SkinMaker.build(Ground.SKY)
	var sand: Theme = SkinMaker.build(Ground.SAND)
	if not _drawn_anew.is_empty():
		print("SKIN drew %s anew: import the project, then run this again"
				% ", ".join(_drawn_anew))
		quit()
		return
	var sky_saved: Error = ResourceSaver.save(sky, SKY_PATH)
	var sand_saved: Error = ResourceSaver.save(sand, SAND_PATH)
	print("SKIN sky %s sand %s" % [error_string(sky_saved), error_string(sand_saved)])
	quit()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The inks and faces of one ground: moonlight on the sky, ink on the sand.
static func _kit(ground: Ground) -> Kit:
	var kit: Kit = Kit.new()
	if ground == Ground.SAND:
		kit.text = Palette.INK
		kit.second = Palette.STONE
		kit.plate = Palette.SAND
		kit.lifted = Palette.SAND
		kit.well = Palette.DUNE
		kit.fill = Palette.INK
		kit.ground = Palette.SAND
		kit.focus = Palette.INK
		kit.focus_text = Palette.MOON
		kit.chip = Palette.DUNE
		kit.rule = Palette.DUNE
		kit.called = "sand"
		kit.plate_top = Palette.SAND_LIT
		kit.plate_bottom = Palette.DUNE_DEEP
		kit.lifted_top = Palette.SAND_LIT
		kit.lifted_bottom = Palette.DUNE
		kit.focus_top = Palette.NIGHT_HIGH
		kit.focus_bottom = Palette.INK
		kit.deep_top = Palette.SAND_LIT
		kit.deep_bottom = Palette.DUNE_DEEP
		kit.glint = Color(Color.WHITE, 0.8)
		kit.rim = Color(Palette.STONE, 0.45)
	kit.read = load(READ_FACE) as Font
	kit.read_strong = load(READ_STRONG_FACE) as Font
	kit.read_italic = load(READ_ITALIC_FACE) as Font
	kit.slab = load(SLAB_FACE) as Font
	kit.slab_quiet = load(SLAB_QUIET_FACE) as Font
	kit.spaced = _varied(SLAB_FACE, CAPTION_SPACING, {}, {})
	kit.figures = _varied(SLAB_FACE, 0, {"tnum": 1}, {})
	kit.display = _varied(DISPLAY_FACE, DISPLAY_SPACING, {}, {"wght": DISPLAY_WEIGHT})
	kit.disc = load(DISC_MARK) as Texture2D
	kit.chevron = load(CHEVRON_MARK) as Texture2D
	return kit

# A face with its letters spaced, its features turned on or its axes set.
static func _varied(path: String, spacing: int, features: Dictionary, axes: Dictionary) -> Font:
	var made: FontVariation = FontVariation.new()
	made.base_font = load(path) as Font
	made.spacing_glyph = spacing
	made.opentype_features = features
	made.variation_opentype = axes
	return made

# The text styles: what reads, what names, what counts and what labels, each in the ink of its
# ground.
static func _labels(made: Theme, kit: Kit) -> void:
	_label_kind(made, &"Label", kit.read, READ_SIZE, kit.text)
	_label_kind(made, &"Display", kit.display, DISPLAY_SIZE, kit.text)
	_label_kind(made, &"Heading", kit.slab, HEADING_SIZE, kit.text)
	_label_kind(made, &"Name", kit.slab, NAME_SIZE, kit.text)
	_label_kind(made, &"Strong", kit.slab, READ_SIZE, kit.text)
	_label_kind(made, &"StrongQuiet", kit.slab_quiet, READ_SIZE, kit.second)
	_label_kind(made, &"Tag", kit.slab, LABEL_SIZE, kit.text)
	_label_kind(made, &"NameQuiet", kit.slab_quiet, NAME_SIZE, kit.second)
	_label_kind(made, &"Figure", kit.figures, NAME_SIZE, kit.text)
	_label_kind(made, &"Tally", kit.figures, LABEL_SIZE, kit.text)
	_label_kind(made, &"Caption", kit.spaced, LABEL_SIZE, kit.second)
	_label_kind(made, &"Flavour", kit.read_italic, READ_SIZE, kit.second)
	_label_kind(made, &"Speech", kit.read, NAME_SIZE, kit.text)
	_label_kind(made, &"Detail", kit.read, LABEL_SIZE, kit.text)
	_label_kind(made, &"Note", kit.read, LABEL_SIZE, kit.second)
	_label_kind(made, &"Barred", kit.slab, LABEL_SIZE, Palette.NIGHTMARE)
	_label_kind(made, &"KeyCap", kit.slab, LABEL_SIZE, kit.focus_text,
			_box(kit.text, 10.0, 1.0, PILL_ROUND))
	_label_kind(made, &"PromptPill", kit.slab, NAME_SIZE, Palette.INK,
			_box(Color(Palette.MOON, 0.9), 40.0, 8.0, PILL_ROUND))
	var underline: StyleBoxFlat = _box(Color.TRANSPARENT, 0.0, 0.0)
	underline.border_color = kit.text
	underline.border_width_bottom = 3
	underline.content_margin_bottom = 4.0
	_label_kind(made, &"TabOn", kit.slab, NAME_SIZE, kit.text, underline)
	var level: StyleBoxEmpty = StyleBoxEmpty.new()
	level.content_margin_bottom = 7.0
	_label_kind(made, &"TabOff", kit.slab_quiet, NAME_SIZE, kit.second, level)
	pass

# The words that stand straight on the world, each on a band of its own rather than an outline,
# slanted forward, the same on either ground. A Nightmare's name stands on a pale band in ink, as
# the Nightmares are the black side; the one aimed at turns gold.
static func _bands(made: Theme, kit: Kit) -> void:
	var night: Color = Color(Palette.NIGHT, BAND_ALPHA)
	var pale: Color = Color(Palette.DUNE, BAND_ALPHA)
	_label_kind(made, &"Alert", kit.slab, LABEL_SIZE, Palette.MOON,
			_slanted(Palette.NIGHTMARE, 12.0, 2.0))
	_label_kind(made, &"Banner", kit.display, HEADING_SIZE, Palette.MOON,
			_slanted(Color(Palette.SKY, 0.82), 48.0, 10.0))
	_label_kind(made, &"Hint", kit.slab_quiet, READ_SIZE, Palette.MOON,
			_slanted(Color(Palette.SKY, 0.86), 24.0, 8.0))
	_label_kind(made, &"WorldLine", kit.slab, READ_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"WorldLine", 6)
	made.set_color(&"font_outline_color", &"WorldLine", Color(Palette.SKY, 0.7))
	_label_kind(made, &"Round", kit.display, NAME_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"Round", 8)
	made.set_color(&"font_outline_color", &"Round", Color(Palette.SKY, 0.7))
	_label_kind(made, &"PlateName", kit.slab, LABEL_SIZE, Palette.INK, _slanted(pale, 10.0, 1.0))
	var lit: StyleBoxFlat = _slanted(pale, 10.0, 1.0)
	lit.border_color = Palette.SORA
	lit.border_width_top = 3
	lit.content_margin_top = 4.0
	_label_kind(made, &"PlateNameLit", kit.slab, LABEL_SIZE, Palette.INK, lit)
	_label_kind(made, &"PlateNameAimed", kit.slab, LABEL_SIZE, Palette.INK,
			_slanted(Palette.SORA, 10.0, 1.0))
	_label_kind(made, &"IntentHarm", kit.slab, LABEL_SIZE, Palette.NIGHTMARE.lightened(0.2),
			_slanted(night, 10.0, 1.0))
	_label_kind(made, &"IntentAid", kit.slab, LABEL_SIZE, Palette.MOON, _slanted(night, 10.0, 1.0))
	_label_kind(made, &"FloatingText", kit.figures, HEADING_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"FloatingText", 8)
	made.set_color(&"font_outline_color", &"FloatingText", Palette.INK)
	pass

# The plain button, a plate that turns over to the other ground when it is pointed at or holds
# the focus; the card a battle menu lays an action on; the command along the menu's foot; a row
# or a portrait whose words are its own children (it turns over by its theme, Widgets); a ring
# slot; and a button standing over a picture (the map).
static func _buttons(made: Theme, kit: Kit) -> void:
	_button_kind(made, &"Button", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 16.0, 8.0),
			_plate(kit, "focus", 16.0, 8.0), _plate(kit, "focus", 16.0, 8.0))
	made.set_constant(&"h_separation", &"Button", 10)
	for kind: StringName in [&"Warned", &"Listening"]:
		made.set_type_variation(kind, &"Button")
		made.set_color(&"font_color", kind, Palette.NIGHTMARE.lightened(0.2) if kind == &"Warned"
				else Palette.SORA)
	_button_kind(made, &"Card", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 0.0, 0.0, 12),
			_plate(kit, "lifted", 0.0, 0.0, 12), StyleBoxEmpty.new())
	_button_kind(made, &"Command", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 12.0, 8.0),
			_plate(kit, "lifted", 12.0, 8.0), StyleBoxEmpty.new())
	var hollow: StyleBoxTexture = _plate(kit, "plate", 6.0, 6.0) as StyleBoxTexture
	hollow.modulate_color = Color(1.0, 1.0, 1.0, 0.55)
	_button_kind(made, &"SlotEmpty", kit.slab, LABEL_SIZE, kit, hollow,
			_plate(kit, "focus", 6.0, 6.0), _plate(kit, "focus", 6.0, 6.0))
	made.set_color(&"font_color", &"SlotEmpty", kit.second)
	_button_kind(made, &"SlotWorn", kit.slab, LABEL_SIZE, kit, _plate(kit, "plate", 6.0, 6.0),
			_plate(kit, "focus", 6.0, 6.0), _plate(kit, "focus", 6.0, 6.0))
	_button_kind(made, &"Cell", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 4.0, 4.0),
			_plate(kit, "lifted", 4.0, 4.0), StyleBoxEmpty.new())
	_button_kind(made, &"Overlay", kit.slab, READ_SIZE, kit,
			_slanted(Color(Palette.SKY, 0.8), 20.0, 8.0), _plate(kit, "focus", 20.0, 8.0),
			_plate(kit, "focus", 20.0, 8.0))
	made.set_constant(&"icon_max_width", &"Button", 16)
	_button_kind(made, &"Bare", kit.slab, READ_SIZE, kit, StyleBoxEmpty.new(),
			StyleBoxEmpty.new(), StyleBoxEmpty.new())
	for kind: StringName in [&"Card", &"Command", &"Cell"]:
		made.set_stylebox(&"pressed", kind, made.get_stylebox(&"normal", kind))
		made.set_stylebox(&"hover_pressed", kind, made.get_stylebox(&"normal", kind))
		for state: StringName in [&"font_hover_color", &"font_pressed_color",
				&"font_hover_pressed_color", &"icon_hover_color", &"icon_pressed_color"]:
			made.set_color(state, kind, kit.text)
	made.set_constant(&"icon_max_width", &"CheckButton", 0)
	for state: StringName in [&"pressed", &"hover_pressed"]:
		made.set_stylebox(state, &"CheckButton", made.get_stylebox(&"normal" if state == &"pressed"
				else &"hover", &"Button"))
	made.set_color(&"font_pressed_color", &"CheckButton", kit.text)
	made.set_icon(&"arrow", &"OptionButton", kit.chevron)
	made.set_constant(&"modulate_arrow", &"OptionButton", 1)
	made.set_constant(&"arrow_margin", &"OptionButton", 12)
	pass

# The choices of a menu: the title's pills, the pause overlay's list with the moon at the one in
# focus, and the pockets along the head of a page.
static func _choices(made: Theme, kit: Kit) -> void:
	_button_kind(made, &"Pill", kit.slab, NAME_SIZE, kit,
			_box(Color(Palette.MOON, 0.9), 40.0, 6.0, PILL_ROUND),
			_box(Palette.SKY, 40.0, 6.0, PILL_ROUND), _box(Palette.SKY, 40.0, 6.0, PILL_ROUND))
	for state: StringName in [&"font_color", &"font_disabled_color"]:
		made.set_color(state, &"Pill", Palette.INK)
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color",
			&"font_hover_pressed_color"]:
		made.set_color(state, &"Pill", Palette.MOON)
	var rest: StyleBoxEmpty = StyleBoxEmpty.new()
	rest.content_margin_left = 14.0
	rest.content_margin_right = 24.0
	rest.content_margin_top = 6.0
	rest.content_margin_bottom = 6.0
	var lit: StyleBoxFlat = _slanted(Palette.SAND, 14.0, 6.0)
	lit.content_margin_right = 24.0
	_button_kind(made, &"Choice", kit.slab, HEADING_SIZE, kit, rest, lit, lit)
	made.set_color(&"font_color", &"Choice", Palette.MOON)
	made.set_icon(&"icon", &"Choice", kit.disc)
	made.set_constant(&"icon_max_width", &"Choice", 14)
	made.set_constant(&"h_separation", &"Choice", 14)
	made.set_color(&"icon_normal_color", &"Choice", Color.TRANSPARENT)
	made.set_color(&"icon_disabled_color", &"Choice", Color.TRANSPARENT)
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color",
			&"font_hover_pressed_color", &"icon_hover_color", &"icon_focus_color",
			&"icon_pressed_color", &"icon_hover_pressed_color"]:
		made.set_color(state, &"Choice", Palette.INK)
	var under: StyleBoxFlat = _box(Color.TRANSPARENT, 4.0, 0.0)
	under.border_color = kit.text
	under.border_width_bottom = 3
	under.content_margin_bottom = 4.0
	var level: StyleBoxEmpty = StyleBoxEmpty.new()
	level.content_margin_left = 4.0
	level.content_margin_right = 4.0
	level.content_margin_bottom = 7.0
	_button_kind(made, &"PocketOn", kit.slab, NAME_SIZE, kit, under, under, under)
	_button_kind(made, &"PocketOff", kit.slab_quiet, NAME_SIZE, kit, level, level, level)
	for state: StringName in [&"font_color", &"font_hover_color", &"font_focus_color",
			&"font_pressed_color", &"font_hover_pressed_color"]:
		made.set_color(state, &"PocketOn", kit.text)
		made.set_color(state, &"PocketOff", kit.second if state == &"font_color" else kit.text)
	pass

# The surfaces: the ground every window stands on (darkening toward the violet of the horizon,
# its square corners bracketed and its cut ones drawn), the plate a card is, the ledger down a
# card's side, a chip, the log, a plate banded gold to say it can be aimed at or is, and the marks
# of the two sides.
static func _panels(made: Theme, kit: Kit) -> void:
	for kind: StringName in [&"PanelContainer", &"Panel"]:
		made.set_stylebox(&"panel", kind, _plate(kit, "deep", 16.0, 16.0, 12, true))
	_panel_kind(made, &"Sheet", _plate(kit, "deep", 32.0, 28.0, 16, true))
	_panel_kind(made, &"Plate", _plate(kit, "plate", 12.0, 10.0))
	_panel_kind(made, &"Frame", _plate(kit, "plate", 4.0, 4.0, 6))
	_panel_kind(made, &"PlateAimable", _plate(kit, "plate", 12.0, 13.0, 8, false,
			Color(Palette.SORA, 0.55), 3))
	_panel_kind(made, &"PlateAimed", _plate(kit, "plate", 12.0, 14.0, 8, false, Palette.SORA, 4))
	_panel_kind(made, &"Ledger", _box(Palette.SKY, 8.0, 12.0))
	_panel_kind(made, &"Chip", _box(Color(kit.chip, BAND_ALPHA), 6.0, 1.0))
	_panel_kind(made, &"Log", _plate(kit, "deep", 16.0, 12.0, 8, true))
	_panel_kind(made, &"Clear", StyleBoxEmpty.new())
	for kind: StringName in [&"SideAlly", &"SideFoe"]:
		made.set_type_variation(kind, &"Panel")
		var mark: StyleBoxFlat = _box(Palette.MOON if kind == &"SideAlly" else Palette.INK, 0.0,
				0.0)
		mark.border_color = Palette.MOON
		mark.set_border_width_all(0 if kind == &"SideAlly" else 1)
		made.set_stylebox(&"panel", kind, mark)
	made.set_stylebox(&"panel", &"TooltipPanel", _plate(kit, "plate", 12.0, 8.0))
	made.set_font(&"font", &"TooltipLabel", kit.read)
	made.set_font_size(&"font_size", &"TooltipLabel", LABEL_SIZE)
	made.set_color(&"font_color", &"TooltipLabel", kit.text)
	var rule: StyleBoxLine = StyleBoxLine.new()
	rule.color = kit.rule
	rule.thickness = 1
	made.set_stylebox(&"separator", &"HSeparator", rule)
	made.set_constant(&"separation", &"HSeparator", 16)
	pass

# The bars: the party's Life in moonlight on the ground's own well, a Nightmare's in ink on a pale
# one, as the two sides are.
static func _gauges(made: Theme, kit: Kit) -> void:
	made.set_stylebox(&"background", &"ProgressBar", _box(kit.well, 0.0, 0.0))
	made.set_stylebox(&"fill", &"ProgressBar", _box(kit.fill, 0.0, 0.0))
	made.set_font(&"font", &"ProgressBar", kit.figures)
	made.set_font_size(&"font_size", &"ProgressBar", LABEL_SIZE)
	made.set_color(&"font_color", &"ProgressBar", kit.text)
	made.set_type_variation(&"GaugeFoe", &"ProgressBar")
	made.set_stylebox(&"background", &"GaugeFoe", _box(Color(Palette.DUNE, BAND_ALPHA), 0.0,
			0.0))
	made.set_stylebox(&"fill", &"GaugeFoe", _box(Palette.INK, 0.0, 0.0))
	made.set_color(&"font_color", &"GaugeFoe", Palette.MOON)
	made.set_constant(&"outline_size", &"GaugeFoe", 4)
	made.set_color(&"font_outline_color", &"GaugeFoe", Palette.INK)
	pass

# The slider and the toggle, drawn from the palette in the ground's own ink.
static func _toggles(made: Theme, kit: Kit, ground: Ground) -> void:
	for kind: StringName in [&"HSlider", &"VSlider"]:
		var across: float = 0.0 if kind == &"HSlider" else 3.0
		var down: float = 3.0 if kind == &"HSlider" else 0.0
		made.set_stylebox(&"slider", kind, _box(kit.well, across, down))
		made.set_stylebox(&"grabber_area", kind, _box(kit.fill, across, down))
		made.set_stylebox(&"grabber_area_highlight", kind, _box(kit.fill, across, down))
	var dark: bool = ground == Ground.SKY
	var called: String = "sky" if dark else "sand"
	var grabber: Texture2D = _mark("grabber_" + called, _disc_svg(kit.fill))
	var resting: Texture2D = _mark("grabber_off_" + called, _disc_svg(kit.second))
	for kind: StringName in [&"HSlider", &"VSlider"]:
		made.set_icon(&"grabber", kind, grabber)
		made.set_icon(&"grabber_highlight", kind, grabber)
		made.set_icon(&"grabber_disabled", kind, resting)
	var on: Texture2D = _mark("toggle_on_" + called, _toggle_svg(Palette.MOON if dark
			else Palette.INK, Palette.INK if dark else Palette.SAND, true))
	var off: Texture2D = _mark("toggle_off_" + called, _toggle_svg(Palette.SKY if dark
			else Palette.DUNE, Palette.DUSK if dark else Palette.STONE, false))
	for side: String in ["", "_mirrored"]:
		made.set_icon(StringName("checked" + side), &"CheckButton", on)
		made.set_icon(StringName("checked_disabled" + side), &"CheckButton", on)
		made.set_icon(StringName("unchecked" + side), &"CheckButton", off)
		made.set_icon(StringName("unchecked_disabled" + side), &"CheckButton", off)
	pass

# The text field: a plate, underlined in the ground's ink while it is being written in.
static func _fields(made: Theme, kit: Kit) -> void:
	made.set_stylebox(&"normal", &"LineEdit", _box(kit.plate, 12.0, 8.0))
	made.set_stylebox(&"read_only", &"LineEdit", _box(kit.plate, 12.0, 8.0))
	var writing: StyleBoxFlat = _box(Color.TRANSPARENT, 12.0, 8.0)
	writing.border_color = kit.text
	writing.border_width_bottom = 3
	made.set_stylebox(&"focus", &"LineEdit", writing)
	made.set_font(&"font", &"LineEdit", kit.read)
	made.set_color(&"font_color", &"LineEdit", kit.text)
	made.set_color(&"caret_color", &"LineEdit", kit.text)
	made.set_color(&"font_placeholder_color", &"LineEdit", kit.second)
	made.set_color(&"font_uneditable_color", &"LineEdit", kit.second)
	made.set_color(&"selection_color", &"LineEdit", Color(Palette.TOWER, 0.5))
	made.set_color(&"default_color", &"RichTextLabel", kit.text)
	made.set_font(&"normal_font", &"RichTextLabel", kit.read)
	made.set_font(&"bold_font", &"RichTextLabel", kit.read_strong)
	made.set_font(&"italics_font", &"RichTextLabel", kit.read_italic)
	made.set_font(&"bold_italics_font", &"RichTextLabel", kit.read_strong)
	for size: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size",
			&"bold_italics_font_size"]:
		made.set_font_size(size, &"RichTextLabel", READ_SIZE)
	for kind: StringName in [&"RichDetail", &"CardText"]:
		made.set_type_variation(kind, &"RichTextLabel")
		for size: StringName in [&"normal_font_size", &"bold_font_size", &"italics_font_size",
				&"bold_italics_font_size"]:
			made.set_font_size(size, kind, LABEL_SIZE if kind == &"RichDetail" else CARD_SIZE)
	made.set_constant(&"line_separation", &"CardText", -2)
	pass

# The drop-down list and the scroll bars.
static func _lists(made: Theme, kit: Kit) -> void:
	made.set_stylebox(&"panel", &"PopupMenu", _box(Palette.NIGHT, 8.0, 8.0))
	made.set_stylebox(&"hover", &"PopupMenu", _box(Palette.SAND, 8.0, 4.0))
	made.set_font(&"font", &"PopupMenu", kit.read)
	made.set_font_size(&"font_size", &"PopupMenu", READ_SIZE)
	made.set_color(&"font_color", &"PopupMenu", Palette.MOON)
	made.set_color(&"font_hover_color", &"PopupMenu", Palette.INK)
	made.set_color(&"font_disabled_color", &"PopupMenu", Palette.DUSK)
	made.set_constant(&"v_separation", &"PopupMenu", 8)
	for kind: StringName in [&"VScrollBar", &"HScrollBar"]:
		var across: float = 3.0 if kind == &"VScrollBar" else 0.0
		var down: float = 0.0 if kind == &"VScrollBar" else 3.0
		made.set_stylebox(&"scroll", kind, _box(Color(kit.well, 0.6), across, down))
		made.set_stylebox(&"scroll_focus", kind, _box(Color(kit.well, 0.6), across, down))
		made.set_stylebox(&"grabber", kind, _box(kit.second, across, down))
		made.set_stylebox(&"grabber_highlight", kind, _box(kit.text, across, down))
		made.set_stylebox(&"grabber_pressed", kind, _box(kit.text, across, down))
	pass

# -------------------------------------------------------------------------------------------------

# Declares one text style: its face, size and ink, and the band it stands on when it has one.
static func _label_kind(made: Theme, kind: StringName, face: Font, size: int, tint: Color,
		box: StyleBox = null) -> void:
	if kind != &"Label":
		made.set_type_variation(kind, &"Label")
	made.set_font(&"font", kind, face)
	made.set_font_size(&"font_size", kind, size)
	made.set_color(&"font_color", kind, tint)
	if box != null:
		made.set_stylebox(&"normal", kind, box)
	pass

# Declares one kind of button: its face, its plate at rest, pointed at and in focus, and its inks.
static func _button_kind(made: Theme, kind: StringName, face: Font, size: int, kit: Kit,
		rest: StyleBox, pointed: StyleBox, focused: StyleBox) -> void:
	if kind != &"Button":
		made.set_type_variation(kind, &"Button")
	made.set_font(&"font", kind, face)
	made.set_font_size(&"font_size", kind, size)
	made.set_stylebox(&"normal", kind, rest)
	made.set_stylebox(&"hover", kind, pointed)
	made.set_stylebox(&"pressed", kind, focused)
	made.set_stylebox(&"hover_pressed", kind, focused)
	made.set_stylebox(&"focus", kind, focused)
	var faded: StyleBox = rest.duplicate() as StyleBox
	if faded is StyleBoxFlat:
		var flat: StyleBoxFlat = faded as StyleBoxFlat
		flat.bg_color = Color(flat.bg_color, flat.bg_color.a * 0.5)
	elif faded is StyleBoxTexture:
		(faded as StyleBoxTexture).modulate_color = Color(1.0, 1.0, 1.0, 0.5)
	made.set_stylebox(&"disabled", kind, faded)
	made.set_color(&"font_color", kind, kit.text)
	made.set_color(&"font_disabled_color", kind, kit.second)
	made.set_color(&"icon_normal_color", kind, kit.text)
	made.set_color(&"icon_disabled_color", kind, kit.second)
	for state: StringName in [&"font_hover_color", &"font_focus_color", &"font_pressed_color",
			&"font_hover_pressed_color", &"icon_hover_color", &"icon_focus_color",
			&"icon_pressed_color", &"icon_hover_pressed_color"]:
		made.set_color(state, kind, kit.focus_text)
	pass

# Declares one kind of panel by its plate.
static func _panel_kind(made: Theme, kind: StringName, box: StyleBox) -> void:
	made.set_type_variation(kind, &"PanelContainer")
	made.set_stylebox(&"panel", kind, box)
	pass

# A flat, square-cornered plate in one colour with room inside it (a pill when rounded).
static func _box(tint: Color, across: float, down: float, rounded: int = 0) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = tint
	made.draw_center = tint.a > 0.0
	made.content_margin_left = across
	made.content_margin_right = across
	made.content_margin_top = down
	made.content_margin_bottom = down
	made.set_corner_radius_all(rounded)
	made.anti_aliasing = rounded > 0
	return made

# A flat band slanted forward, for words that stand on the world.
static func _slanted(tint: Color, across: float, down: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = _box(tint, across, down)
	made.skew = SLANT
	made.anti_aliasing = true
	return made

# A shaped surface drawn as a picture and stretched round its corners (a nine-patch): lit from
# above in a gradient of one of the kit's pairs (`plate`, `lifted`, `focus`, `deep`), its top
# left and bottom right corners cut, a glint of moonlight along its top edge, and, on the large
# ones, the cut corners drawn and the square ones bracketed; or a band of colour along its top.
static func _plate(kit: Kit, pair: String, across: float, down: float, cut: int = 8,
		bracketed: bool = false, band: Color = Color.TRANSPARENT, band_width: int = 0) -> StyleBox:
	var top: Color = kit.get(pair + "_top")
	var bottom: Color = kit.get(pair + "_bottom")
	var called: String = "%s_%s_%d%s%s" % [pair, kit.called, cut, "_framed" if bracketed else "",
			"_band%d_%d" % [band_width, roundi(band.a * 100.0)] if band_width > 0 else ""]
	var picture: Texture2D = _mark("surface_" + called, _surface_svg(top, bottom, kit.glint,
			kit.rim if bracketed else Color.TRANSPARENT, cut, band, band_width))
	var margin: int = (maxi(cut, BRACKET_LENGTH) if bracketed else maxi(cut, band_width)) + 2
	var made: StyleBoxTexture = StyleBoxTexture.new()
	made.texture = picture
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		made.set_texture_margin(side, margin)
	made.content_margin_left = across
	made.content_margin_right = across
	made.content_margin_top = down
	made.content_margin_bottom = down
	return made

# A plate with a band of colour along its top edge, inside its room.
static func _banded(tint: Color, edge: Color, width: int, across: float,
		down: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = _box(tint, across, down)
	made.border_color = edge
	made.border_width_top = width
	made.content_margin_top = down + float(width)
	return made

# A mark drawn from SVG under `interface/marks/`: written there when it differs from what is
# there, and loaded once the engine has imported it.
static func _mark(called: String, svg: String) -> Texture2D:
	var path: String = MARKS % called
	var there: String = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) \
			else ""
	if there != svg:
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		file.store_string(svg)
		file.close()
		_drawn_anew.append(called)
		return null
	if not ResourceLoader.exists(path):
		_drawn_anew.append(called)
		return null
	return load(path) as Texture2D

# The picture of a surface: the plate's outline with its top left and bottom right corners cut,
# filled with a gradient from top to bottom, a one-pixel glint along the top, and either a band
# along the top or, when it has a rim colour, the cut corners drawn and the others bracketed.
static func _surface_svg(top: Color, bottom: Color, glint: Color, rim: Color, cut: int,
		band: Color, band_width: int) -> String:
	var side: int = SURFACE_SIDE
	var shape: String = "M%d 0 H%d V%d L%d %d H0 V%d Z" % [cut, side, side - cut, side - cut,
			side, cut]
	var parts: PackedStringArray = []
	parts.append("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>" % [side, side])
	parts.append(("<defs><linearGradient id='g' x1='0' y1='0' x2='0' y2='1'><stop offset='0' "
			+ "stop-color='#%s' stop-opacity='%.3f'/><stop offset='1' stop-color='#%s' "
			+ "stop-opacity='%.3f'/></linearGradient><clipPath id='k'><path d='%s'/></clipPath>"
			+ "</defs>") % [top.to_html(false), top.a, bottom.to_html(false), bottom.a, shape])
	parts.append("<path d='%s' fill='url(#g)'/>" % shape)
	if band_width > 0:
		parts.append(("<rect x='0' y='0' width='%d' height='%d' fill='#%s' fill-opacity='%.3f' "
				+ "clip-path='url(#k)'/>") % [side, band_width, band.to_html(false), band.a])
	else:
		parts.append(("<path d='M%d 0.5 H%d' stroke='#%s' stroke-opacity='%.3f' "
				+ "stroke-width='1'/>") % [cut, side, glint.to_html(false), glint.a])
	if rim.a > 0.0:
		var reach: int = BRACKET_LENGTH
		parts.append(("<path d='M0.5 %d L%d 0.5 M%d %.1f L%.1f %d M%d 1.5 H%.1f V%d M1.5 %d "
				+ "V%.1f H%d' fill='none' stroke='#%s' stroke-opacity='%.3f' "
				+ "stroke-width='1.5'/>") % [
				cut, cut, side - cut, side - 0.5, side - 0.5, side - cut, side - reach,
				side - 1.5, reach, side - reach, side - 1.5, reach, rim.to_html(false), rim.a])
	parts.append("</svg>")
	return "".join(parts)

# A disc in one colour, the slider's grabber.
static func _disc_svg(tint: Color) -> String:
	var side: int = int(GRABBER_SIZE)
	return ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>"
			+ "<circle cx='%f' cy='%f' r='%f' fill='#%s'/></svg>") % [side, side,
			GRABBER_SIZE * 0.5, GRABBER_SIZE * 0.5, GRABBER_SIZE * 0.5 - 1.0,
			tint.to_html(false)]

# A toggle: a pill-shaped track edged in stone, its disc at the right when it is on.
static func _toggle_svg(track: Color, knob: Color, on: bool) -> String:
	var wide: float = TOGGLE_SIZE.x
	var high: float = TOGGLE_SIZE.y
	var spot: float = wide - high * 0.5 if on else high * 0.5
	return ("<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>"
			+ "<rect x='1' y='1' width='%f' height='%f' rx='%f' fill='#%s' stroke='#%s' "
			+ "stroke-width='2'/><circle cx='%f' cy='%f' r='%f' fill='#%s'/></svg>") % [
			int(wide), int(high), wide - 2.0, high - 2.0, high * 0.5 - 1.0, track.to_html(false),
			Palette.STONE.to_html(false), spot, high * 0.5, high * 0.5 - 5.0,
			knob.to_html(false)]
