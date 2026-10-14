class_name SheetTab
extends MenuTab

# The Party page, docked on the pause overlay's left with the world running on: the roster as
# portraits, the Dreamer above and the races two to a row below, each race named over its two,
# beside a spine whose star rides to the row in focus; and on the right, all the while, the profile
# of whoever's portrait holds the focus (MenuTab.keeps_panel; CharacterProfile: their model, the
# night's chart and their constellation, their name, their tags and their facts as figures), the
# key that opens their deck named at its foot. Pressing a portrait, or the card key (F,
# Square), steps into the panel, which turns to their deck and pauses the game
# (MenuTab.panel_wanted), the profile and its model stepping away: every Passive, Action and
# Trait they have, then their cards — their race and their Identity (FlipCard), each turning over
# to what it gives while the focus or the pointer is on it — their story, their outfit and rings,
# and their levels: a level the party has reached is taken here, two Trait points with it, and
# the web of principia, where the points are spent, opens from here (`page_wanted`); these then
# take the keys; back, or the card key again, returns to the profile.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EMPTY: String = "(empty)"
const ABILITY_HEADS: Array[String] = ["Passives", "Actions", "Traits"]
const WEB_PAGE: StringName = &"web"
const PICK_SIZE: Vector2 = Vector2(320.0, 44.0)
const CELL_SIZE: Vector2 = Vector2(120.0, 96.0)
const RACES_A_ROW: int = 2
const CELL_GAP: int = 6
const PORTRAIT: float = 56.0
const GREY_TINT: Color = Palette.DUSK
const RACE_TINT: Color = Color(0.62, 0.56, 0.78)

# -------------------------------------------------------------------------------------------------

@onready var roster: VBoxContainer = %Roster
@onready var lead: Button = %Lead
@onready var rows: VBoxContainer = %Rows
@onready var note: Label = %Note
@onready var levels: VBoxContainer = %Levels
@onready var profile: CharacterProfile = %Profile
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

var _save_data: SaveData = null
var _shown: Character = null
var _inspecting: bool = false
var _pips: Dictionary[Character, Button] = {}

# =================================================================================================
# HOOKS
# =================================================================================================

# Keeps the spine beside the rows whenever the roster is laid out again.
func _ready() -> void:
	rows.sort_children.connect(_lay_margin)
	pass

# Repaints the page, back on the portraits with the profile up: the Dreamer above the roster, the
# roster two races to a row in SOURCE.md's order (two characters a race, so four across), each
# race named over its pair, and the profile of whoever is chosen in the panel; then brings it in,
# the rows one after another and the page's lines drawing themselves.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_inspecting = false
	panel.hide()
	profile.show()
	_reach_sheet(false)
	if _shown == null or not save_data.roster.has(_shown):
		_shown = save_data.leader()
	Widgets.clear(rows)
	_pips.clear()
	var chief: Character = save_data.leader()
	lead.custom_minimum_size = CELL_SIZE
	_dress_pip(lead, chief)
	var races: Array[Array] = _by_race(save_data)
	for first: int in range(0, races.size(), RACES_A_ROW):
		var row: VBoxContainer = VBoxContainer.new()
		row.add_theme_constant_override(&"separation", 2)
		rows.add_child(row)
		var heads: HBoxContainer = HBoxContainer.new()
		heads.add_theme_constant_override(&"separation", CELL_GAP)
		row.add_child(heads)
		var faces: HBoxContainer = HBoxContainer.new()
		faces.add_theme_constant_override(&"separation", CELL_GAP)
		row.add_child(faces)
		for index: int in range(first, mini(first + RACES_A_ROW, races.size())):
			var kin: Array = races[index]
			var race: Race = (kin[0] as Character).race if not kin.is_empty() else null
			var head: Label = Widgets.text_in(race.display_name if race != null else "",
					&"Kicker")
			head.uppercase = true
			head.custom_minimum_size = Vector2(CELL_SIZE.x * float(kin.size())
					+ float(CELL_GAP * (kin.size() - 1)), 0.0)
			heads.add_child(head)
			for one: Variant in kin:
				if one == chief:
					continue
				var pip: Button = Button.new()
				pip.custom_minimum_size = CELL_SIZE
				faces.add_child(pip)
				_dress_pip(pip, one as Character)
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
	panel.show()
	_reach_sheet(true)
	Widgets.grab_first_focus(body)
	pass

# Turns the panel back to the profile, the model back beside it, the focus back on whoever is
# shown.
func leave_sheet() -> void:
	_inspecting = false
	panel.hide()
	profile.show()
	_reach_sheet(false)
	take_focus()
	pass

# Whether the keys are in the shown Character's deck rather than on the portraits.
func inspecting() -> bool:
	return _inspecting

# Whose sheet is shown.
func shown() -> Character:
	return _shown

# Every roster Character in the cells they are shown in: a row to each race, in SOURCE.md's
# order, whoever marches or not; anyone of another race after them.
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
	profile.show_character(_shown, _save_data.pending(_shown))
	Widgets.prompt_row(profile.foot, [PackedStringArray(["feature",
			tr("abilities, cards and story")])])
	story.text = tr(_shown.story)
	story.visible = not _shown.story.is_empty()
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

# Lays out the shown Character's cards: their race and their Identity.
func _build_cards() -> void:
	Widgets.clear(cards)
	if _shown.race != null:
		cards.add_child(_race_card(_shown.race))
	cards.add_child(_card(tr("Identity Card"), tr(_shown.epithet()), null, _shown.tint(),
			RulesText.of_identity(_shown)))
	pass

# A race's card: who its people are, and where on the web they start.
func _race_card(race: Race) -> FlipCard:
	var home: Principium = race.principium
	var start: String = tr("Starts on the web at %s, the law of %s.") % [
			tr(home.display_name), home.olrun] if home != null \
			else tr("Starts on the web at the Dream, its centre.")
	return _card(tr("Race Card"), tr(race.display_name), race.card_art, RACE_TINT,
			"%s\n\n%s" % [tr(race.blurb), start])

# One card, filled.
func _card(kind: String, called: String, art: Texture2D, tint: Color, back: String) -> FlipCard:
	var card: FlipCard = FlipCard.new()
	card.fill(kind, called, art, tint, back)
	return card

# Builds the head of the deck: every Passive the shown Character carries (their Identity's and
# their Traits' that work), their Actions, then every Trait they took on the web, each under its
# heading and written out the way a card writes it.
func _build_abilities() -> void:
	Widgets.clear(abilities)
	var held: Array[WebTrait] = TraitWeb.traits_of(_shown)
	var parts: Array[Array] = [[_shown.identity_passive] if _shown.identity_passive != null
			else [], _shown.actions(), held]
	for index: int in range(parts.size()):
		if parts[index].is_empty():
			continue
		abilities.add_child(SectionHead.of(tr(ABILITY_HEADS[index])))
		for one: Variant in parts[index]:
			var text: RichTextLabel = RichTextLabel.new()
			text.bbcode_enabled = true
			text.fit_content = true
			text.scroll_active = false
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			text.mouse_filter = Control.MOUSE_FILTER_IGNORE
			text.theme_type_variation = &"CardText"
			if one is Passive:
				text.text = RulesText.passive(one as Passive)
			elif one is WebTrait:
				text.text = RulesText.web_trait(one as WebTrait, tr("Trait"))
			else:
				text.text = RulesText.action(one as Action)
			abilities.add_child(text)
	pass

# Builds the levels section: the level the party has reached waiting to be taken, with the two
# Trait points it brings, the points there are to spend, and the way into the web of principia.
func _build_levels() -> void:
	Widgets.clear(levels)
	var owed: int = _save_data.pending(_shown)
	if owed > 0 and _shown.level < Character.LEVEL_CAP:
		var gain: Label = Label.new()
		gain.text = tr("%s may take level %d: %d more Trait points to spend on the web.") % [
				_shown.display_name, _shown.level + 1, Character.POINTS_A_LEVEL]
		gain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		levels.add_child(gain)
		var take: Button = Button.new()
		take.custom_minimum_size = PICK_SIZE
		take.focus_mode = Control.FOCUS_ALL
		take.text = tr("Take Level %d") % (_shown.level + 1)
		take.pressed.connect(_on_taken)
		levels.add_child(take)
	var points: Label = Widgets.text_in(tr_n("%d Trait point to spend", "%d Trait points to spend",
			_shown.trait_points()) % _shown.trait_points(), &"Detail")
	points.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	levels.add_child(points)
	var web: Button = Button.new()
	web.custom_minimum_size = PICK_SIZE
	web.focus_mode = Control.FOCUS_ALL
	web.text = tr("Web of Principia")
	web.pressed.connect(func() -> void: page_wanted.emit(WEB_PAGE))
	AudioManager.give_sound(web, &"open")
	levels.add_child(web)
	pass

# Takes the level the party has reached and repaints.
func _on_taken() -> void:
	AudioManager.play_press(&"raise")
	_shown.level_up()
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

# Sets the margin beside the roster out again: the spine from the Dreamer's cell down to the last
# row, and its star at the row of whoever is shown.
func _lay_margin() -> void:
	var foot: float = lead.position.y + lead.size.y
	for index: int in range(rows.get_child_count()):
		var row: Control = rows.get_child(index) as Control
		foot = rows.position.y + row.position.y + row.size.y
	spine.position.y = lead.position.y
	spine.size.y = foot - lead.position.y
	_ride_spine()
	pass

# Sends the spine's star to the row of whoever is shown: the Dreamer's cell, or their race's row.
func _ride_spine() -> void:
	var pip: Button = _pips.get(_shown, null)
	if pip == null:
		return
	var row: Control = pip if pip == lead else pip.get_parent().get_parent() as Control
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
	profile.arrive()
	pass
