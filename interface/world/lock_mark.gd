class_name LockMark
extends Control

# The mark on what the leader is locked on: the four-pointed star, drawn where the foe's chest
# shows on the screen, in the ink a line over the world takes (white over the dark, black over
# the light). A placeholder mark of the interface's own vocabulary, Roberto's to redraw.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const SIDE: float = 20.0

# -------------------------------------------------------------------------------------------------

var _point: Node3D = null

# =================================================================================================
# METHODS
# =================================================================================================

# Marks a point in the world from now on, or nothing.
func mark(point: Node3D) -> void:
	_point = point
	visible = point != null
	queue_redraw()
	pass

# What the mark stands on, or null.
func marked() -> Node3D:
	return _point if is_instance_valid(_point) else null

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through, takes the ink of a line over the world, and starts with no mark.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = Hairline.WORLD_INK
	material = paint
	visible = false
	pass

# Follows the point every frame it is shown.
func _process(_delta: float) -> void:
	if visible:
		queue_redraw()
	pass

# Draws the star where the point shows, unless it is behind the camera.
func _draw() -> void:
	var view: Camera3D = get_viewport().get_camera_3d()
	if view == null or marked() == null or view.is_position_behind(_point.global_position):
		return
	var paint: ShaderMaterial = material as ShaderMaterial
	paint.set_shader_parameter(&"on_dark", get_theme_color(&"on_dark", &"Hairline"))
	paint.set_shader_parameter(&"on_light", get_theme_color(&"on_light", &"Hairline"))
	draw_colored_polygon(Widgets.star_points(view.unproject_position(_point.global_position)
			- global_position, SIDE), Color.WHITE)
	pass
