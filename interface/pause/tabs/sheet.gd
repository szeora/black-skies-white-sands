class_name SheetTab
extends MenuTab

# =================================================================================================
# ELEMENTS
# =================================================================================================

const EMPTY: String = "(empty)"
const PICK_SIZE: Vector2 = Vector2(320.0, 44.0)
const CELL_SIZE: Vector2 = Vector2(146.0, 88.0)
const LEAD_SIZE: Vector2 = Vector2(300.0, 88.0)
const PORTRAIT: float = 48.0
const GREY_TINT: Color = Color(0.45, 0.45, 0.5)
const DIM_TINT: Color = Color(0.72, 0.70, 0.78)

# -------------------------------------------------------------------------------------------------

@onready var lead: Button = %Lead
@onready var grid: GridContainer = %Grid
@onready var note: Label = %Note
@onready var levels: VBoxContainer = %Levels
@onready var face: TextureRect = %Face
@onready var lines: RichTextLabel = %Lines
@onready var slots: VBoxContainer = %Slots

var _save_data: SaveData = null
var _shown: Character = null

# =================================================================================================
# METHODS
# =================================================================================================

# One piece of text wrapped in a BBCode colour tag.
func tinted(text: String, shade: Color) -> String:
	return "[color=#%s]%s[/color]" % [shade.to_html(false), text]

# The whole sheet as BBCode: name, calling, attributes, pools, skills, traits and scars.
func describe(one: Character, save_data: SaveData) -> String:
	var score: Attributes = one.attributes()
	var whole: Vitals = one.vitals()
	var out: PackedStringArray = []
	out.append("[font_size=30]%s[/font_size]" % one.display_name)
	if not one.cognomen.is_empty():
		out.append("[i]%s[/i]" % one.cognomen)
	out.append("%s   level %d%s" % [one.calling(), one.level,
			"   (%d to take)" % save_data.pending(one) if save_data.pending(one) > 0 else ""])
	if not one.story.is_empty():
		out.append(one.story)
	out.append("")
	var marks: PackedStringArray = []
	for kind: Attributes.Kind in Attributes.NAMES:
		marks.append(tinted("%s %d" % [Attributes.NAMES[kind], score.value(kind)],
				Attributes.TINTS[kind]))
	out.append("   ".join(marks))
	out.append("Life %d / %d   Energy %d   Power %d / %d   Essence %d / %d   Guard %d" % [
			one.life(), whole.life, whole.energy, one.power(), whole.power, one.essence(),
			whole.essence, whole.guard])
	out.append("")
	for kind: Attributes.Kind in Attributes.NAMES:
		var skills: PackedStringArray = []
		for skill: Skills.Kind in Skills.under(kind):
			skills.append("%s %d" % [Skills.NAMES[skill], one.skill(skill)])
		out.append(tinted("   ".join(skills), Attributes.TINTS[kind]))
	out.append("")
	var paths: PackedStringArray = []
	for path: Archetype in one.archetypes:
		paths.append("%s (%s)" % [path.display_name, path.blurb])
	out.append("Archetypes: %s" % ", ".join(paths))
	var rules: PackedStringArray = []
	for rule: Passive in one.passives():
		rules.append(rule.display_name)
	out.append("Passives: %s" % ", ".join(rules))
	var deeds: PackedStringArray = []
	for deed: Action in one.deeds():
		deeds.append(deed.display_name)
	out.append("Deeds: %s" % ", ".join(deeds))
	var picks: PackedStringArray = []
	for pick: Trait in one.traits:
		picks.append(pick.display_name)
	out.append("Traits: %s" % (", ".join(picks) if not picks.is_empty() else "none yet"))
	var hurts: PackedStringArray = []
	for scar: Scar in one.scars:
		hurts.append(scar.line())
	out.append("Scars: %s" % (", ".join(hurts) if not hurts.is_empty() else "none"))
	return "\n".join(out)

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the page: the roster grid, the sheet beside it and any level-ups owed.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	if _shown == null or not save_data.roster.has(_shown):
		_shown = save_data.leader()
	Widgets.clear(grid)
	var chief: Character = save_data.leader()
	lead.custom_minimum_size = LEAD_SIZE
	_dress_pip(lead, chief)
	for one: Character in _order(save_data):
		if one == chief:
			continue
		var pip: Button = Button.new()
		pip.custom_minimum_size = CELL_SIZE
		grid.add_child(pip)
		_dress_pip(pip, one)
	note.text = "Party level %d    %d experience toward the next" % [save_data.party_level(),
			save_data.toward()]
	_paint()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Builds one roster portrait button, with the name under it and the calling on hover.
func _dress_pip(pip: Button, one: Character) -> void:
	pip.focus_mode = Control.FOCUS_ALL
	pip.toggle_mode = true
	pip.tooltip_text = one.calling()
	pip.set_pressed_no_signal(one == _shown)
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
	face_part.modulate = Color.WHITE if one.in_party else GREY_TINT
	stack.add_child(face_part)
	var called: Label = Label.new()
	called.text = one.display_name
	called.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	called.mouse_filter = Control.MOUSE_FILTER_IGNORE
	called.add_theme_font_size_override(&"font_size", 15)
	called.modulate = Color.WHITE if one.in_party else GREY_TINT
	stack.add_child(called)
	if pip.pressed.is_connected(_on_shown):
		pip.pressed.disconnect(_on_shown)
	pip.pressed.connect(_on_shown.bind(one))
	pass

# Switches the sheet to the Character whose portrait was pressed.
func _on_shown(one: Character) -> void:
	_shown = one
	refresh(_save_data)
	pass

# The roster with the marching party first.
func _order(save_data: SaveData) -> Array[Character]:
	var found: Array[Character] = save_data.party()
	for one: Character in save_data.roster:
		if not found.has(one):
			found.append(one)
	return found

# Repaints the shown Character's portrait, sheet and equipment.
func _paint() -> void:
	if _shown == null:
		return
	face.texture = _shown.portrait_image()
	lines.text = describe(_shown, _save_data)
	Widgets.clear(slots)
	var arms: Array[Item] = _shown.armaments
	for index: int in range(Character.ARMAMENT_SLOTS):
		slots.add_child(_worn("Armament %d" % (index + 1),
				arms[index] if index < arms.size() else null))
	slots.add_child(_worn("Armor", _shown.armor))
	slots.add_child(_worn("Amulet", _shown.amulet))
	slots.add_child(_aside("Equipment is changed on the Inventory page."))
	_build_levels()
	pass

# Builds the level-up section: the traits on offer, and a second archetype at the fifth.
func _build_levels() -> void:
	Widgets.clear(levels)
	var owed: int = _save_data.pending(_shown)
	if owed <= 0:
		return
	var gain: Label = Label.new()
	gain.text = "%s reaches level %d: %d more Life%s" % [_shown.display_name, _shown.level + 1,
			10 + _shown.attributes().strength,
			", and a second Archetype" if _shown.level + 1 == SaveData.SECOND_PATH else ""]
	levels.add_child(gain)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	levels.add_child(row)
	var picks: Array[Trait] = _shown.choices()
	for pick: Trait in picks:
		row.add_child(_take("%s\n%s" % [pick.display_name, pick.blurb], pick))
	if picks.is_empty():
		row.add_child(_take("Take level %d" % (_shown.level + 1), null))
	pass

# One level-up button for a trait.
func _take(text: String, pick: Trait) -> Button:
	var pip: Button = Button.new()
	pip.custom_minimum_size = PICK_SIZE
	pip.focus_mode = Control.FOCUS_ALL
	pip.text = text
	pip.pressed.connect(_on_taken.bind(pick))
	return pip

# Takes a level with the chosen trait and repaints.
func _on_taken(pick: Trait) -> void:
	var path: Archetype = null
	if _shown.level + 1 == SaveData.SECOND_PATH:
		path = _second(_shown)
	_shown.level_up(pick, path)
	refresh(_save_data)
	pass

# The first archetype of this Character's vocation they have not already taken.
func _second(one: Character) -> Archetype:
	for named: String in GameState.ARCHETYPES:
		var path: Archetype = load("res://characters/archetypes/%s.tres" % named) as Archetype
		if path != null and path.vocation == one.vocation and not one.archetypes.has(path):
			return path
	return null

# One equipment row: the slot's name and what is in it.
func _worn(label: String, item: Item) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var tag: Label = Label.new()
	tag.text = label
	tag.custom_minimum_size = Vector2(160.0, 0.0)
	tag.add_theme_color_override(&"font_color", DIM_TINT)
	row.add_child(tag)
	var worn: Label = Label.new()
	worn.text = item.title() if item != null else EMPTY
	worn.custom_minimum_size = PICK_SIZE
	row.add_child(worn)
	return row

# A small dim line, for the notes under a section.
func _aside(text: String) -> Label:
	var line: Label = Label.new()
	line.text = text
	line.add_theme_color_override(&"font_color", DIM_TINT)
	line.add_theme_font_size_override(&"font_size", 16)
	return line
