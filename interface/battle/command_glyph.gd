@tool
class_name CommandGlyph
extends Control

# The face-button shape a battle command is known by (the combat interface mockup): a square for
# Action, a triangle for Spell, a circle for Defiance, drawn as a thick outline in the button's
# colour, the way the controller's own buttons are marked.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Shape { SQUARE, TRIANGLE, CIRCLE, CROSS }

const STROKE: float = 6.0

# -------------------------------------------------------------------------------------------------

@export var shape: Shape = Shape.SQUARE:
	set(value):
		shape = value
		queue_redraw()
@export var tint: Color = Color.WHITE:
	set(value):
		tint = value
		queue_redraw()

# =================================================================================================
# HOOKS
# =================================================================================================

# Draws the shape inside the control's square, inset by half a stroke so nothing is clipped.
func _draw() -> void:
	var side: float = minf(size.x, size.y) - STROKE
	var middle: Vector2 = size * 0.5
	var half: float = side * 0.5
	match shape:
		Shape.SQUARE:
			draw_rect(Rect2(middle - Vector2.ONE * half, Vector2.ONE * side), tint, false, STROKE)
		Shape.TRIANGLE:
			var tip: Vector2 = middle + Vector2(0.0, -half)
			var left: Vector2 = middle + Vector2(-half, half * 0.8)
			var right: Vector2 = middle + Vector2(half, half * 0.8)
			draw_polyline(PackedVector2Array([tip, right, left, tip]), tint, STROKE, true)
		Shape.CIRCLE:
			draw_arc(middle, half, 0.0, TAU, 48, tint, STROKE, true)
		Shape.CROSS:
			draw_line(middle - Vector2.ONE * half, middle + Vector2.ONE * half, tint, STROKE, true)
			draw_line(middle + Vector2(-half, half), middle + Vector2(half, -half), tint, STROKE,
					true)
	pass
