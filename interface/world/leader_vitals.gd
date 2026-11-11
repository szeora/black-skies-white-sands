class_name LeaderVitals
extends HBoxContainer

# The leader's vitals, standing beside the leader on the screen and not in a corner (Roberto,
# November 2026, after Deadlock, whose health sits by its hero): Life as an upright bar just
# left of their body, and left of it a column each for their charges of Energy (the walker's
# stamina, in shields), of Power (discs) and of Essence (stars), filling from the foot. It
# follows where the body shows on the screen, eased, a little to the camera's left of it, so it
# is read without the eye leaving the fight. No box stands under it: each shape is outlined in
# the night's ink, so it reads on the white sand and on the dark alike. A placeholder look.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BAR: Vector2 = Vector2(10.0, 112.0)
const GAP: int = 8
const BESIDE: float = 0.9
const CHEST: float = 1.0
const EASE: float = 10.0
const MARGIN: float = 24.0
const LOOKS: Dictionary[Vitals.Pool, Pips.Look] = {
	Vitals.Pool.GUARD: Pips.Look.SHIELD, Vitals.Pool.POWER: Pips.Look.DISC,
	Vitals.Pool.ESSENCE: Pips.Look.STAR,
}
const TINTS: Dictionary[Vitals.Pool, Color] = {
	Vitals.Pool.GUARD: Palette.GUARD, Vitals.Pool.POWER: Palette.POWER,
	Vitals.Pool.ESSENCE: Palette.ESSENCE,
}
const COLUMNS: Array[Vitals.Pool] = [Vitals.Pool.ESSENCE, Vitals.Pool.POWER, Vitals.Pool.GUARD]

# -------------------------------------------------------------------------------------------------

var member: Character = null
var stamina: Stamina = null
var life: ProgressBar = null
var columns: Dictionary[Vitals.Pool, Pips] = {}

var _body: Node3D = null
var _placed: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Shows a Character's vitals beside a body from now on, their Energy read off a walker's
# stamina.
func watch(one: Character, charges: Stamina, body: Node3D) -> void:
	if stamina != null and stamina.changed.is_connected(_on_stamina_changed):
		stamina.changed.disconnect(_on_stamina_changed)
	member = one
	stamina = charges
	_body = body
	_placed = false
	if stamina != null:
		stamina.changed.connect(_on_stamina_changed)
	refresh()
	pass

# Reads Life, Power and Essence off the Character again, and Energy off the walker.
func refresh() -> void:
	if member == null:
		return
	var whole: Vitals = member.vitals()
	life.max_value = maxi(whole.life, 1)
	life.value = member.pool_left(Vitals.Pool.LIFE)
	columns[Vitals.Pool.POWER].show_count(whole.power, member.pool_left(Vitals.Pool.POWER))
	columns[Vitals.Pool.ESSENCE].show_count(whole.essence,
			member.pool_left(Vitals.Pool.ESSENCE))
	if stamina != null and is_instance_valid(stamina):
		_on_stamina_changed(stamina.level)
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Builds the three columns of charges and the upright bar, and lets the pointer through.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	alignment = BoxContainer.ALIGNMENT_END
	add_theme_constant_override(&"separation", GAP)
	for pool: Vitals.Pool in COLUMNS:
		var column: Pips = Pips.new()
		column.name = Vitals.POOLS[pool] if pool != Vitals.Pool.GUARD else MemberVitals.ENERGY
		column.look = LOOKS[pool]
		column.tint = TINTS[pool]
		column.per_row = 1
		column.upward = true
		column.outlined = true
		column.size_flags_vertical = Control.SIZE_SHRINK_END
		add_child(column)
		columns[pool] = column
	life = ProgressBar.new()
	life.name = "Life"
	life.fill_mode = ProgressBar.FILL_BOTTOM_TO_TOP
	life.show_percentage = false
	life.custom_minimum_size = BAR
	life.size_flags_vertical = Control.SIZE_SHRINK_END
	life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(life)
	pass

# Stands beside the body where it shows on the screen this frame, eased there, kept inside the
# screen; out of sight while the body is, or is behind the camera.
func _process(delta: float) -> void:
	var view: Camera3D = get_viewport().get_camera_3d()
	if view == null or _body == null or not is_instance_valid(_body) \
			or not _body.is_visible_in_tree():
		modulate.a = 0.0
		return
	var chest: Vector3 = _body.get_global_transform_interpolated().origin + Vector3.UP * CHEST
	var beside: Vector3 = chest - view.global_basis.x * BESIDE
	if view.is_position_behind(beside):
		modulate.a = 0.0
		return
	modulate.a = 1.0
	var room: Vector2 = get_viewport_rect().size
	var wanted: Vector2 = view.unproject_position(beside) - Vector2(size.x, size.y * 0.5)
	wanted = wanted.clamp(Vector2.ONE * MARGIN, room - size - Vector2.ONE * MARGIN)
	position = wanted if not _placed else position.lerp(wanted, 1.0 - exp(-EASE * delta))
	_placed = true
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The walker's stamina changed: its whole charges are filled, and the one refilling grows.
func _on_stamina_changed(level: float) -> void:
	var column: Pips = columns[Vitals.Pool.GUARD]
	if floori(level) != column.filled or stamina.charges != column.total:
		column.show_count(stamina.charges, floori(level))
	column.show_partial(level - floorf(level))
	pass
