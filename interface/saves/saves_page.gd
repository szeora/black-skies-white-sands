class_name SavesPage
extends MenuTab

# The System page's Saves pocket: the save browser (SaveBrowser), where the run in play can be
# saved anew and any journey's saves loaded or deleted.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@onready var browser: SaveBrowser = %Browser

# =================================================================================================
# HOOKS
# =================================================================================================

# Lists every journey afresh.
func refresh(_save_data: SaveData) -> void:
	browser.open()
	pass

# Puts the focus on the first entry of the open journey.
func take_focus() -> void:
	browser.take_focus()
	pass
