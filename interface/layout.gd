class_name Layout
extends RefCounted

# The one plan every screen of panels is laid to (Roberto, November 2026: interfaces in three
# panels, a left one, a centre one and a right one; the centre and the right may stand as one
# wider panel, and the centre may be left out so that the world, and the leader in it, shows
# between the other two). The left panel and the right one are as wide as each other's
# neighbours need and never change; the centre takes what lies between them. Every panel
# stands the same margin in from the screen's edges and ends the same way above its foot,
# where the keys are named over the world. What stands straight on a panel (a page's name, its
# column) keeps the same inset from the panel's edge on every page.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Slot { LEFT, CENTRE, RIGHT, WIDE }

const MARGIN: float = 48.0
const GAP: float = 16.0
const SIDE_WIDE: float = 640.0
const RIGHT_WIDE: float = 592.0
const FOOT: float = 104.0
const INSET: float = 48.0
const COLUMN_TOP: float = 112.0
const COLUMN_FOOT: float = 24.0
const PANE_INSET: Vector2 = Vector2(32.0, 28.0)
const KEYS_HIGH: float = 32.0
const KEYS_FOOT: float = 56.0

# =================================================================================================
# METHODS
# =================================================================================================

# Lays a control over one panel's place on a screen it fills: the panel itself, or, `inside`,
# what stands on it: on the left panel the column under where a page's name stands, inset from
# the panel's edges; on any other, the whole of the panel within its own margins.
static func fit(part: Control, slot: Slot, inside: bool = false) -> void:
	var inset: float = 0.0
	var over: float = 0.0
	var under: float = 0.0
	if inside and slot == Slot.LEFT:
		inset = INSET
		over = COLUMN_TOP
		under = COLUMN_FOOT
	elif inside:
		inset = PANE_INSET.x
		over = PANE_INSET.y
		under = PANE_INSET.y
	part.anchor_top = 0.0
	part.anchor_bottom = 1.0
	part.offset_top = MARGIN + over
	part.offset_bottom = -FOOT - under
	match slot:
		Slot.LEFT:
			part.anchor_left = 0.0
			part.anchor_right = 0.0
			part.offset_left = MARGIN + inset
			part.offset_right = MARGIN + SIDE_WIDE - inset
		Slot.CENTRE:
			part.anchor_left = 0.0
			part.anchor_right = 1.0
			part.offset_left = Layout.centre_from() + inset
			part.offset_right = -(MARGIN + RIGHT_WIDE + GAP) - inset
		Slot.RIGHT:
			part.anchor_left = 1.0
			part.anchor_right = 1.0
			part.offset_left = -(MARGIN + RIGHT_WIDE) + inset
			part.offset_right = -MARGIN - inset
		Slot.WIDE:
			part.anchor_left = 0.0
			part.anchor_right = 1.0
			part.offset_left = Layout.centre_from() + inset
			part.offset_right = -MARGIN - inset
	pass

# Where the centre panel (and the wide one) begins, from the screen's left edge.
static func centre_from() -> float:
	return MARGIN + SIDE_WIDE + GAP

# Lays a row of keys at the foot of the screen, under the panels, from the left margin on.
static func fit_keys(row: Control) -> void:
	row.anchor_left = 0.0
	row.anchor_right = 1.0
	row.anchor_top = 1.0
	row.anchor_bottom = 1.0
	row.offset_left = MARGIN
	row.offset_right = -MARGIN
	row.offset_top = -KEYS_FOOT - KEYS_HIGH
	row.offset_bottom = -KEYS_FOOT
	pass
