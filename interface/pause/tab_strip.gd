class_name TabStrip
extends HBoxContainer

# A row of tabs over a stack of pages, one tab per MenuTab child of `pages`. The row is a row like
# any other: stepping up from the top of a page (wherever up has nowhere left to go inside it)
# lands on the tab that is open; left and right along the row turn the pages as they go; and down
# goes back into the page (steer(), which its host calls from `_input`). The shoulder buttons
# (focus_left, focus_right) turn it from anywhere on the page too. The keys that turn it stand on
# their pills at either end of the row, which is centred on its page.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal turned(page: MenuTab)

# -------------------------------------------------------------------------------------------------

const PIP_SIZE: Vector2 = Vector2(150.0, 40.0)

# -------------------------------------------------------------------------------------------------

@export var pages: Control = null

var pocket: int = 0

var _tabs: Array[MenuTab] = []
var _pips: Array[Button] = []
var _caps: Array[Label] = []
var _came_from: Control = null

# =================================================================================================
# METHODS
# =================================================================================================

# Rebuilds the strip from the MenuTab children of its pages node, one button each.
func gather() -> void:
	for old: Node in get_children():
		remove_child(old)
		old.queue_free()
	_tabs.clear()
	_pips.clear()
	_caps.clear()
	if pages == null:
		return
	_caps.append(Widgets.key_cap(""))
	add_child(_caps[0])
	for child: Node in pages.get_children():
		var tab: MenuTab = child as MenuTab
		if tab == null:
			continue
		_tabs.append(tab)
		var pip: Button = Button.new()
		pip.text = tab.title
		pip.theme_type_variation = &"PocketOff"
		pip.focus_mode = Control.FOCUS_ALL
		pip.custom_minimum_size = PIP_SIZE
		var spot: int = _pips.size()
		pip.pressed.connect(_on_pip_pressed.bind(spot))
		AudioManager.give_sound(pip, AudioManager.PAGE_SOUND)
		add_child(pip)
		_pips.append(pip)
	_caps.append(Widgets.key_cap(""))
	add_child(_caps[1])
	_name_caps()
	for spot: int in range(_pips.size()):
		var pip: Button = _pips[spot]
		pip.focus_neighbor_left = pip.get_path_to(_pips[maxi(spot - 1, 0)])
		pip.focus_neighbor_right = pip.get_path_to(_pips[mini(spot + 1, _pips.size() - 1)])
		pip.focus_neighbor_top = NodePath(".")
	turn_to(pocket)
	pass

# Shows one page, underlines its button, and announces the turn.
func turn_to(index: int) -> void:
	if _tabs.is_empty():
		return
	pocket = clampi(index, 0, _tabs.size() - 1)
	for spot: int in range(_tabs.size()):
		_tabs[spot].visible = spot == pocket
		_pips[spot].theme_type_variation = &"PocketOn" if spot == pocket else &"PocketOff"
	turned.emit(_tabs[pocket])
	pass

# Turns the strip one page along, wrapping, the focus moving along the row with it when it is
# on the row.
func cycle(step: int) -> void:
	if _tabs.is_empty():
		return
	var on_row: bool = holds_focus()
	turn_to(posmod(pocket + step, _tabs.size()))
	if on_row:
		_came_from = _pips[pocket]
		_pips[pocket].grab_focus()
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	pass

# The page currently shown, or null.
func current() -> MenuTab:
	return _tabs[pocket] if pocket < _tabs.size() else null

# How many pages the strip holds.
func count() -> int:
	return _tabs.size()

# Whether the keyboard focus is on one of the tabs.
func holds_focus() -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return focused != null and focused.get_parent() == self

# The tab button of the page that is open, or null.
func current_pip() -> Button:
	return _pips[pocket] if pocket < _pips.size() else null

# Moves the focus between the page and the row for a step up or down, before the focus would
# move on its own: up from wherever a page has nothing above inside it lands on the open tab, and
# down from the row goes into the page. Says whether it took the step.
func steer(event: InputEvent) -> bool:
	var page: MenuTab = current()
	var focused: Control = get_viewport().gui_get_focus_owner()
	if page == null or focused == null:
		return false
	if holds_focus() and event.is_action_pressed(&"ui_down"):
		page.take_focus()
		return true
	if not event.is_action_pressed(&"ui_up") or not page.is_ancestor_of(focused) \
			or _in_question(focused):
		return false
	var above: Control = focused.find_valid_focus_neighbor(SIDE_TOP)
	if above != null and above != focused and page.is_ancestor_of(above):
		return false
	_came_from = current_pip()
	current_pip().grab_focus()
	return true

# =================================================================================================
# HOOKS
# =================================================================================================

# Centres the row, follows the focus to turn the pages as it moves along the row, and names its
# keys again when the device in hand changes.
func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	get_viewport().gui_focus_changed.connect(_on_focus_changed)
	Settings.device_changed.connect(func(_pad: bool) -> void: _name_caps())
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Turns to the tab the focus moved onto along the row; coming up from the page instead, puts the
# focus on the tab that is open. A click is left to the press.
func _on_focus_changed(now: Control) -> void:
	var spot: int = _pips.find(now as Button) if is_instance_valid(now) and now is Button else -1
	var along: bool = is_instance_valid(_came_from) and _came_from is Button \
			and _pips.has(_came_from as Button)
	_came_from = now
	if spot < 0 or spot == pocket or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		return
	if along:
		turn_to(spot)
		AudioManager.play_press(AudioManager.PAGE_SOUND)
	else:
		_pips[pocket].grab_focus.call_deferred()
	pass

# Names the keys on the pills at either end: left and right along the row on a keyboard, the
# shoulder buttons on a controller.
func _name_caps() -> void:
	if _caps.size() < 2:
		return
	_caps[0].text = Settings.hint_for(&"focus_left" if Settings.pad_active else &"ui_left")
	_caps[1].text = Settings.hint_for(&"focus_right" if Settings.pad_active else &"ui_right")
	pass

# Whether a control stands in a question put over the page (ConfirmBox), whose answers keep the
# focus to themselves.
func _in_question(part: Control) -> bool:
	var at: Node = part
	while at != null and at != self:
		if at is ConfirmBox:
			return true
		at = at.get_parent()
	return false

# A tab pressed: the open one sends the focus down into its page, another turns to its page.
func _on_pip_pressed(spot: int) -> void:
	if spot == pocket:
		_tabs[pocket].take_focus()
	else:
		turn_to(spot)
	pass
