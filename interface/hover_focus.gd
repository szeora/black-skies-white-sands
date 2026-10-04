class_name HoverFocus
extends Node

# One selection at a time, in every menu. The pointer coming over a button that can take the
# focus gives it the focus; and the focus moving off a button the pointer still rests on (by a
# key or a stick) drops that button's pointed-at look, so the pointer's highlight and the keys'
# focus are never on two things at once. Moving the pointer again over the button it rests on
# takes the focus back. A tab (TabStrip) turns its page only when pressed, so the pointer never
# takes its focus.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var _moved: bool = false
var _dimmed: BaseButton = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Runs while the game is paused too, as the menus do, and follows the focus.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	pass

# Notes that the pointer moved, the right stick's pointer as much as the mouse.
func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_moved = true
	pass

# Gives the focus to the button the pointer moved over, lighting it again if the keys had dimmed
# it.
func _process(_delta: float) -> void:
	if not _moved:
		return
	_moved = false
	if not is_instance_valid(_dimmed):
		_dimmed = null
	var under: BaseButton = get_viewport().gui_get_hovered_control() as BaseButton
	if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE or under == null or not _takes(under):
		return
	if under == _dimmed:
		_dimmed = null
		under.notification(Control.NOTIFICATION_MOUSE_ENTER)
	if not under.has_focus():
		under.grab_focus()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Drops the pointed-at look of the button the pointer rests on when the focus moves elsewhere.
func _on_focus_changed(now: Control) -> void:
	var under: BaseButton = get_viewport().gui_get_hovered_control() as BaseButton
	if under == null or under == now or (is_instance_valid(_dimmed) and under == _dimmed):
		return
	_dimmed = under
	under.notification(Control.NOTIFICATION_MOUSE_EXIT)
	pass

# Whether the pointer coming over a button gives it the focus: it takes the focus, it can be
# pressed, it is shown, and it is no tab.
func _takes(pip: BaseButton) -> bool:
	return pip.focus_mode == Control.FOCUS_ALL and not pip.disabled and pip.is_visible_in_tree() \
			and not pip.get_parent() is TabStrip
