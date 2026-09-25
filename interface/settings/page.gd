class_name SettingsPage
extends MenuTab

# =================================================================================================
# HOOKS
# =================================================================================================

# A settings page ignores the run and just repaints from Settings.
func refresh(_save_data: SaveData) -> void:
	repaint()
	pass

# Repaints this page from the current settings; override on every page.
func repaint() -> void:
	pass
