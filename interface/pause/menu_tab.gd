class_name MenuTab
extends Control

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var key: StringName = &""
@export var title: String = ""

# =================================================================================================
# HOOKS
# =================================================================================================

# Repaints the page from the run; override on every page.
func refresh(_save_data: SaveData) -> void:
	pass

# Puts keyboard focus on this page's first usable control.
func take_focus() -> void:
	Widgets.grab_first_focus(self)
	pass
