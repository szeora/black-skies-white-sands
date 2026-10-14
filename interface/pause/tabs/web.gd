class_name WebTab
extends MenuTab

# The web of principia's page (SOURCE.md, Progression): a whole page of the pause menu, pausing
# the game, where a Character's Trait points are spent. On the left, whose web it is (their name,
# with the keys that turn to the next Character on the roster, their race and where they start,
# their level), the points they have to spend as the page's figure, and the node in focus written
# out as a card would (RulesText): what kind of node it is and whose wedge, its name, what it
# gives, and whether it can be taken now and why not. On the right the web itself (WebChart),
# which takes the keys: the arrows walk it and accept takes the node in focus, as a click does.
# It opens on its own from the overlay's list, on the Dreamer, or from the Party page on whoever
# that page shows (`show_member()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KINDS: Dictionary[WebNode.Kind, String] = {
	WebNode.Kind.START: "Start",
	WebNode.Kind.ENTRY: "Entry",
	WebNode.Kind.MINOR: "Minor",
	WebNode.Kind.NOTABLE: "Notable",
	WebNode.Kind.GIFT: "Gift",
	WebNode.Kind.KEYSTONE: "Keystone",
	WebNode.Kind.BRIDGE: "Bridge",
	WebNode.Kind.DREAM: "Minor",
}

# -------------------------------------------------------------------------------------------------

@onready var chart: WebChart = %Chart
@onready var called: Label = %Called
@onready var turns: HBoxContainer = %Turns
@onready var tagline: Label = %Tagline
@onready var standing: Label = %Standing
@onready var points: Label = %Points
@onready var kind: Label = %Kind
@onready var named: Label = %Named
@onready var gives: RichTextLabel = %Gives
@onready var state: Label = %State
@onready var keys: HBoxContainer = %Keys

var _save_data: SaveData = null
var _shown: Character = null

# =================================================================================================
# METHODS
# =================================================================================================

# Shows one Character's web, as the Party page asks.
func show_member(one: Character) -> void:
	_shown = one
	if is_inside_tree() and _save_data != null:
		_paint()
	pass

# Whose web is shown.
func shown() -> Character:
	return _shown

# Takes the node in focus, when it may be taken, and says whether it was.
func take_focused() -> bool:
	if _shown == null or not _shown.take_node(chart.focus_key):
		AudioManager.play_press(&"refuse")
		return false
	AudioManager.play_press(&"raise")
	_save_data.party_changed.emit()
	_paint()
	return true

# Turns to the next Character on the roster, or the one before (-1).
func turn(step: int) -> void:
	if _save_data == null or _save_data.roster.is_empty():
		return
	var roll: Array[Character] = _save_data.roster
	_shown = roll[posmod(roll.find(_shown) + step, roll.size())]
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	_paint()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the page from the run, on whoever it was asked to show, or the Dreamer.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	if _shown == null or not save_data.roster.has(_shown):
		_shown = save_data.leader()
	_paint()
	pass

# The web takes the keys.
func take_focus() -> void:
	chart.grab_focus()
	pass

# Wires the web's pointing and asking, and names the page's keys.
func _ready() -> void:
	chart.pointed.connect(func(_key: StringName) -> void: _describe())
	chart.asked.connect(func(_key: StringName) -> void: take_focused())
	Widgets.prompt_row(keys, [PackedStringArray(["ui_accept", tr("takes the node")])])
	pass

# The shoulder keys turn to another Character, wherever the focus stands on the page.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	for step: int in [-1, 1]:
		if event.is_action_pressed(&"focus_left" if step < 0 else &"focus_right"):
			get_viewport().set_input_as_handled()
			turn(step)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Paints whose web it is, what they have to spend, the web, and the node in focus.
func _paint() -> void:
	if _shown == null:
		return
	called.text = _shown.display_name
	Widgets.clear(turns)
	if _save_data.roster.size() > 1:
		turns.add_child(Widgets.action_cap(&"focus_left"))
		turns.add_child(Widgets.action_cap(&"focus_right"))
	var home: Principium = _shown.principium()
	tagline.text = "%s · %s" % [_shown.calling(), tr(home.display_name) if home != null
			else tr("The Dream")]
	standing.text = tr("Level %d") % _shown.level
	points.text = str(_shown.trait_points())
	chart.show_character(_shown)
	_describe()
	pass

# Writes the node in focus out: its kind and wedge, its name, what it gives, and whether it may
# be taken now.
func _describe() -> void:
	var one: WebNode = TraitWeb.node(chart.focus_key)
	if one == null or _shown == null:
		return
	var wedge: String = tr(one.principium.display_name) if one.principium != null \
			else tr("The Dream")
	kind.text = "%s · %s" % [tr(KINDS[one.kind]), wedge]
	named.text = one.title()
	gives.text = Glossary.marked(one.gift_text()) if one.trait_given != null \
			else one.gift_text()
	if one.trait_given != null and one.trait_given.grants != null:
		gives.text += "\n\n" + RulesText.action(one.trait_given.grants)
	state.text = _standing_of(one)
	pass

# Whether a node may be taken now, in a sentence, and why not.
func _standing_of(one: WebNode) -> String:
	if one.key == TraitWeb.start_of(_shown):
		return tr("Where %s starts.") % _shown.display_name
	var held: bool = false
	for mine: WebNode in TraitWeb.held_by(_shown):
		held = held or mine == one
	if held:
		var given: WebTrait = one.trait_given
		if given != null and not TraitWeb.working(_shown, given):
			return tr("Taken, but it needs its feature's gift to work.")
		return tr("Taken.")
	if TraitWeb.may_take(_shown, one.key):
		return tr("A Trait point takes it.")
	if _shown.trait_points() < 1:
		return tr("No Trait points left to spend.")
	if one.trait_given != null and not one.trait_given.form_of.is_empty():
		for mine: WebTrait in TraitWeb.traits_of(_shown):
			if mine.form_of == one.trait_given.form_of:
				return tr("Another form of it is held: %s.") % tr(mine.display_name)
	return tr("Out of reach: take a node beside it first.")
