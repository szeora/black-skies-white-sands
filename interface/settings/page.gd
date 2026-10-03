class_name SettingsPage
extends MenuTab

# =================================================================================================
# ELEMENTS
# =================================================================================================

var _lit: bool = false

# =================================================================================================
# HOOKS
# =================================================================================================

# A settings page ignores the run and just repaints from Settings, lighting its switches the first
# time it is shown (Widgets.light_switch()).
func refresh(_save_data: SaveData) -> void:
	if not _lit:
		Widgets.light_switches(self)
		_lit = true
	repaint()
	pass

# Repaints this page from the current settings; override on every page.
func repaint() -> void:
	pass
