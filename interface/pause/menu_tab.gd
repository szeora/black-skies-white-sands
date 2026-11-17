class_name MenuTab
extends Control

# One page of the pause menu. Every page stands on the pause menu's panels (PanelLayout), in the
# view it names (`view`): its column on the left one, and whatever else it has on the centre and
# the right, or on the one wide panel in their place (`left_part` and the like, which
# `lay_out()` sets to the plan). A page whose centre may be left out
# (`centre_optional`) is told when it is (`leave_centre_out()`), so that the world shows between
# its sides; one whose right panel may be (`right_optional`: the Skills page's list) likewise
# (`leave_right_out()`). A page with something drawn on no panel (the tree of skills, between
# the panels) may ask for the world to be veiled under it (`veiled`).
#
# A docked page (Party, Inventory, Journal) lives on the left of the
# overlay, the world running on beside it, and may have a panel on the right, which pauses the
# game while the keys are in it: it asks to step into the panel or out with `panel_wanted`, and
# the pause menu steps it in and out through `open_panel()` and `close_panel()`. A page that
# `keeps_panel` shows its panel all the while it is up, following whatever the left side has in
# focus, so it covers the right side even with the keys still on the left. Any other page covers
# the screen whole and pauses it (Map, System). A page not `on_overlay` is not on the
# overlay's list at all: it is opened
# only from a place in the world (PauseMenu.open_station_page(): the Grimoire and the tree of
# skills, at a site to rest at and the Tower's lectern; Roberto, November 2026).

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal panel_wanted(open: bool)

# -------------------------------------------------------------------------------------------------

@export var key: StringName = &""
@export var title: String = ""
@export var docked: bool = false
@export var keeps_panel: bool = false
@export var view: PanelLayout.View = PanelLayout.View.LEFT
@export var centre_optional: bool = false
@export var right_optional: bool = false
@export var veiled: bool = false
@export var on_overlay: bool = true

# -------------------------------------------------------------------------------------------------

@export var left_part: Control = null
@export var centre_part: Control = null
@export var right_part: Control = null
@export var wide_part: Control = null

# =================================================================================================
# METHODS
# =================================================================================================

# Lays what the page stands on each panel to the plan (Layout): the pause menu asks it once,
# as it gathers its pages.
func lay_out() -> void:
	var parts: Dictionary[Layout.Slot, Control] = {Layout.Slot.LEFT: left_part,
			Layout.Slot.CENTRE: centre_part, Layout.Slot.RIGHT: right_part,
			Layout.Slot.WIDE: wide_part}
	for slot: Layout.Slot in parts:
		if parts[slot] != null:
			Layout.fit(parts[slot], slot, true)
	pass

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

# Leaves the page's centre out, or puts it back.
func leave_centre_out(out: bool) -> void:
	if centre_part != null:
		centre_part.visible = not out
	pass

# Leaves the page's right panel out, or puts it back.
func leave_right_out(out: bool) -> void:
	if right_part != null:
		right_part.visible = not out
	pass

# How wide what a docked page stands under its name is, on the overlay's left, in pixels: the
# rule under the name is drawn exactly as wide (a rule is never narrower than what it heads).
func column_wide() -> float:
	return 0.0
