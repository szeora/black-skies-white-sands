class_name SlotMark
extends Control

# The four slots a spell is cast from, drawn small as the D-pad that casts them: four squares
# in a cross, Up over Left and Right over Down, the one a spell is set in lit and the rest
# dim; none lit for a spell set in no slot. Its inks are the theme's
# (`SkinMaker._drawings()`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const KIND: StringName = &"SlotMark"
const PLACES: Array[Vector2] = [Vector2(1.0, 2.0), Vector2(1.0, 0.0), Vector2(2.0, 1.0),
		Vector2(0.0, 1.0)]
const GAP_SHARE: float = 0.12

# -------------------------------------------------------------------------------------------------

var slot: int = SaveData.NO_SPELL

# =================================================================================================
# METHODS
# =================================================================================================

# The mark of a slot (or of none), so many pixels a side.
static func of(lit: int, side: float) -> SlotMark:
	var made: SlotMark = SlotMark.new()
	made.custom_minimum_size = Vector2.ONE * side
	made.slot = lit
	return made

# Lights another slot, or none.
func show_slot(lit: int) -> void:
	slot = lit
	queue_redraw()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Redraws when it is given another size or another theme.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the four squares, the slot's own in the figure's ink.
func _draw() -> void:
	var side: float = minf(size.x, size.y)
	var cell: float = side / 3.0
	var gap: float = cell * GAP_SHARE
	var corner: Vector2 = (size - Vector2.ONE * side) * 0.5
	for index: int in range(PLACES.size()):
		draw_rect(Rect2(corner + PLACES[index] * cell + Vector2.ONE * gap,
				Vector2.ONE * (cell - gap * 2.0)),
				get_theme_color(&"lit" if index == slot else &"dim", KIND))
	pass
