class_name CharacterProfile
extends Control

# A Character shown the way Deadlock shows a hero, for any page that stands one beside its choices
# (the Party page beside its roster, the new-game page beside what makes the Dreamer): their own
# model large and close, standing out of the pane's frame in their lingering pose, in front of a
# flat copy of its own shape and of the night's chart, between the twin moons, with a constellation
# of their own over their shoulders (SkyChart; a placeholder, cast from their key,
# Character.sign_key()), its first star theirs, in their race's colour tinted by the class they
# began as; their name in a face of its own (a placeholder for Roberto's lettering), every name one
# size, the longest on the roster fitting with room to spare, and set smaller only when it is too
# long for its room (a name the player typed); their cognomen right under it, smaller, every
# cognomen one size at its own width (Roberto, October 2026: the names were too large, and a
# cognomen set as wide as its name came out a different size with every name); the two standing on
# the page's horizon, their race and the principium they start on as tags under it; and their base
# facts, set as figures: their level as the page's one large numeral, and every attribute over the
# pool it feeds, the two joined by a stroke of the colour they share.
#
# A page takes what it needs of it: one that has no level to show leaves out the standing
# (`standing`), one with no past leaves out the traits and scars (`history`), and what a page
# has to say of its own goes under the figures (`aside`, with `aside_room()` saying how much
# of it there is before the name) and at the pane's foot (`foot`, the keys it names).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SCORE_WIDE: float = 128.0
const SCORE_GAP: int = 6
const STROKE: Vector2 = Vector2(32.0, 3.0)
const SILHOUETTE_TINT: Color = Color(Palette.STONE, 0.5)
const ASIDE_GAP: float = 16.0
const NAME_ROOM_UNKNOWN: float = 4096.0
const FEEDS: Dictionary[Attributes.Kind, String] = {
	Attributes.Kind.STRENGTH: "Life", Attributes.Kind.DEXTERITY: "Energy",
	Attributes.Kind.INTELLECT: "Cooldown", Attributes.Kind.PSYCHE: "Potency",
}
const SHARE: String = "%+d%%"

# -------------------------------------------------------------------------------------------------

@export var standing: bool = true
@export var history: bool = true

# -------------------------------------------------------------------------------------------------

@onready var pane: PanelContainer = %Pane
@onready var content: Control = %Content
@onready var chart: SkyChart = %Chart
@onready var level: HBoxContainer = %Standing
@onready var grade: Label = %Grade
@onready var owed: Label = %Owed
@onready var divide: Hairline = %Divide
@onready var scores: HBoxContainer = %Scores
@onready var record: GridContainer = %Record
@onready var aside: VBoxContainer = %Aside
@onready var horizon: Hairline = %Horizon
@onready var naming: VBoxContainer = %Signature
@onready var signature: FitLine = %Called
@onready var epithet: Label = %Epithet
@onready var tags: HBoxContainer = %Tags
@onready var foot: HBoxContainer = %Foot
@onready var silhouette: TextureRect = %Silhouette
@onready var figure: DialogueBust = %Figure

var _shown: Character = null

# =================================================================================================
# METHODS
# =================================================================================================

# Shows a Character: their model in their lingering pose, their name and cognomen, their tags,
# their facts (with how many levels wait to be taken, when the page counts them) and the
# constellation that is theirs.
func show_character(one: Character, waiting: int = 0) -> void:
	_shown = one
	if one == null:
		return
	_write_facts(waiting)
	_fit_name()
	_build_tags()
	figure.seat(one)
	figure.avatar.rest(one.linger())
	_show_sign()
	pass

# Whom the profile shows.
func shown() -> Character:
	return _shown

# How high the room under the figures is for a page's own lines (`aside`): from where they begin
# down to the name, less a gap.
func aside_room() -> float:
	return signature.global_position.y - aside.global_position.y - ASIDE_GAP

# Draws the profile's lines in from their starts, the horizon last and longest.
func arrive() -> void:
	divide.draw_in()
	horizon.draw_in(Hairline.DRAW_TIME * 2.0)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Hands the model's flat copy the picture it is cut from and its colour, and leaves out what
# the page does not show.
func _ready() -> void:
	silhouette.texture = figure.picture()
	(silhouette.material as ShaderMaterial).set_shader_parameter(&"tint", SILHOUETTE_TINT)
	level.visible = standing
	divide.visible = standing
	record.visible = history
	content.resized.connect(_fit_name)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Sets the shown Character's name at the size every name takes, or smaller when it is too long
# for the room the page gives the name (the part of the pane's width its block is anchored to,
# before the pane has been laid out any width at all), and their cognomen under it at its own
# size and width; a line of nothing when they have none, so the name never moves.
func _fit_name() -> void:
	if _shown == null:
		return
	var room: float = content.size.x * naming.anchor_right - naming.offset_left
	signature.fit(_shown.display_name, room if room > 0.0 else NAME_ROOM_UNKNOWN)
	epithet.text = tr(_shown.cognomen) if not _shown.cognomen.is_empty() else " "
	pass

# Shows the constellation of whoever is shown now, its first star in their own colour.
func _show_sign() -> void:
	if _shown == null:
		return
	chart.show_sign(_shown.sign_key(), _shown.star_tint(), _shown.star_shines(),
			_shown.sign_leads_left())
	pass

# Writes the shown Character's base facts: their level as the page's one large figure, with how
# many levels wait to be taken; every attribute over what it feeds (Strength their Life and
# Dexterity their charges of Energy, each at its whole; Intellect how much sooner their spells
# come back and Psyche how much more they do, as shares, since Power and Essence left the game
# the player sees: SpellCompiler); and their traits and scars.
func _write_facts(waiting: int) -> void:
	var whole: Vitals = _shown.vitals()
	var score: Attributes = _shown.attributes()
	grade.text = str(_shown.level)
	owed.text = tr("%d to take") % waiting
	owed.visible = waiting > 0
	var held: Dictionary[Attributes.Kind, String] = {
		Attributes.Kind.STRENGTH: str(whole.life), Attributes.Kind.DEXTERITY: str(whole.guard),
		Attributes.Kind.INTELLECT: SHARE % -roundi(SpellCompiler.haste(score.intellect) * 100.0),
		Attributes.Kind.PSYCHE: SHARE % roundi((SpellCompiler.potency(score.psyche) - 1.0)
				* 100.0),
	}
	Widgets.clear(scores)
	for kind: Attributes.Kind in Attributes.NAMES:
		scores.add_child(_score_column(kind, score.value(kind), held[kind]))
	Widgets.clear(record)
	if not history:
		return
	var picks: PackedStringArray = []
	for pick: WebTrait in TraitWeb.traits_of(_shown):
		picks.append(tr(pick.display_name))
	var hurts: PackedStringArray = []
	for scar: Scar in _shown.scars:
		hurts.append(tr(scar.line()))
	_record(tr("Traits"), ", ".join(picks) if not picks.is_empty() else tr("none yet"))
	_record(tr("Scars"), ", ".join(hurts) if not hurts.is_empty() else tr("none"))
	pass

# One line of what a Character has earned or borne: what it is, and under that name what they
# have of it, wrapped to the facts' width.
func _record(named: String, held: String) -> void:
	record.add_child(_kicker(named))
	var words: Label = _plain(held, &"Detail")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	record.add_child(words)
	pass

# One column of the profile's figures: an attribute's name over its score, a stroke of its
# colour, and the figure of what it feeds over that thing's name.
func _score_column(kind: Attributes.Kind, score: int, pool: String) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.name = Attributes.NAMES[kind]
	column.custom_minimum_size = Vector2(SCORE_WIDE, 0.0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override(&"separation", SCORE_GAP)
	column.add_child(_kicker(tr(Attributes.NAMES[kind])))
	column.add_child(_plain(str(score), &"Count"))
	var stroke: ColorRect = ColorRect.new()
	stroke.color = Attributes.TINTS[kind]
	stroke.custom_minimum_size = STROKE
	stroke.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	stroke.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(stroke)
	column.add_child(_plain(pool, &"Count"))
	column.add_child(_kicker(tr(FEEDS[kind])))
	return column

# The tags under the name: the shown Character's race, and the principium they start on (the
# Dream for the Dreamer).
func _build_tags() -> void:
	Widgets.clear(tags)
	var named: PackedStringArray = []
	if _shown.race != null:
		named.append(tr(_shown.race.display_name))
	var home: Principium = _shown.principium()
	named.append(tr(home.display_name) if home != null else tr("The Dream"))
	for word: String in named:
		var tag: Label = Widgets.text_in(word, &"Tagline")
		tag.uppercase = true
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tags.add_child(tag)
	pass

# A small spaced word in capitals naming what stands beside or under it, already in the player's
# language.
func _kicker(words: String) -> Label:
	var made: Label = _plain(words, &"Kicker")
	made.uppercase = true
	return made

# A line of text in a style that is written as it is given: a figure, or words already in the
# player's language.
func _plain(words: String, style: StringName) -> Label:
	var made: Label = Widgets.text_in(words, style)
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return made
