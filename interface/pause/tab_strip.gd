class_name TabStrip
extends HBoxContainer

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
	if pages == null:
		return
	for child: Node in pages.get_children():
		var tab: MenuTab = child as MenuTab
		if tab == null:
			continue
		_tabs.append(tab)
		var pip: Button = Button.new()
		pip.text = tab.title
		pip.theme_type_variation = &"PocketOff"
		pip.focus_mode = Control.FOCUS_NONE
		pip.custom_minimum_size = PIP_SIZE
		var spot: int = _pips.size()
		pip.pressed.connect(func() -> void: turn_to(spot))
		AudioManager.give_sound(pip, AudioManager.PAGE_SOUND)
		add_child(pip)
		_pips.append(pip)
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

# Turns the strip one page along, wrapping.
func cycle(step: int) -> void:
	if _tabs.is_empty():
		return
	turn_to(posmod(pocket + step, _tabs.size()))
	AudioManager.play_press(AudioManager.PAGE_SOUND)
	pass

# The page currently shown, or null.
func current() -> MenuTab:
	return _tabs[pocket] if pocket < _tabs.size() else null

# How many pages the strip holds.
func count() -> int:
	return _tabs.size()
