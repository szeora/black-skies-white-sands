class_name MemberVitals
extends HBoxContainer

# One of the party as their vitals read: their name, then a line each (PoolLine) for Life, for
# Stamina, for Power and for Essence, beside their portrait. It stands on the pause overlay and,
# smaller, on the world's HUD, so the party is read the same in both. Stamina took Guard's place
# (Roberto, November 2026): it is drawn in Guard's shields, as many as the Character has charges
# (what their Guard was: 1 and their Dexterity), and where the Character walks the world it
# follows their walker's own Stamina as it is spent and refills, the charge refilling shown
# growing inside its shield.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FACE: float = 72.0
const LINES_WIDE: float = 212.0
const GAP: int = 12
const LINE_GAP: int = 3
const STAMINA: String = "Stamina"
const POOLS: Array[Vitals.Pool] = [Vitals.Pool.LIFE, Vitals.Pool.GUARD, Vitals.Pool.POWER,
		Vitals.Pool.ESSENCE]

# -------------------------------------------------------------------------------------------------

var member: Character = null
var stamina: Stamina = null

var _lines: Dictionary[Vitals.Pool, PoolLine] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The vitals of one Character, following a walker's Stamina where one is given, with a portrait
# so large and lines so wide.
static func of(one: Character, charges: Stamina = null, face_side: float = FACE,
		lines_wide: float = LINES_WIDE) -> MemberVitals:
	var made: MemberVitals = MemberVitals.new()
	made.member = one
	made.stamina = charges
	made.alignment = BoxContainer.ALIGNMENT_END
	made.add_theme_constant_override(&"separation", GAP)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines: VBoxContainer = VBoxContainer.new()
	lines.custom_minimum_size = Vector2(lines_wide, 0.0)
	lines.add_theme_constant_override(&"separation", LINE_GAP)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var called: Label = Widgets.text_in(made.tr(one.display_name), &"Strong")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	called.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lines.add_child(called)
	for pool: Vitals.Pool in POOLS:
		var line: PoolLine = PoolLine.of(pool)
		if pool == Vitals.Pool.GUARD:
			line.name = STAMINA
		lines.add_child(line)
		made._lines[pool] = line
	made.add_child(lines)
	var face: TextureRect = TextureRect.new()
	face.texture = one.portrait_image()
	face.custom_minimum_size = Vector2.ONE * face_side
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	made.add_child(face)
	if charges != null:
		charges.changed.connect(made._on_stamina_changed)
	made.refresh()
	return made

# Reads every pool again: Life, Power and Essence as the Character has them left, Stamina off
# their walker, or whole for a Character who is not walking.
func refresh() -> void:
	var whole: Vitals = member.vitals()
	_lines[Vitals.Pool.LIFE].show_count(whole.life, member.pool_left(Vitals.Pool.LIFE))
	_lines[Vitals.Pool.POWER].show_count(whole.power, member.pool_left(Vitals.Pool.POWER))
	_lines[Vitals.Pool.ESSENCE].show_count(whole.essence, member.pool_left(Vitals.Pool.ESSENCE))
	if stamina != null and is_instance_valid(stamina):
		_on_stamina_changed(stamina.level)
	else:
		_lines[Vitals.Pool.GUARD].show_count(whole.guard, whole.guard)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The walker's Stamina changed: its whole charges are filled, and the one refilling grows.
func _on_stamina_changed(level: float) -> void:
	var line: PoolLine = _lines[Vitals.Pool.GUARD]
	if floori(level) != line.left or stamina.charges != line.whole:
		line.show_count(stamina.charges, floori(level))
	line.show_partial(level - floorf(level))
	pass
