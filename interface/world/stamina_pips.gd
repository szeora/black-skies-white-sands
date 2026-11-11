class_name StaminaPips
extends Control

# The leader's charges of stamina over the world: one short stroke a charge in a row, whole
# while the charge is, drawn as far as it has refilled and faint past that. A placeholder mark,
# Roberto's to redraw: it stands in the interface's own line, in the inks a hairline over the
# world takes (white over the dark, black over the light; `Hairline.on_dark`, `on_light`).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const STROKE: float = 48.0
const GAP: float = 8.0
const THICK: float = 4.0
const FAINT: float = 0.25

# -------------------------------------------------------------------------------------------------

var _stamina: Stamina = null

# =================================================================================================
# METHODS
# =================================================================================================

# Shows a walker's stamina from now on, redrawn whenever it changes.
func watch(stamina: Stamina) -> void:
	if _stamina != null and _stamina.changed.is_connected(_on_changed):
		_stamina.changed.disconnect(_on_changed)
	_stamina = stamina
	_stamina.changed.connect(_on_changed)
	update_minimum_size()
	queue_redraw()
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through and takes the ink of a line over the world.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = Hairline.WORLD_INK
	material = paint
	pass

# Room for every charge's stroke in a row.
func _get_minimum_size() -> Vector2:
	var many: int = _stamina.charges if _stamina != null else 0
	return Vector2(float(many) * STROKE + float(maxi(many - 1, 0)) * GAP, THICK * 2.0)

# Draws each charge's stroke: whole as far as it is filled, faint beyond.
func _draw() -> void:
	if _stamina == null or not is_instance_valid(_stamina):
		return
	var paint: ShaderMaterial = material as ShaderMaterial
	paint.set_shader_parameter(&"on_dark", get_theme_color(&"on_dark", &"Hairline"))
	paint.set_shader_parameter(&"on_light", get_theme_color(&"on_light", &"Hairline"))
	var height: float = size.y * 0.5
	for index: int in range(_stamina.charges):
		var from: float = float(index) * (STROKE + GAP)
		var share: float = clampf(_stamina.level - float(index), 0.0, 1.0)
		draw_line(Vector2(from, height), Vector2(from + STROKE, height),
				Color(1.0, 1.0, 1.0, FAINT), THICK)
		if share > 0.0:
			draw_line(Vector2(from, height), Vector2(from + STROKE * share, height),
					Color.WHITE, THICK)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The stamina changed: draw it again.
func _on_changed(_level: float) -> void:
	queue_redraw()
	pass
