class_name MenuTab
extends Control

# One page of the pause menu. A docked page (Party, Inventory, Journal) lives on the left of the
# overlay, the world running on beside it, and may have a panel on the right, which pauses the
# game while the keys are in it: it asks to step into the panel or out with `panel_wanted`, and
# the pause menu steps it in and out through `open_panel()` and `close_panel()`. A page that
# `keeps_panel` shows its panel all the while it is up, following whatever the left side has in
# focus, so it covers the right side even with the keys still on the left. Any other page covers
# the screen whole and pauses it (Map, System). A page may ask for another to open in its place
# (`page_wanted`: the Party page opening the web of principia for whoever it shows).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal panel_wanted(open: bool)
signal page_wanted(key: StringName)

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var title: String = ""
@export var docked: bool = false
@export var keeps_panel: bool = false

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

# Steps the keys into the page's right panel; override on a docked page that has one.
func open_panel() -> void:
	pass

# Steps the keys back out to the left; override with open_panel().
func close_panel() -> void:
	pass

# Whether the keys are in the right panel.
func panel_shown() -> bool:
	return false

# How wide what a docked page stands under its name is, on the overlay's left, in pixels: the
# rule under the name is drawn exactly as wide (a rule is never narrower than what it heads).
func column_wide() -> float:
	return 0.0
