class_name SheetTab
extends MenuTab

# The Party page, docked on the pause overlay's left with the world running on: the roster as
# portraits, the Dreamer above and a row to each race below, each row named in the margin beside
# a spine whose star rides to the row in focus; and on the right, all the while, the profile of
# whoever's portrait holds the focus (MenuTab.keeps_panel), the way Deadlock shows a hero: their
# own model large and close, standing out of the panel's frame in their lingering pose, in front
# of a flat copy of its own shape and of the night's chart, between the twin moons, with a
# constellation of their own over their shoulders (SkyChart; a placeholder, cast from their key,
# Character.sign_key()), its first star theirs, in their race's colour tinted by the class they
# began as; their name large in a face of its own (a placeholder for Roberto's lettering) with
# their cognomen right under it, set as wide as the name (FitLine), the two standing on the
# page's horizon, their race, class and archetypes as tags under it; and their base facts, set
# as figures: their level as the page's one large numeral, and every attribute over the pool it
# feeds, the two joined by a stroke of the colour they share. The key that opens their deck is
# named at the foot of the panel. Pressing a portrait, or the card key (F, Square), steps into
# the panel, which turns to their deck and pauses the game (MenuTab.panel_wanted), the model
# stepping away: every passive, Action and Skill they have, then their cards — race, class and
# archetypes (FlipCard), each turning over to what it gives while the focus or the pointer is on
# it — their story, their outfit and rings and their level-up, which then take the keys; back,
# or the card key again, returns to the profile.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EMPTY: String = "(empty)"
const ABILITY_HEADS: Array[String] = ["Passives", "Actions", "Skills"]
const PICK_SIZE: Vector2 = Vector2(320.0, 44.0)
const CELL_SIZE: Vector2 = Vector2(120.0, 104.0)
const CELL_GAP: int = 6
const PORTRAIT: float = 64.0
const GREY_TINT: Color = Palette.DUSK
const RACE_TINT: Color = Color(0.62, 0.56, 0.78)
const SCORE_WIDE: float = 128.0
const SCORE_GAP: int = 6
const STROKE: Vector2 = Vector2(32.0, 3.0)
const SILHOUETTE_TINT: Color = Color(Palette.STONE, 0.5)
const FEEDS: Dictionary[Attributes.Kind, String] = {
	Attributes.Kind.STRENGTH: "Life", Attributes.Kind.DEXTERITY: "Guard",
	Attributes.Kind.INTELLECT: "Power", Attributes.Kind.PSYCHE: "Essence",
}

# -------------------------------------------------------------------------------------------------

@onready var roster: VBoxContainer = %Roster
@onready var lead: Button = %Lead
@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note
@onready var levels: VBoxContainer = %Levels
@onready var figure: DialogueBust = %Figure
@onready var signature: Label = %Called
@onready var tags: HBoxContainer = %Tags
@onready var switch: HBoxContainer = %Switch
@onready var profile: Control = %Profile
@onready var deck: ScrollContainer = %Deck
@onready var story: Label = %Story
@onready var slots: VBoxContainer = %Slots
@onready var body: VBoxContainer = %Body
@onready var cards: HBoxContainer = %Cards
@onready var hint: HBoxContainer = %Hint
@onready var panel: PanelContainer = %Panel
@onready var abilities: VBoxContainer = %Abilities
@onready var margin: Control = %Margin
@onready var spine: Hairline = %Spine
@onready var chart: SkyChart = %Chart
@onready var silhouette: TextureRect = %Silhouette
@onready var horizon: Hairline = %Horizon
@onready var divide: Hairline = %Divide
@onready var epithet: FitLine = %Epithet
@onready var grade: Label = %Grade
@onready var owed: Label = %Owed
@onready var scores: HBoxContainer = %Scores
@onready var record: GridContainer = %Record

var _save_data: SaveData = null
var _shown: Character = null
var _inspecting: bool = false
var _pips: Dictionary[Character, Button] = {}
var _raise: int = -1
var _path: Archetype = null
var _pick: Trait = null
var _captions: Array[SideLabel] = []

# =================================================================================================
# METHODS
# =================================================================================================

# One piece of text marked as a keyword is: in bold, behind a dot of its colour, so it reads on
# the sky of the sheet and on the sand of a card's back alike.
func tinted(text: String, shade: Color) -> String:
	return Widgets.keyword_code(text, shade)

# A small word in capitals saying what kind of thing follows, as a card's ledger does.
func kind_mark(word: String) -> String:
	return "[font_size=%d]%s[/font_size]" % [SkinMaker.LABEL_SIZE, word.to_upper()]

# =================================================================================================
# HOOKS
# =================================================================================================

# Hands the model's flat copy the picture it is cut from and its colour, and keeps the margin's
# captions beside their rows whenever the roster is laid out again.
func _ready() -> void:
	silhouette.texture = figure.picture()
	(silhouette.material as ShaderMaterial).set_shader_parameter(&"tint", SILHOUETTE_TINT)
	rows.sort_children.connect(_lay_margin)
	pass

# Repaints the page, back on the portraits with the profile up: the Dreamer above the roster, the
# roster a row to each race, four across (GAME.md's four a race, one of each class), and the
# profile of whoever is chosen in the panel; then brings it in, the rows one after another and
# the page's lines drawing themselves.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_inspecting = false
	panel.show()
	deck.hide()
	profile.show()
	_show_figure(true)
	_reach_sheet(false)
	if _shown == null or not save_data.roster.has(_shown):
		_shown = save_data.leader()
	Widgets.clear(rows)
	_pips.clear()
	for old: SideLabel in _captions:
		old.queue_free()
	_captions.clear()
	var chief: Character = save_data.leader()
	lead.custom_minimum_size = CELL_SIZE
	_dress_pip(lead, chief)
	for kin: Array[Character] in _by_race(save_data):
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", CELL_GAP)
		rows.add_child(row)
		var race: Race = kin[0].race if not kin.is_empty() else null
		_captions.append(SideLabel.saying(race.display_name if race != null else ""))
		margin.add_child(_captions.back())
		for one: Character in kin:
			if one == chief:
				continue
			var pip: Button = Button.new()
			pip.custom_minimum_size = CELL_SIZE
			row.add_child(pip)
			_dress_pip(pip, one)
	note.text = (tr("Party level %d    %d experience toward the next") % [
			save_data.party_level(), save_data.toward()]).replace("    ", "\n")
	_paint()
	_arrive()
	pass

# Puts the focus on the portrait of whoever is shown.
func take_focus() -> void:
	var pip: Button = _pips.get(_shown, lead)
	pip.grab_focus()
	pass

# Steps into the panel: it turns to the shown Character's deck, which takes the keys.
func open_panel() -> void:
	panel.show()
	look_into_sheet()
	pass

# Steps back out: the panel turns back to the profile, the focus back on the portrait.
func close_panel() -> void:
	leave_sheet()
	pass

# Whether the keys are in the panel, on the deck.
func panel_shown() -> bool:
	return _inspecting

# The roster's width, four portraits across.
func column_wide() -> float:
	return roster.size.x

# The card key steps into the deck or back out of it (back does too, through the pause menu).
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed(&"feature"):
		return
	get_viewport().set_input_as_handled()
	panel_wanted.emit(not _inspecting)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Shows one Character's sheet, as moving the focus onto their portrait does.
func show_member(one: Character) -> void:
	if one == null or one == _shown:
		return
	_shown = one
	_forget_picks()
	for other: Character in _pips:
		_mark_shown(_pips[other], other == one)
	_paint()
	_ride_spine()
	pass

# Turns the panel to the shown Character's deck: what they can do, their cards, their story, their
# outfit and their level-up take the keys, starting on the first card, the model stepping away.
func look_into_sheet() -> void:
	_inspecting = true
	profile.hide()
	_show_figure(false)
	deck.show()
	_reach_sheet(true)
	Widgets.grab_first_focus(body)
	pass

# Turns the panel back to the profile, the model back beside it, the focus back on whoever is
# shown.
func leave_sheet() -> void:
	_inspecting = false
	deck.hide()
	profile.show()
	_show_figure(true)
	_reach_sheet(false)
	take_focus()
	pass

# Whether the keys are in the shown Character's deck rather than on the portraits.
func inspecting() -> bool:
	return _inspecting

# Whose sheet is shown.
func shown() -> Character:
	return _shown

# Every roster Character in the cells they are shown in: a row to each race, in CHARACTERS.md's
# order, each ordered by class, whoever marches or not; anyone of another race after them.
func cells(save_data: SaveData) -> Array[Character]:
	var found: Array[Character] = []
	for kin: Array[Character] in _by_race(save_data):
		found.append_array(kin)
	found.erase(save_data.leader())
	return found

# Marks a portrait as the one whose sheet is shown, turning it over onto the sand, or lets it be.
func _mark_shown(pip: Button, on: bool) -> void:
	pip.set_pressed_no_signal(on)
	Widgets.set_sand(pip, on)
	pass

# Builds one roster portrait button, with the name under it and the calling on hover: in colour
# for whoever marches, in greys for whoever waits at the tower. The focus on it shows its sheet;
# pressing it crosses into that sheet.
func _dress_pip(pip: Button, one: Character) -> void:
	pip.focus_mode = Control.FOCUS_ALL
	pip.toggle_mode = true
	pip.tooltip_text = one.calling()
	pip.theme_type_variation = &"Cell"
	_mark_shown(pip, one == _shown)
	Widgets.clear(pip)
	var stack: VBoxContainer = VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override(&"separation", 2)
	pip.add_child(stack)
	var face_part: TextureRect = TextureRect.new()
	face_part.texture = one.portrait_image()
	face_part.custom_minimum_size = Vector2(0.0, PORTRAIT)
	face_part.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face_part.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	face_part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face_part.material = null if one.in_party else Widgets.greyscale()
	stack.add_child(face_part)
	var called: Label = Label.new()
	called.text = one.display_name
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	called.clip_text = true
	called.mouse_filter = Control.MOUSE_FILTER_IGNORE
	called.theme_type_variation = &"Tag"
	called.modulate = Color.WHITE if one.in_party else GREY_TINT
	stack.add_child(called)
	for linked: Dictionary in pip.pressed.get_connections():
		if (linked["callable"] as Callable).get_object() != AudioManager:
			pip.pressed.disconnect(linked["callable"])
	for linked: Dictionary in pip.focus_entered.get_connections():
		pip.focus_entered.disconnect(linked["callable"])
	pip.focus_entered.connect(show_member.bind(one))
	pip.pressed.connect(func() -> void:
			show_member(one)
			_mark_shown(pip, true)
			if not _inspecting:
				panel_wanted.emit(true))
	_pips[one] = pip
	pass

# Drops whatever was picked toward a level-up.
func _forget_picks() -> void:
	_raise = -1
	_path = null
	_pick = null
	pass

# The roster but the Dreamer in rows of one race each (GameState.by_race()).
func _by_race(save_data: SaveData) -> Array[Array]:
	var others: Array[Character] = save_data.roster.duplicate()
	others.erase(save_data.leader())
	return GameState.by_race(others)

# Repaints the shown Character's portrait, sheet, cards and equipment, their controls taking the
# keys only while the sheet is being looked into.
func _paint() -> void:
	if _shown == null:
		return
	_write_facts()
	signature.text = _shown.display_name
	epithet.fit(tr(_shown.cognomen), signature.get_theme_font(&"font").get_string_size(
			signature.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
			signature.get_theme_font_size(&"font_size")).x)
	_build_tags()
	figure.seat(_shown)
	figure.avatar.rest(_shown.linger())
	chart.show_sign(_shown.sign_key(), _shown.star_tint(), _shown.star_shines())
	story.text = tr(_shown.story)
	story.visible = not _shown.story.is_empty()
	Widgets.prompt_row(switch, [PackedStringArray(["feature",
			tr("abilities, cards and story")])])
	_build_abilities()
	_build_cards()
	Widgets.clear(slots)
	slots.add_child(_worn(tr("Outfit"), _shown.outfit if not _shown.outfit.is_empty()
			else tr(EMPTY)))
	var worn: PackedStringArray = []
	for ring: Item in _shown.rings:
		worn.append(ring.title())
	slots.add_child(_worn(tr("Rings %d of %d") % [_shown.rings.size(), Character.RING_SLOTS],
			", ".join(worn) if not worn.is_empty() else tr(EMPTY)))
	slots.add_child(_aside(tr("Rings are changed on the Inventory page.")))
	_build_levels()
	_reach_sheet(_inspecting)
	pass

# Lets the sheet's buttons take the keys, or keeps the keys on the portraits; the pointer reaches
# them either way.
func _reach_sheet(open: bool) -> void:
	for part: Node in body.find_children("*", "BaseButton", true, false):
		(part as BaseButton).focus_mode = Control.FOCUS_ALL if open else Control.FOCUS_NONE
	Widgets.prompt_row(hint, [PackedStringArray(["cancel", tr("returns to the profile")])])
	pass

# The tags under the name: the shown Character's race, class and every archetype they follow.
func _build_tags() -> void:
	Widgets.clear(tags)
	var named: PackedStringArray = []
	if _shown.race != null:
		named.append(tr(_shown.race.display_name))
	if _shown.vocation != null:
		named.append(tr(_shown.vocation.display_name))
	for path: Archetype in _shown.archetypes:
		named.append(tr(path.display_name))
	for word: String in named:
		var tag: Label = Widgets.text_in(word, &"Tagline")
		tag.uppercase = true
		tag.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tags.add_child(tag)
	pass

# Lays out the shown Character's cards: their race, their class, and each archetype they follow.
func _build_cards() -> void:
	Widgets.clear(cards)
	if _shown.race != null:
		cards.add_child(_race_card(_shown.race))
	if _shown.vocation != null:
		cards.add_child(_class_card(_shown.vocation))
	for path: Archetype in _shown.archetypes:
		cards.add_child(_path_card(path))
	pass

# A race's card: its two Passives.
func _race_card(race: Race) -> FlipCard:
	var back: PackedStringArray = []
	for rule: Passive in race.passives:
		back.append(_passive_text(rule))
	return _card(tr("Race card"), tr(race.display_name), race.card_art, RACE_TINT,
			"\n\n".join(back))

# A class's card: the attributes it adds and its two Skills.
func _class_card(kind: Vocation) -> FlipCard:
	var back: PackedStringArray = [_gains(kind.modifiers)]
	for skill: Action in kind.skills:
		back.append(_action_text(skill))
	return _card(tr("Class card"), tr(kind.display_name), kind.card_art, kind.tint,
			"\n\n".join(back))

# An archetype's card: the attributes it adds, its Passive when it has one, and its Skill.
func _path_card(path: Archetype) -> FlipCard:
	var back: PackedStringArray = [_gains(path.bonus)]
	if path.passive != null:
		back.append(_passive_text(path.passive))
	if path.skill != null:
		back.append(_action_text(path.skill))
	var tint: Color = path.vocation.tint if path.vocation != null else RACE_TINT
	return _card(tr("Archetype card"), tr(path.display_name), path.card_art, tint,
			"\n\n".join(back))

# One card, filled.
func _card(kind: String, called: String, art: Texture2D, tint: Color, back: String) -> FlipCard:
	var card: FlipCard = FlipCard.new()
	card.fill(kind, called, art, tint, back)
	return card

# The attributes something adds, each in its colour, or nothing when it adds none.
func _gains(score: Attributes) -> String:
	var marks: PackedStringArray = []
	if score != null:
		for kind: Attributes.Kind in Attributes.NAMES:
			if score.value(kind) != 0:
				marks.append(tinted("%+d %s" % [score.value(kind), tr(Attributes.TAGS[kind])],
						Attributes.TINTS[kind]))
	return "  ".join(marks) if not marks.is_empty() else "[i]%s[/i]" % tr("No attributes")

# A passive as a card writes it: marked as one, its name, and what it does.
func _passive_text(rule: Passive) -> String:
	return "%s  [b]%s[/b]\n%s" % [kind_mark(tr("Passive")), tr(rule.display_name),
			Glossary.marked(tr(rule.blurb))]

# A Skill as a card writes it: its Power, its name, and what it does.
func _action_text(action: Action) -> String:
	return "%s  [b]%s[/b]\n%s" % [kind_mark(tr("%d Power") % action.cost),
			tr(action.display_name), Glossary.marked(action.summary())]

# Builds the head of the deck: every passive the shown Character has, then their Actions, then
# their Skills, each under its heading and written out the way a card writes it.
func _build_abilities() -> void:
	Widgets.clear(abilities)
	var parts: Array[Array] = [_shown.passives(), _shown.actions(), _shown.skills()]
	for index: int in range(parts.size()):
		if parts[index].is_empty():
			continue
		abilities.add_child(Widgets.section_head(tr(ABILITY_HEADS[index])))
		for one: Variant in parts[index]:
			var text: RichTextLabel = RichTextLabel.new()
			text.bbcode_enabled = true
			text.fit_content = true
			text.scroll_active = false
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			text.mouse_filter = Control.MOUSE_FILTER_IGNORE
			text.theme_type_variation = &"CardText"
			text.text = _passive_text(one as Passive) if one is Passive \
					else _action_text(one as Action)
			abilities.add_child(text)
	pass

# Builds the level-up section: a point for one attribute, the trait on offer if the tree has
# one, and at the fifth level any second archetype, then the button that takes the level.
func _build_levels() -> void:
	Widgets.clear(levels)
	if _save_data.pending(_shown) <= 0 or _shown.level >= Character.LEVEL_CAP:
		return
	var next: int = _shown.level + 1
	var gain: Label = Label.new()
	gain.text = tr("%s reaches level %d: %d more Life, and a point into one attribute%s") % [
			_shown.display_name, next, 10 + _shown.attributes().strength,
			tr(", and a second Archetype") if _shown.second_path_due() else ""]
	gain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	levels.add_child(gain)
	var points: HBoxContainer = HBoxContainer.new()
	points.add_theme_constant_override(&"separation", 8)
	levels.add_child(points)
	for kind: Attributes.Kind in Attributes.NAMES:
		var pip: Button = _choice("+1 %s" % Attributes.NAMES[kind], int(kind) == _raise)
		Widgets.dot_icon(pip, Attributes.TINTS[kind])
		pip.pressed.connect(func() -> void:
				_raise = int(kind)
				_paint())
		points.add_child(pip)
	if _shown.second_path_due():
		var paths: GridContainer = GridContainer.new()
		paths.columns = 4
		levels.add_child(paths)
		for path: Archetype in GameState.archetypes(null):
			if _shown.archetypes.has(path):
				continue
			var pip: Button = _choice(path.display_name, path == _path)
			pip.tooltip_text = path.blurb
			Widgets.dot_icon(pip, path.vocation.tint)
			pip.pressed.connect(func() -> void:
					_path = path
					_paint())
			paths.add_child(pip)
	var picks: Array[Trait] = _shown.choices()
	if not picks.is_empty():
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		levels.add_child(row)
		for pick: Trait in picks:
			var pip: Button = _choice("%s\n%s" % [pick.display_name, pick.blurb], pick == _pick)
			pip.pressed.connect(func() -> void:
					_pick = pick
					_paint())
			row.add_child(pip)
	var take: Button = Button.new()
	take.custom_minimum_size = PICK_SIZE
	take.focus_mode = Control.FOCUS_ALL
	take.text = tr("Take level %d") % next
	take.disabled = _raise < 0 or (_shown.second_path_due() and _path == null) \
			or (not picks.is_empty() and _pick == null)
	take.pressed.connect(_on_taken)
	levels.add_child(take)
	pass

# One level-up choice, lit gold when it is the one picked.
func _choice(text: String, picked: bool) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = Vector2(150.0, 44.0)
	pip.focus_mode = Control.FOCUS_ALL
	pip.toggle_mode = true
	pip.set_pressed_no_signal(picked)
	pip.text = text
	return pip

# Takes a level with what was picked and repaints.
func _on_taken() -> void:
	if _raise < 0:
		return
	AudioManager.play_press(&"raise")
	_shown.level_up(_raise as Attributes.Kind, _pick,
			_path if _shown.second_path_due() else null)
	_forget_picks()
	_paint()
	pass

# One row of what a Character carries: its name and what it is.
func _worn(label: String, what: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var tag: Label = Widgets.text_in(label, &"Caption")
	tag.uppercase = true
	tag.custom_minimum_size = Vector2(160.0, 0.0)
	row.add_child(tag)
	var worn: Label = Label.new()
	worn.text = what
	worn.custom_minimum_size = PICK_SIZE
	row.add_child(worn)
	return row

# A small dim line, for the notes under a section.
func _aside(text: String) -> Label:
	return Widgets.text_in(text, &"Note")

# -------------------------------------------------------------------------------------------------

# Shows or hides the model and the flat copy of its shape it stands in front of.
func _show_figure(on: bool) -> void:
	figure.visible = on
	silhouette.visible = on
	pass

# Writes the shown Character's base facts on the profile: their level as the page's one large
# figure, with how many levels wait to be taken; every attribute over the pool it feeds, each
# pool at its whole (what is left of one is the overlay's and the battle's to say); and their
# traits and scars. What they can do and their story are in the deck.
func _write_facts() -> void:
	var whole: Vitals = _shown.vitals()
	var score: Attributes = _shown.attributes()
	var waiting: int = _save_data.pending(_shown)
	grade.text = str(_shown.level)
	owed.text = tr("%d to take") % waiting
	owed.visible = waiting > 0
	var held: Dictionary[Attributes.Kind, String] = {
		Attributes.Kind.STRENGTH: str(whole.life), Attributes.Kind.DEXTERITY: str(whole.guard),
		Attributes.Kind.INTELLECT: str(whole.power), Attributes.Kind.PSYCHE: str(whole.essence),
	}
	Widgets.clear(scores)
	for kind: Attributes.Kind in Attributes.NAMES:
		scores.add_child(_score_column(kind, score.value(kind), held[kind]))
	var picks: PackedStringArray = []
	for pick: Trait in _shown.traits:
		picks.append(tr(pick.display_name))
	var hurts: PackedStringArray = []
	for scar: Scar in _shown.scars:
		hurts.append(tr(scar.line()))
	Widgets.clear(record)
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

# One column of the profile's figures: an attribute's name over its score, a stroke of the colour
# it shares with the pool it feeds, and that pool's figure over its name.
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

# Sets the margin beside the roster out again: the spine from the Dreamer's cell down to the last
# row, each race's name turned beside its row, and the spine's star at the row of whoever is
# shown.
func _lay_margin() -> void:
	var foot: float = lead.position.y + lead.size.y
	for index: int in range(mini(rows.get_child_count(), _captions.size())):
		var row: Control = rows.get_child(index) as Control
		var top: float = rows.position.y + row.position.y
		_captions[index].position = Vector2(0.0, top)
		_captions[index].size = Vector2(spine.position.x - 8.0, row.size.y)
		foot = top + row.size.y
	spine.position.y = lead.position.y
	spine.size.y = foot - lead.position.y
	_ride_spine()
	pass

# Sends the spine's star to the row of whoever is shown: the Dreamer's cell, or their race's row.
func _ride_spine() -> void:
	var pip: Button = _pips.get(_shown, null)
	if pip == null:
		return
	var row: Control = pip if pip == lead else pip.get_parent() as Control
	var top: float = 0.0 if pip == lead else rows.position.y + row.position.y - lead.position.y
	spine.ride_to(top + row.size.y * 0.5)
	pass

# Brings the page in: the roster's rows one after another, and the page's lines drawing
# themselves, the horizon last and longest.
func _arrive() -> void:
	var parts: Array[Control] = [lead]
	for row: Node in rows.get_children():
		parts.append(row as Control)
	Widgets.arrive(parts)
	spine.draw_in()
	divide.draw_in()
	horizon.draw_in(Hairline.DRAW_TIME * 2.0)
	pass
