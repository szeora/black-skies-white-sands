class_name MenuTab
extends Control

# One page of the pause menu. A docked page (Party, Inventory, Journal) lives on the left of the
# overlay, the world running on beside it, and may open a panel on the right, which pauses the
# game while it is up: it asks for that panel with `panel_wanted`, and the pause menu opens and
# closes it through `open_panel()` and `close_panel()`. Any other page covers the screen whole
# and pauses it (Map, System).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal panel_wanted(open: bool)

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var title: String = ""
@export var docked: bool = false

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

# Opens the page's right panel and moves the focus into it; override on a docked page that has one.
func open_panel() -> void:
	pass

# Closes the right panel and gives the focus back to the left; override with open_panel().
func close_panel() -> void:
	pass

# Whether the right panel is open.
func panel_shown() -> bool:
	return false
