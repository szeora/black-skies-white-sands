class_name SkillsTab
extends MenuTab

# The Skills page (a placeholder name): a whole page of the pause menu, pausing the game,
# where the leader buys nodes of the tree of skills with Sora, each one a level (Roberto,
# November 2026: the tree is the leader's alone, and the tree itself is the centre of its
# page). On the left panel, whose tree it is (their name, their race and where they start,
# their level), what the next node costs as the page's figure over the Sora held, the node in
# focus written out as a card would (RulesText): what kind of node it is and whose wedge, its
# name, what it gives, and whether it can be taken now and why not; and the page's own keys,
# one to a line. Between the panels, on no panel of its own, the tree (SkillChart), which is
# zoomed and slid as the map is and takes the keys: the arrows walk it and accept takes the
# node in focus, as a click does. On the right panel, everything the leader has from the
# tree so far (`active`): what the nodes add to each Attribute, then every skill held by its
# kind, with what it does. The menu-view key leaves that panel out, and the tree takes its
# room; the list follows the tree, turning to the skill in focus when it is one held.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TRIGGER_ZOOM: float = 1.6

# -------------------------------------------------------------------------------------------------

@onready var chart: SkillChart = %Chart
@onready var called: Label = %Called
@onready var tagline: Label = %Tagline
@onready var standing: Label = %Standing
@onready var points: Label = %Points
@onready var purse: Label = %Purse
@onready var kind: Label = %Kind
@onready var named: Label = %Named
@onready var gives: RichTextLabel = %Gives
@onready var state: Label = %State
@onready var keys: VBoxContainer = %Keys
@onready var list: ScrollContainer = %List
@onready var active: VBoxContainer = %Active

var _save_data: SaveData = null
var _shown: Character = null
var _rows: Dictionary[StringName, Control] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# Whose tree is shown: the leader's.
func shown() -> Character:
	return _shown

# Takes the node in focus, when it may be taken, and says whether it was.
func take_focused() -> bool:
	if _shown == null or not _save_data.buy_node(chart.focus_key):
		AudioManager.play_press(&"refuse")
		return false
	AudioManager.play_press(&"raise")
	_paint()
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the page from the run, on its leader.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_shown = save_data.leader()
	_paint()
	pass

# The tree takes the keys.
func take_focus() -> void:
	chart.grab_focus()
	pass

# Leaves the list of what is held out, the tree taking its room, or puts it back.
func leave_right_out(out: bool) -> void:
	super(out)
	Layout.fit(chart, Layout.Slot.WIDE if out else Layout.Slot.CENTRE)
	pass

# Wires the tree's pointing and asking, lays it between the panels and names the page's keys.
func _ready() -> void:
	chart.pointed.connect(func(_key: StringName) -> void: _describe())
	chart.asked.connect(func(_key: StringName) -> void: take_focused())
	Layout.fit(chart, Layout.Slot.CENTRE)
	_name_keys()
	pass

# The tree's keys past the arrows: the triggers (or the page keys) zoom on the node in
# focus, and one key shows the whole tree again.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _shown == null:
		return
	if Settings.fresh_press(event, &"tab_right"):
		chart.zoom_on_focus(TRIGGER_ZOOM)
	elif Settings.fresh_press(event, &"tab_left"):
		chart.zoom_on_focus(1.0 / TRIGGER_ZOOM)
	elif event.is_action_pressed(&"map_whole"):
		chart.show_whole()
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Paints whose tree it is, what the next node costs and the Sora held, the tree, what is
# held from it, and the node in focus.
func _paint() -> void:
	if _shown == null:
		return
	called.text = _shown.display_name
	var home: Principium = _shown.principium()
	tagline.text = "%s · %s" % [_shown.calling(), tr(home.display_name) if home != null
			else tr("The Dream")]
	standing.text = tr("Level %d") % _shown.level
	points.text = str(_save_data.node_cost())
	purse.text = tr("%d Sora held") % _save_data.inventory.currency
	chart.show_character(_shown)
	_list()
	_describe()
	pass

# Writes the node in focus out: its kind and wedge, its name, what it gives, and whether it may
# be taken now.
func _describe() -> void:
	var one: SkillNode = SkillTree.node(chart.focus_key)
	if one == null or _shown == null:
		return
	var wedge: String = tr(one.principium.display_name) if one.principium != null \
			else tr("The Dream")
	kind.text = "%s · %s" % [tr(one.kind_name()), wedge]
	named.text = one.title()
	gives.text = Glossary.marked(one.gift_text()) if one.skill != null \
			else one.gift_text()
	state.text = _standing_of(one)
	if one.skill != null and _rows.has(one.skill.key):
		list.ensure_control_visible.call_deferred(_rows[one.skill.key])
	pass

# Writes what the leader has from the tree down the right panel: what its nodes add to each
# Attribute, then the skills held, kind by kind, each with what it does.
func _list() -> void:
	Widgets.clear(active)
	_rows.clear()
	var boost: Attributes = SkillTree.boost_of(_shown)
	var gains: PackedStringArray = []
	for score: Attributes.Kind in Attributes.NAMES:
		if boost.value(score) > 0:
			gains.append("%s +%d" % [tr(Attributes.NAMES[score]), boost.value(score)])
	if not gains.is_empty():
		active.add_child(SectionHead.of(tr("Attributes")))
		active.add_child(_line(" · ".join(gains), &"Strong"))
	var held: Array[Skill] = SkillTree.skills_of(_shown)
	for sort: int in range(Skill.KINDS.size()):
		var headed: bool = false
		for one: Skill in held:
			if one.kind != sort:
				continue
			if not headed:
				active.add_child(SectionHead.of(tr(Skill.KINDS[sort])))
				headed = true
			var title: Label = _line(tr(one.display_name), &"Strong")
			active.add_child(title)
			active.add_child(_line(tr(one.blurb) if SkillTree.working(_shown, one)
					else tr("It needs its feature's gift to work."), &"Note"))
			_rows[one.key] = title
	if gains.is_empty() and held.is_empty():
		active.add_child(_line(tr("Nothing yet: what the tree gives is listed here."), &"Note"))
	pass

# One line of the list, wrapped to the panel.
func _line(words: String, style: StringName) -> Label:
	var made: Label = Widgets.text_in(words, style)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	return made

# Names the page's own keys down the left panel, one to a line: taking a node, the zoom (the
# wheel on a keyboard and mouse, the triggers on a controller) and the whole tree.
func _name_keys() -> void:
	var pairs: Array[PackedStringArray] = [
		PackedStringArray(["ui_accept", tr("takes the node")]),
		PackedStringArray(["", tr("zoom"), "tab_left tab_right", tr("Scroll Wheel")]),
		PackedStringArray(["map_whole", tr("the whole tree")]),
	]
	Widgets.clear(keys)
	for pair: PackedStringArray in pairs:
		var row: HBoxContainer = HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", 10)
		keys.add_child(row)
		Widgets.prompt_row(row, [pair])
	pass

# Whether a node may be taken now, in a sentence, and why not.
func _standing_of(one: SkillNode) -> String:
	if one.key == SkillTree.start_of(_shown):
		return tr("Where %s starts.") % _shown.display_name
	var held: bool = false
	for mine: SkillNode in SkillTree.held_by(_shown):
		held = held or mine == one
	if held:
		var given: Skill = one.skill
		if given != null and not SkillTree.working(_shown, given):
			return tr("Taken, but it needs its feature's gift to work.")
		return tr("Taken.")
	if SkillTree.may_take(_shown, one.key):
		var cost: int = _save_data.node_cost()
		var held_sora: int = _save_data.inventory.currency
		return tr("%d Sora takes it.") % cost if held_sora >= cost \
				else tr("Not enough Sora: %d of %d.") % [held_sora, cost]
	if one.skill != null and not one.skill.form_of.is_empty():
		for mine: Skill in SkillTree.skills_of(_shown):
			if mine.form_of == one.skill.form_of:
				return tr("Another form of it is held: %s.") % tr(mine.display_name)
	return tr("Out of reach: take a node beside it first.")
