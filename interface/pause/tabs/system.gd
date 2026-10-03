class_name SystemTab
extends MenuTab

# The System page: its pockets (the saves, sound, graphics, controls and accessibility) along a
# tab row (TabStrip) over the page in hand. Quitting is no pocket of its own: the pause overlay
# offers it under System.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal asked_world()

# -------------------------------------------------------------------------------------------------

@onready var strip: TabStrip = %Strip
@onready var hint: Label = %Hint
@onready var saves: SavesPage = %Journeys

var _save_data: SaveData = null

# =================================================================================================
# METHODS
# =================================================================================================

# Turns its pocket strip one page along.
func cycle(step: int) -> void:
	strip.cycle(step)
	pass

# Hands the save browser the picture to make a new save with, taken before the menu showed.
func set_picture(shot: Image) -> void:
	saves.browser.picture = shot
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Wires the strip, the pages and the hint.
func _ready() -> void:
	saves.browser.loaded.connect(func() -> void: asked_world.emit())
	strip.turned.connect(_on_turned)
	strip.gather()
	Settings.device_changed.connect(func(_pad: bool) -> void: _name_keys())
	pass

# Opens on the Saves pocket whichever was open last, repainting it, and names the keys that turn
# the pockets.
func refresh(save_data: SaveData) -> void:
	_save_data = save_data
	_name_keys()
	if strip.pocket != 0:
		strip.turn_to(0)
		return
	var page: MenuTab = strip.current()
	if page != null:
		page.refresh(_save_data)
	pass

# Puts keyboard focus on the page currently shown in its strip.
func take_focus() -> void:
	var page: MenuTab = strip.current()
	if page != null:
		page.take_focus()
	pass

# Steps between the page and its tab row before the focus moves on its own (TabStrip.steer()).
func _input(event: InputEvent) -> void:
	if is_visible_in_tree() and strip.steer(event):
		get_viewport().set_input_as_handled()
	pass

# The shoulder buttons turn its pockets from anywhere on the page.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event.is_action_pressed(&"focus_right"):
		cycle(1)
	elif event.is_action_pressed(&"focus_left"):
		cycle(-1)
	else:
		return
	get_viewport().set_input_as_handled()
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Repaints a pocket when the strip turns to it, and gives it the focus unless the focus is moving
# along the tabs.
func _on_turned(page: MenuTab) -> void:
	if page == null:
		return
	page.refresh(_save_data)
	if not strip.holds_focus():
		page.take_focus()
	pass

# Says how the pockets turn on the device in hand: the shoulder buttons on a controller; on the
# keyboard, up onto the tabs and along them.
func _name_keys() -> void:
	hint.text = SystemTab.tab_hint()
	pass

# How a row of tabs turns on the device in hand, for every page that has one.
static func tab_hint() -> String:
	if Settings.pad_active:
		return TranslationServer.translate("%s and %s change tabs") % [
				Settings.hint_for(&"focus_left"), Settings.hint_for(&"focus_right")]
	return TranslationServer.translate("Go up to the tabs, then %s and %s change them") % [
			Settings.hint_for(&"ui_left"), Settings.hint_for(&"ui_right")]
