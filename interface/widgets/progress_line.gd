class_name ProgressLine
extends Control

# A progress bar drawn as a hairline is (Hairline): a thin track across its width with a tick
# where it ends, the part reached drawn over it in a heavier stroke, and a four-pointed star
# where it has got to, the place the share stands at. It reads as the rules and stars round it
# rather than a filled box, and takes a ProgressBar's two numbers (`max_value`, `value`), so a
# fill tweened through `value` draws itself. Its inks are the hairline's (`Hairline.line`,
# `Hairline.mark`, SkinMaker), so it turns over with its ground.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TRACK: float = 2.0
const REACHED: float = 4.0
const STAR_SIDE: float = 18.0
const TICK_REACH: float = 6.0
const HIGH: float = 24.0

# -------------------------------------------------------------------------------------------------

@export var max_value: float = 1.0:
	set = set_max_value
@export var value: float = 0.0:
	set = set_value

# =================================================================================================
# METHODS
# =================================================================================================

# Sets what a full line stands for.
func set_max_value(whole: float) -> void:
	max_value = whole
	queue_redraw()
	pass

# Sets how far along it has got.
func set_value(reached: float) -> void:
	value = reached
	queue_redraw()
	pass

# How much of the line is reached, from none of it to the whole.
func share() -> float:
	return clampf(value / max_value, 0.0, 1.0) if max_value > 0.0 else 0.0

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through: a progress line is never pressed.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# Room across the line for its star.
func _get_minimum_size() -> Vector2:
	return Vector2(0.0, HIGH)

# Redraws in the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED or what == NOTIFICATION_RESIZED:
		queue_redraw()
	pass

# Draws the track and its end, the part reached over it, and the star where it has got to,
# kept within the line however far it has come.
func _draw() -> void:
	var line: Color = get_theme_color(&"line", &"Hairline")
	var mark: Color = get_theme_color(&"mark", &"Hairline")
	var middle: float = size.y * 0.5
	var inset: float = STAR_SIDE * 0.5
	var far: float = size.x - inset
	draw_line(Vector2(inset, middle), Vector2(far, middle), line, TRACK, true)
	draw_line(Vector2(far, middle - TICK_REACH), Vector2(far, middle + TICK_REACH), mark, TRACK,
			true)
	var reached: float = lerpf(inset, far, share())
	if reached > inset:
		draw_line(Vector2(inset, middle), Vector2(reached, middle), mark, REACHED, true)
	draw_colored_polygon(Widgets.star_points(Vector2(reached, middle), STAR_SIDE), mark)
	pass
