class_name ConfirmBox
extends Control

# A question put before something that cannot be taken back (quitting with the run unsaved,
# deleting a save, loading over the run): the question, a line on what it costs, a yes and a no,
# over a veil that dims and blocks everything behind it. The focus starts on the no and cannot
# leave the two; back answers no. It covers the whole screen wherever it is put (`top_level`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal answered(yes: bool)

# -------------------------------------------------------------------------------------------------

@onready var question: Label = %Question
@onready var detail: Label = %Detail
@onready var agree: Button = %Agree
@onready var refuse: Button = %Refuse

var _on_yes: Callable = Callable()
var _came_from: Control = null

# =================================================================================================
# METHODS
# =================================================================================================

# Puts a question, with a line on what it costs (none when empty) and the words of its yes, and
# calls `on_yes` if it is answered yes.
func ask(asked: String, costs: String, yes_words: String, on_yes: Callable) -> void:
	question.text = asked
	detail.text = costs
	detail.visible = not costs.is_empty()
	agree.text = yes_words
	_on_yes = on_yes
	_came_from = get_viewport().gui_get_focus_owner()
	show()
	refuse.grab_focus()
	AudioManager.play_press(&"open")
	pass

# Takes the question down unanswered, as when the menu under it closes.
func dismiss() -> void:
	_on_yes = Callable()
	hide()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Starts hidden over the whole screen, the two answers pointing only at each other.
func _ready() -> void:
	top_level = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()
	agree.pressed.connect(_answer.bind(true))
	refuse.pressed.connect(_answer.bind(false))
	AudioManager.give_sound(refuse, &"back")
	_pair(agree, refuse)
	_pair(refuse, agree)
	pass

# Back answers no while the question is up.
func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed(&"cancel"):
		return
	get_viewport().set_input_as_handled()
	AudioManager.play_press(&"back")
	_answer(false)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Points one answer's focus at the other every way but up and down, which stay put.
func _pair(own: Button, other: Button) -> void:
	var there: NodePath = own.get_path_to(other)
	own.focus_neighbor_left = there
	own.focus_neighbor_right = there
	own.focus_next = there
	own.focus_previous = there
	own.focus_neighbor_top = NodePath(".")
	own.focus_neighbor_bottom = NodePath(".")
	pass

# Takes the question down, gives the focus back to where it was, and acts on a yes.
func _answer(yes: bool) -> void:
	var then: Callable = _on_yes
	hide()
	_on_yes = Callable()
	if is_instance_valid(_came_from) and _came_from.is_visible_in_tree():
		_came_from.grab_focus()
	answered.emit(yes)
	if yes and then.is_valid():
		then.call()
	pass
