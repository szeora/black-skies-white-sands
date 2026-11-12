class_name SkinMaker
extends SceneTree

# Writes the interface's two themes from the palette and the fonts: `skin.tres`, the sky, which is
# the project's theme and dresses every control in the game, and `sand.tres`, the same controls
# on sand, which a part of the interface wears as its own `theme` while it is the one in focus
# (Widgets.SAND), so everything inside it turns over at once. Every look the interface has is
# made here: a screen picks one by its type variation (`Name`, `Caption`, `Plate`, `Pill` and
# the rest) and never overrides it; what the interface draws itself rather than lays out (the
# night's chart, a hairline with marked ends) reads its inks from here too (`_drawings()`). The
# coloured pictures a theme needs (the slider's grabber, the toggles) are drawn here from the
# palette too and written as SVG files under `interface/marks/`, beside the white shapes a
# control tints itself (the disc, the chevron, the twin moons). Run it after changing anything
# here or in Palette:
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
const SIGNATURE_FACE: String = "res://assets/fonts/UncialAntiqua-Regular.ttf"
const MARKS: String = "res://interface/marks/%s.svg"
const DISC_MARK: String = "res://interface/marks/disc.svg"
const CHEVRON_MARK: String = "res://interface/marks/chevron.svg"
const MOONS_MARK: String = "moons"

const SIGNATURE_SIZE: int = 88
const COGNOMEN_SIZE: int = 28
const NUMERAL_SIZE: int = 72
const DISPLAY_SIZE: int = 48
const HEADING_SIZE: int = 32
const NAME_SIZE: int = 24
const READ_SIZE: int = 20
const CARD_SIZE: int = 18
const LABEL_SIZE: int = 16
const PILL_ROUND: int = 64
const CAPTION_SPACING: int = 2
const KICKER_SPACING: int = 3
const DISPLAY_SPACING: int = 3
const DISPLAY_WEIGHT: int = 400
const GRABBER_SIZE: float = 20.0
const TOGGLE_SIZE: Vector2 = Vector2(44.0, 24.0)
const BAND_ALPHA: float = 0.92
const VEIL_ALPHA: float = 0.75
const PANE_ALPHA: float = 0.82
const SLANT: Vector2 = Vector2(0.18, 0.0)
const SLAB_OFFSET: Vector2 = Vector2(6.0, 6.0)
const CHART_LINE: float = 0.16
const CHART_FAINT: float = 0.06
const CHART_STAR: float = 0.5
const HAIRLINE: float = 0.4
const WEB_FAINT: float = 0.12
const WEB_LINE: float = 0.3
const WEB_OPEN: float = 0.75
const SECTION_OVER: int = 24
const PICKED_LINE: int = 3
const WORLD_OUTLINE: float = 0.7
const WORD_GLOW: float = 0.7
const CHARGE_RISING: float = 0.45
const SPELL_WELL: float = 0.7
const SPELL_COVER: float = 0.8
const SPELL_RESTING: int = 35
const CHOICE_MARK: float = 36.0
const CHOICE_GAP: float = 12.0
const SECTION_UNDER: int = 8
const MOONS_SIZE: Vector2 = Vector2(48.0, 32.0)
const MOON_ROUND: float = 12.0
const MOONS_APART: float = 34.0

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
	var light: Color = Palette.SKY
	var focus: Color = Palette.SAND
	var focus_text: Color = Palette.INK
	var chip: Color = Palette.NIGHT
	var rule: Color = Palette.STONE
	var ledge: Color = Palette.STONE
	var called: String = "sky"
	var read: Font = null
	var read_strong: Font = null
	var read_italic: Font = null
	var slab: Font = null
	var slab_quiet: Font = null
	var spaced: Font = null
	var kicker: Font = null
	var figures: Font = null
	var display: Font = null
	var disc: Texture2D = null
	var chevron: Texture2D = null
	var moons: Texture2D = null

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
	_drawings(made, kit)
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
		kit.light = Palette.GLARE
		kit.focus = Palette.INK
		kit.focus_text = Palette.MOON
		kit.chip = Palette.DUNE
		kit.rule = Palette.DUNE
		kit.ledge = Palette.DUSK
		kit.called = "sand"
	kit.read = load(READ_FACE) as Font
	kit.read_strong = load(READ_STRONG_FACE) as Font
	kit.read_italic = load(READ_ITALIC_FACE) as Font
	kit.slab = load(SLAB_FACE) as Font
	kit.slab_quiet = load(SLAB_QUIET_FACE) as Font
	kit.spaced = _varied(SLAB_FACE, CAPTION_SPACING, {}, {})
	kit.kicker = _varied(SLAB_FACE, KICKER_SPACING, {}, {})
	kit.figures = _varied(SLAB_FACE, 0, {"tnum": 1}, {})
	kit.display = _varied(DISPLAY_FACE, DISPLAY_SPACING, {}, {"wght": DISPLAY_WEIGHT})
	kit.disc = load(DISC_MARK) as Texture2D
	kit.chevron = load(CHEVRON_MARK) as Texture2D
	kit.moons = _mark(MOONS_MARK, _moons_svg())
	return kit

# A face with its letters spaced, its features turned on or its axes set. An axis is handed to
# the engine by its tag: named by its four letters as text ("wght") it is silently not taken,
# which is how the display face stood at its plain weight for as long as it was asked for 600.
static func _varied(path: String, spacing: int, features: Dictionary, axes: Dictionary) -> Font:
	var made: FontVariation = FontVariation.new()
	made.base_font = load(path) as Font
	made.spacing_glyph = spacing
	made.opentype_features = features
	var tagged: Dictionary = {}
	for axis: String in axes:
		tagged[TextServerManager.get_primary_interface().name_to_tag(axis)] = axes[axis]
	made.variation_opentype = tagged
	return made

# The text styles: what reads, what names, what counts and what labels, each in the ink of its
# ground.
static func _labels(made: Theme, kit: Kit) -> void:
	_label_kind(made, &"Label", kit.read, READ_SIZE, kit.text)
	_label_kind(made, &"Display", kit.display, DISPLAY_SIZE, kit.text)
	_label_kind(made, &"Signature", load(SIGNATURE_FACE) as Font, SIGNATURE_SIZE, kit.text)
	_label_kind(made, &"Tagline", kit.spaced, LABEL_SIZE, Palette.INK,
			_slanted(Palette.MOON, 14.0, 3.0))
	_label_kind(made, &"Heading", kit.slab, HEADING_SIZE, kit.text)
	_label_kind(made, &"Name", kit.slab, NAME_SIZE, kit.text)
	_label_kind(made, &"Strong", kit.slab, READ_SIZE, kit.text)
	_label_kind(made, &"StrongQuiet", kit.slab_quiet, READ_SIZE, kit.second)
	_label_kind(made, &"Tag", kit.slab, LABEL_SIZE, kit.text)
	_label_kind(made, &"Numeral", kit.figures, NUMERAL_SIZE, kit.text)
	_label_kind(made, &"Count", kit.figures, HEADING_SIZE, kit.text)
	_label_kind(made, &"Figure", kit.figures, NAME_SIZE, kit.text)
	_label_kind(made, &"Tally", kit.figures, LABEL_SIZE, kit.text)
	_label_kind(made, &"Caption", kit.spaced, LABEL_SIZE, kit.second)
	_label_kind(made, &"Kicker", kit.kicker, LABEL_SIZE, kit.second)
	_label_kind(made, &"Flavour", kit.read_italic, READ_SIZE, kit.second)
	_label_kind(made, &"Cognomen", kit.read_italic, COGNOMEN_SIZE, kit.second)
	_label_kind(made, &"Speech", kit.read, NAME_SIZE, kit.text)
	_label_kind(made, &"Detail", kit.read, LABEL_SIZE, kit.text)
	_label_kind(made, &"Note", kit.read, LABEL_SIZE, kit.second)
	_label_kind(made, &"Barred", kit.slab, LABEL_SIZE, Palette.NIGHTMARE)
	_label_kind(made, &"Threat", kit.slab, LABEL_SIZE, Palette.NIGHTMARE.lightened(0.2)
			if kit.called == "sky" else Palette.NIGHTMARE.darkened(0.2))
	_label_kind(made, &"KeyCap", kit.slab, LABEL_SIZE, kit.focus_text,
			_box(kit.text, 10.0, 1.0, PILL_ROUND))
	var underline: StyleBoxFlat = _box(Color.TRANSPARENT, 0.0, 0.0)
	underline.border_color = kit.text
	underline.border_width_bottom = 3
	underline.content_margin_bottom = 4.0
	_label_kind(made, &"TabOn", kit.slab, NAME_SIZE, kit.text, underline)
	var level: StyleBoxEmpty = StyleBoxEmpty.new()
	level.content_margin_bottom = 7.0
	_label_kind(made, &"TabOff", kit.slab_quiet, NAME_SIZE, kit.second, level)
	pass

# The words that stand straight on the world, the same on either ground: outlined in the sky's
# dark, with no band under them, so they read on the white sand and on the night alike (the
# news and the fight's banner, the fight's log, the world's prompt and notices; Roberto, October
# 2026: boxes over the world looked out of place beside the drawn pages). What stands on a
# Nightmare's Life bar is square as the bar is (Roberto, October 2026): its name on a night
# plate, edged in the aim's gold while it can be aimed at and turned over onto the sand under
# the aim, and over it what it means to do.
static func _bands(made: Theme, kit: Kit) -> void:
	var night: Color = Color(Palette.NIGHT, BAND_ALPHA)
	_label_kind(made, &"Banner", kit.display, HEADING_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"Banner", 8)
	made.set_color(&"font_outline_color", &"Banner", Color(Palette.SKY, WORLD_OUTLINE))
	_label_kind(made, &"WorldNote", kit.read, LABEL_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"WorldNote", 5)
	made.set_color(&"font_outline_color", &"WorldNote", Color(Palette.SKY, WORLD_OUTLINE))
	_label_kind(made, &"WorldLine", kit.slab, READ_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"WorldLine", 6)
	made.set_color(&"font_outline_color", &"WorldLine", Color(Palette.SKY, WORLD_OUTLINE))
	_label_kind(made, &"WorldNumeral", kit.figures, NUMERAL_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"WorldNumeral", 8)
	made.set_color(&"font_outline_color", &"WorldNumeral", Color(Palette.SKY, WORLD_OUTLINE))
	_label_kind(made, &"WorldKicker", kit.kicker, LABEL_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"WorldKicker", 6)
	made.set_color(&"font_outline_color", &"WorldKicker", Color(Palette.SKY, WORLD_OUTLINE))
	_label_kind(made, &"PlateName", kit.slab, LABEL_SIZE, Palette.MOON, _box(night, 10.0, 1.0))
	var lit: StyleBoxFlat = _box(night, 10.0, 1.0)
	lit.border_color = Palette.SORA
	lit.border_width_top = 3
	lit.content_margin_top = 4.0
	_label_kind(made, &"PlateNameLit", kit.slab, LABEL_SIZE, Palette.MOON, lit)
	_label_kind(made, &"PlateNameAimed", kit.slab, LABEL_SIZE, Palette.INK,
			_box(Palette.SAND, 10.0, 1.0))
	_label_kind(made, &"IntentHarm", kit.slab, LABEL_SIZE, Palette.NIGHTMARE.lightened(0.2),
			_box(night, 10.0, 1.0))
	_label_kind(made, &"IntentAid", kit.slab, LABEL_SIZE, Palette.MOON, _box(night, 10.0, 1.0))
	_label_kind(made, &"FloatingText", kit.figures, HEADING_SIZE, Palette.MOON)
	made.set_constant(&"outline_size", &"FloatingText", 8)
	made.set_color(&"font_outline_color", &"FloatingText", Palette.INK)
	pass

# The plain button, a square plate that turns over to the other ground when it is pointed at or
# holds the focus (Roberto, October 2026: a button that does something is square, and only the
# tabs and the pause overlay's list, which choose a page, are slanted); the card a battle menu lays
# an action on, the command along the menu's foot, a list row and a portrait whose words are their
# own children (they turn over by their theme, Widgets), a ring slot, and a quiet one with no
# plate, written like a note, for a key named beside what it does (Aside). A choice that is held
# (Picked, and PortraitPicked for a portrait) is underlined in its ground's own ink, as the open
# tab is, and keeps the line under the plate it turns over to in focus, so what is chosen and
# what holds the focus never read as one. A switch that is on
# keeps its resting plate, so it wears SwitchLit while it holds the focus (Widgets.light_switch()),
# its words inked for the focus plate Godot lays over it. Whatever is turned over as the one thing
# in focus stands a little off its ground, on a slab (`_slab()`): every focus plate, and a
# portrait cell or a list row once it is on the sand.
static func _buttons(made: Theme, kit: Kit) -> void:
	_button_kind(made, &"Button", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 16.0, 8.0,
			false), _plate(kit, "focus", 16.0, 8.0, false), _plate(kit, "focus", 16.0, 8.0, false))
	made.set_constant(&"h_separation", &"Button", 10)
	_button_kind(made, &"Portrait", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 4.0, 4.0,
			false), _plate(kit, "focus", 4.0, 4.0, false), _plate(kit, "focus", 4.0, 4.0, false))
	_button_kind(made, &"Picked", kit.slab, READ_SIZE, kit,
			_underlined(_plate(kit, "plate", 16.0, 8.0, false), kit.text),
			_underlined(_plate(kit, "focus", 16.0, 8.0, false), kit.focus_text),
			_underlined(_plate(kit, "focus", 16.0, 8.0, false), kit.focus_text))
	_button_kind(made, &"PortraitPicked", kit.slab, READ_SIZE, kit,
			_underlined(_plate(kit, "plate", 4.0, 4.0, false), kit.text),
			_underlined(_plate(kit, "focus", 4.0, 4.0, false), kit.focus_text),
			_underlined(_plate(kit, "focus", 4.0, 4.0, false), kit.focus_text))
	for kind: StringName in [&"Portrait", &"PortraitPicked"]:
		for state: StringName in [&"icon_normal_color", &"icon_hover_color",
				&"icon_pressed_color", &"icon_hover_pressed_color", &"icon_focus_color",
				&"icon_disabled_color"]:
			made.set_color(state, kind, Color.WHITE)
		made.set_constant(&"icon_max_width", kind, 0)
	var marks: Dictionary[StringName, Color] = {&"Warned": Palette.NIGHTMARE.lightened(0.2),
			&"Shared": Palette.CAUTION, &"Listening": Palette.SORA}
	for kind: StringName in marks:
		made.set_type_variation(kind, &"Button")
		made.set_color(&"font_color", kind, marks[kind])
	_button_kind(made, &"Card", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 0.0, 0.0, false),
			_plate(kit, "lifted", 0.0, 0.0, false), StyleBoxEmpty.new())
	_button_kind(made, &"Command", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 12.0, 8.0,
			false), _plate(kit, "lifted", 12.0, 8.0, false), StyleBoxEmpty.new())
	var hollow: StyleBoxFlat = _plate(kit, "plate", 6.0, 6.0, false)
	hollow.bg_color = Color(hollow.bg_color, 0.55)
	_button_kind(made, &"SlotEmpty", kit.slab, LABEL_SIZE, kit, hollow,
			_plate(kit, "focus", 6.0, 6.0, false), _plate(kit, "focus", 6.0, 6.0, false))
	made.set_color(&"font_color", &"SlotEmpty", kit.second)
	_button_kind(made, &"SlotWorn", kit.slab, LABEL_SIZE, kit, _plate(kit, "plate", 6.0, 6.0,
			false), _plate(kit, "focus", 6.0, 6.0, false), _plate(kit, "focus", 6.0, 6.0, false))
	_button_kind(made, &"Cell", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 4.0, 4.0, false),
			_plate(kit, "lifted", 4.0, 4.0, false), StyleBoxEmpty.new())
	_button_kind(made, &"Row", kit.slab, READ_SIZE, kit, _plate(kit, "plate", 4.0, 4.0, false),
			_plate(kit, "lifted", 4.0, 4.0, false), StyleBoxEmpty.new())
	made.set_constant(&"icon_max_width", &"Button", 16)
	_button_kind(made, &"Bare", kit.slab, READ_SIZE, kit, StyleBoxEmpty.new(),
			StyleBoxEmpty.new(), StyleBoxEmpty.new())
	_button_kind(made, &"Aside", kit.read, LABEL_SIZE, kit, StyleBoxEmpty.new(),
			StyleBoxEmpty.new(), StyleBoxEmpty.new())
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color",
			&"font_hover_pressed_color", &"font_focus_color"]:
		made.set_color(state, &"Aside", kit.text if state == &"font_hover_color"
				else kit.second)
	if kit.called == "sand":
		for kind: StringName in [&"Cell", &"Row"]:
			for state: StringName in [&"normal", &"hover"]:
				_slab(made.get_stylebox(state, kind) as StyleBoxFlat, Palette.STONE)
	for kind: StringName in [&"Card", &"Command", &"Cell", &"Row"]:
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
	made.set_type_variation(&"SwitchLit", &"CheckButton")
	made.set_color(&"font_pressed_color", &"SwitchLit", kit.focus_text)
	made.set_icon(&"arrow", &"OptionButton", kit.chevron)
	made.set_constant(&"modulate_arrow", &"OptionButton", 1)
	made.set_constant(&"arrow_margin", &"OptionButton", 12)
	pass

# The choices of a menu: the pause overlay's list, words alone at rest and the one in focus
# turned over onto a slanted plate with the twin moons at its head, the same on the sand as on
# the sky in that ground's own inks (the title's menu stands on the sand: ink words, the one in
# focus on a plate of the sky; Roberto, October 2026: no box under a choice unless it is the one
# chosen); and the tabs along the head of a page, the open one underlined, any pointed at or in
# focus turned over like a button (the underline slanted as the plate is, so the plate laid over
# it in focus covers it exactly). A column of choices centred down a screen (the title's) holds
# its words in the very middle of each, the twin moons' room matched on the far side
# (ChoiceCentred).
static func _choices(made: Theme, kit: Kit) -> void:
	var rest: StyleBoxEmpty = StyleBoxEmpty.new()
	rest.content_margin_left = 14.0
	rest.content_margin_right = 24.0
	rest.content_margin_top = 6.0
	rest.content_margin_bottom = 6.0
	var lit: StyleBoxFlat = _slanted(kit.focus, 14.0, 6.0)
	lit.content_margin_right = 24.0
	_slab(lit, kit.ledge)
	var balanced_rest: StyleBoxEmpty = rest.duplicate() as StyleBoxEmpty
	balanced_rest.content_margin_right = rest.content_margin_left + CHOICE_MARK + CHOICE_GAP
	var balanced_lit: StyleBoxFlat = lit.duplicate() as StyleBoxFlat
	balanced_lit.content_margin_right = lit.content_margin_left + CHOICE_MARK + CHOICE_GAP
	_button_kind(made, &"Choice", kit.slab, HEADING_SIZE, kit, rest, lit, lit)
	_button_kind(made, &"ChoiceCentred", kit.slab, HEADING_SIZE, kit, balanced_rest,
			balanced_lit, balanced_lit)
	for kind: StringName in [&"Choice", &"ChoiceCentred"]:
		made.set_color(&"font_color", kind, kit.text)
		made.set_icon(&"icon", kind, kit.moons)
		made.set_constant(&"icon_max_width", kind, int(CHOICE_MARK))
		made.set_constant(&"h_separation", kind, int(CHOICE_GAP))
		made.set_color(&"icon_normal_color", kind, Color.TRANSPARENT)
		made.set_color(&"icon_disabled_color", kind, Color.TRANSPARENT)
		for state: StringName in [&"font_hover_color", &"font_focus_color",
				&"font_pressed_color", &"font_hover_pressed_color", &"icon_hover_color",
				&"icon_focus_color", &"icon_pressed_color", &"icon_hover_pressed_color"]:
			made.set_color(state, kind, kit.focus_text)
	var under: StyleBoxFlat = _box(Color.TRANSPARENT, 4.0, 0.0)
	under.border_color = kit.text
	under.border_width_bottom = 3
	under.content_margin_bottom = 4.0
	under.skew = SLANT
	under.anti_aliasing = true
	var level: StyleBoxEmpty = StyleBoxEmpty.new()
	level.content_margin_left = 4.0
	level.content_margin_right = 4.0
	level.content_margin_bottom = 7.0
	var turned: StyleBoxFlat = _plate(kit, "focus", 4.0, 0.0)
	turned.content_margin_bottom = 7.0
	_button_kind(made, &"PocketOn", kit.slab, NAME_SIZE, kit, under, turned, turned)
	_button_kind(made, &"PocketOff", kit.slab_quiet, NAME_SIZE, kit, level, turned, turned)
	made.set_color(&"font_color", &"PocketOn", kit.text)
	made.set_color(&"font_color", &"PocketOff", kit.second)
	pass

# The surfaces, flat and square, since anything holding text or a picture is clipped by a slant:
# the ground every window stands on (and, letting the world show through a little, the pane a
# docked page's panel stands on beside the overlay), the plate a card is and the ledger down its
# side, a frame round a picture, a chip, a plate banded gold to say it can be aimed at or is, the
# veil dimming whatever a question stands over, and no plate at all for what stands straight on
# the world (Clear, and the fight's log, Log). The slant is kept for single lines:
# buttons, bands, tags. And the room a section's heading keeps round it (SectionHead): some under
# its name and more over it, none over one that opens its column.
static func _panels(made: Theme, kit: Kit) -> void:
	for kind: StringName in [&"PanelContainer", &"Panel"]:
		made.set_stylebox(&"panel", kind, _plate(kit, "ground", 16.0, 16.0, false))
	_panel_kind(made, &"Sheet", _plate(kit, "ground", 32.0, 28.0, false))
	var pane: StyleBoxFlat = _plate(kit, "ground", 32.0, 28.0, false)
	pane.bg_color = Color(pane.bg_color, PANE_ALPHA)
	_panel_kind(made, &"Pane", pane)
	_panel_kind(made, &"Plate", _plate(kit, "plate", 12.0, 10.0, false))
	_panel_kind(made, &"Frame", _plate(kit, "plate", 4.0, 4.0, false))
	var bust: StyleBoxFlat = _plate(kit, "plate", 0.0, 0.0, false)
	_slab(bust, kit.ledge)
	_panel_kind(made, &"Bust", bust)
	_panel_kind(made, &"PlateAimable", _plate(kit, "plate", 12.0, 10.0, false,
			Color(Palette.SORA, 0.55), 3))
	_panel_kind(made, &"PlateAimed", _plate(kit, "plate", 12.0, 10.0, false, Palette.SORA, 4))
	_panel_kind(made, &"Ledger", _box(Palette.SKY, 8.0, 12.0))
	_panel_kind(made, &"Chip", _box(Color(kit.chip, BAND_ALPHA), 6.0, 1.0))
	_panel_kind(made, &"Log", _box(Color.TRANSPARENT, 0.0, 0.0))
	_panel_kind(made, &"Veil", _box(Color(Palette.NIGHT, VEIL_ALPHA), 0.0, 0.0))
	_panel_kind(made, &"Clear", _box(Color.TRANSPARENT, 0.0, 2.0))
	made.set_stylebox(&"panel", &"TooltipPanel", _plate(kit, "plate", 12.0, 8.0, false))
	made.set_font(&"font", &"TooltipLabel", kit.read)
	made.set_font_size(&"font_size", &"TooltipLabel", LABEL_SIZE)
	made.set_color(&"font_color", &"TooltipLabel", kit.text)
	var rule: StyleBoxLine = StyleBoxLine.new()
	rule.color = kit.rule
	rule.thickness = 1
	made.set_stylebox(&"separator", &"HSeparator", rule)
	made.set_constant(&"separation", &"HSeparator", 16)
	for kind: StringName in [&"SectionHead", &"SectionHeadFirst"]:
		made.set_type_variation(kind, &"MarginContainer")
		for side: StringName in [&"margin_left", &"margin_right"]:
			made.set_constant(side, kind, 0)
		made.set_constant(&"margin_top", kind, SECTION_OVER if kind == &"SectionHead" else 0)
		made.set_constant(&"margin_bottom", kind, SECTION_UNDER)
	pass

# The bars: Life red on the ground's own well, and a Nightmare's on a night band where it stands
# over the world. The party's experience is no pool, and is drawn as a line (ProgressLine).
static func _gauges(made: Theme, kit: Kit) -> void:
	made.set_stylebox(&"background", &"ProgressBar", _box(kit.well, 0.0, 0.0))
	made.set_stylebox(&"fill", &"ProgressBar", _box(Palette.LIFE, 0.0, 0.0))
	made.set_font(&"font", &"ProgressBar", kit.figures)
	made.set_font_size(&"font_size", &"ProgressBar", LABEL_SIZE)
	made.set_color(&"font_color", &"ProgressBar", kit.text)
	made.set_type_variation(&"GaugeFoe", &"ProgressBar")
	made.set_stylebox(&"background", &"GaugeFoe", _box(Color(Palette.NIGHT, BAND_ALPHA), 0.0,
			0.0))
	made.set_stylebox(&"fill", &"GaugeFoe", _box(Palette.LIFE, 0.0, 0.0))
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

# The inks of what the interface draws itself rather than lays out, each in the ink of its
# ground, so they turn over with it: the night's chart behind a page (SkyChart: its lines, its
# faintest shapes and its stars), the hairline with marked ends that stands where a box would
# (Hairline: the line and the marks on it, and over the world the white it is over the dark and the
# black it is over the light), and the
# twin moons either side of whoever is chosen (TwinMoons); the web of principia (WebChart: its
# faint and its plain links and nodes, those that may be taken next, and those held); and the
# soft light behind words that
# stand on the world with nothing under them (WordGlow: the ground's own light, which on the
# sand is the white of sand in the moons' full light and on the sky its dark).
static func _drawings(made: Theme, kit: Kit) -> void:
	made.set_color(&"line", &"SkyChart", Color(kit.text, CHART_LINE))
	made.set_color(&"faint", &"SkyChart", Color(kit.text, CHART_FAINT))
	made.set_color(&"star", &"SkyChart", Color(kit.text, CHART_STAR))
	made.set_color(&"line", &"Hairline", Color(kit.text, HAIRLINE))
	made.set_color(&"mark", &"Hairline", kit.text)
	made.set_color(&"on_dark", &"Hairline", Palette.GLARE)
	made.set_color(&"on_light", &"Hairline", Palette.INK)
	made.set_color(&"fill", &"TwinMoons", kit.text)
	made.set_color(&"faint", &"WebChart", Color(kit.text, WEB_FAINT))
	made.set_color(&"line", &"WebChart", Color(kit.text, WEB_LINE))
	made.set_color(&"open", &"WebChart", Color(kit.text, WEB_OPEN))
	made.set_color(&"held", &"WebChart", kit.text)
	made.set_color(&"glow", &"WordGlow", Color(kit.light, WORD_GLOW))
	made.set_color(&"well", &"ChargeBar", kit.well)
	made.set_color(&"fill", &"ChargeBar", Palette.GUARD)
	made.set_color(&"rising", &"ChargeBar", Color(Palette.GUARD, CHARGE_RISING))
	made.set_color(&"well", &"SpellBar", Color(kit.well, SPELL_WELL))
	made.set_color(&"cover", &"SpellBar", Color(kit.well, SPELL_COVER))
	made.set_color(&"figure", &"SpellBar", kit.text)
	made.set_constant(&"resting", &"SpellBar", SPELL_RESTING)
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

# A plate with a line of an ink along its foot, the mark of a choice that is held.
static func _underlined(plate: StyleBoxFlat, ink: Color) -> StyleBoxFlat:
	plate.border_color = ink
	plate.border_width_bottom = PICKED_LINE
	return plate

# A flat band slanted forward, for words that stand on the world.
static func _slanted(tint: Color, across: float, down: float) -> StyleBoxFlat:
	var made: StyleBoxFlat = _box(tint, across, down)
	made.skew = SLANT
	made.anti_aliasing = true
	return made

# A flat plate in one of the kit's colours (`plate`, `lifted`, `focus`, `ground`), slanted forward
# unless it holds a picture or covers the screen, with a band of colour along its top when it
# has one.
static func _plate(kit: Kit, pair: String, across: float, down: float, slanted: bool = true,
		band: Color = Color.TRANSPARENT, band_width: int = 0) -> StyleBoxFlat:
	var tint: Color = kit.get(pair)
	if pair == "ground" and kit.called == "sky":
		tint = Color(tint, 0.96)
	var made: StyleBoxFlat = _box(tint, across, down)
	if slanted:
		made.skew = SLANT
		made.anti_aliasing = true
	if band_width > 0:
		made.border_color = band
		made.border_width_top = band_width
		made.content_margin_top = down + float(band_width)
	if pair == "focus":
		_slab(made, kit.ledge)
	return made

# Stands a plate a little off its ground: a hard copy of it in one flat colour, down and to the
# right, as a cut sheet lies on another. Depth without a gradient or a glow.
static func _slab(plate: StyleBoxFlat, tint: Color) -> void:
	plate.shadow_color = tint
	plate.shadow_size = 1
	plate.shadow_offset = SLAB_OFFSET
	pass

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

# The twin moons as the night's sky shows them: two crescents with their lit limbs facing, each a
# disc less the smaller one that hollows it (`Widgets.crescent_tip()` says where they meet: the
# limb round from tip to tip, then back along the hollow). A white shape, which a control tints:
# the mark of the one thing chosen.
static func _moons_svg() -> String:
	var tip: Vector2 = Widgets.crescent_tip() * MOON_ROUND
	var hollow: float = MOON_ROUND * Widgets.MOON_HOLLOW
	var top: float = MOONS_SIZE.y * 0.5 - tip.y
	var foot: float = MOONS_SIZE.y * 0.5 + tip.y
	var deep: int = 1 if tip.x > MOON_ROUND * Widgets.MOON_BITE else 0
	var paths: String = ""
	for way: float in [-1.0, 1.0]:
		var meet: float = MOONS_SIZE.x * 0.5 + way * (MOONS_APART * 0.5 + tip.x)
		var turn: int = 1 if way < 0.0 else 0
		paths += ("<path d='M%.2f %.2f A%.2f %.2f 0 1 %d %.2f %.2f A%.2f %.2f 0 %d %d %.2f %.2f Z' "
				+ "fill='#ffffff'/>") % [meet, top, MOON_ROUND, MOON_ROUND, turn, meet, foot,
				hollow, hollow, deep, 1 - turn, meet, top]
	return "<svg xmlns='http://www.w3.org/2000/svg' width='%d' height='%d'>%s</svg>" % [
			int(MOONS_SIZE.x), int(MOONS_SIZE.y), paths]
