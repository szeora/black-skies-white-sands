class_name TargetMark
extends Control

# The mark on the chest of whoever an action is aimed at: a broken ring with four ticks pointing
# in, red when the aim is hostile and blue when it is friendly, breathing slowly so it reads over
# any body. It is drawn round its own position, so a unit only has to place it on the projected
# chest.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const RADIUS: float = 26.0
const TICK: float = 10.0
const WIDTH: float = 3.0
const GAP: float = 0.35
const BREATH: float = 0.12
const BREATH_RATE: float = 4.0
const HOSTILE_TINT: Color = Color(1.0, 0.24, 0.2)
const FRIENDLY_TINT: Color = Palette.PARTY
const SHADE: Color = Color(0.04, 0.03, 0.08, 0.7)

# -------------------------------------------------------------------------------------------------

var hostile: bool = true

var _clock: float = 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the mouse through and keeps the mark out of any layout.
func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ZERO
	pass

# Breathes the mark while it shows.
func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta * BREATH_RATE
	queue_redraw()
	pass

# Draws the broken ring and its four ticks, a dark shade under each line so it reads on pale
# steel as well as on a dark hide.
func _draw() -> void:
	var tint: Color = HOSTILE_TINT if hostile else FRIENDLY_TINT
	var reach: float = RADIUS * (1.0 + sin(_clock) * BREATH)
	for pass_index: int in range(2):
		var colour: Color = SHADE if pass_index == 0 else tint
		var wide: float = WIDTH + 2.0 if pass_index == 0 else WIDTH
		for quarter: int in range(4):
			var from: float = TAU * 0.25 * float(quarter) + GAP
			draw_arc(Vector2.ZERO, reach, from, from + TAU * 0.25 - GAP * 2.0, 12, colour, wide,
					true)
			var way: Vector2 = Vector2.from_angle(TAU * 0.25 * float(quarter))
			draw_line(way * (reach + TICK), way * (reach - TICK * 0.4), colour, wide, true)
	pass
