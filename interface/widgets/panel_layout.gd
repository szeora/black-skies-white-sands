class_name PanelLayout
extends Control

# The panels a screen stands on (Layout): a left one, a centre one and a right one, each the
# same translucent pane, shown as the screen asks (`View`): the left alone, the two sides with
# the world between them, all three, or the left and one wide panel in the place of the
# centre and the right. It draws the panels and nothing else: what stands on them is the
# screen's own, laid to the same plan (`Layout.fit()`), so a panel and its contents never
# disagree about where they are.

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal view_changed(view: View)

# -------------------------------------------------------------------------------------------------

enum View { NONE, LEFT, SIDES, THREE, WIDE }

# -------------------------------------------------------------------------------------------------

@export var view: View = View.LEFT

# -------------------------------------------------------------------------------------------------

@onready var left: PanelContainer = %Left
@onready var centre: PanelContainer = %Centre
@onready var right: PanelContainer = %Right

# =================================================================================================
# METHODS
# =================================================================================================

# Shows the panels of one view, the centre as wide as that view has it.
func show_view(wanted: View) -> void:
	view = wanted
	left.visible = wanted != View.NONE
	centre.visible = wanted == View.THREE or wanted == View.WIDE
	right.visible = wanted == View.SIDES or wanted == View.THREE
	Layout.fit(centre, Layout.Slot.WIDE if wanted == View.WIDE else Layout.Slot.CENTRE)
	view_changed.emit(view)
	pass

# The panels shown now, left to right.
func shown() -> Array[PanelContainer]:
	var found: Array[PanelContainer] = []
	for pane: PanelContainer in [left, centre, right]:
		if pane.visible:
			found.append(pane)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Lays the three panels to the plan and shows the view asked for.
func _ready() -> void:
	Layout.fit(left, Layout.Slot.LEFT)
	Layout.fit(right, Layout.Slot.RIGHT)
	show_view(view)
	pass
