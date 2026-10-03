class_name SettingsPage
extends MenuTab

# A page of settings. Every one stands in the same centred column, as wide as the Graphics page's
# grid of options, so turning from one to the next the page keeps its place.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CONTENT_WIDE: float = 904.0

# -------------------------------------------------------------------------------------------------

var _lit: bool = false

# =================================================================================================
# HOOKS
# =================================================================================================

# A settings page ignores the run and just repaints from Settings, the first time it is shown
# lighting its switches (Widgets.light_switch()) and standing its frame in the shared column.
func refresh(_save_data: SaveData) -> void:
	if not _lit:
		Widgets.light_switches(self)
		_set_column()
		_lit = true
	repaint()
	pass

# Repaints this page from the current settings; override on every page.
func repaint() -> void:
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Stands the page's frame in the centred column every settings page shares, its full height.
func _set_column() -> void:
	var frame: Control = get_node_or_null(^"Frame") as Control
	if frame == null:
		return
	frame.custom_minimum_size.x = 0.0
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.0
	frame.anchor_bottom = 1.0
	frame.offset_left = -CONTENT_WIDE * 0.5
	frame.offset_right = CONTENT_WIDE * 0.5
	frame.offset_top = 0.0
	frame.offset_bottom = 0.0
	pass
