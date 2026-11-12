class_name PartyRow
extends HBoxContainer

# One of the party on the world's HUD, in the list down the top left: their portrait, their
# name and a bar of the Life they have left. The leader's row stands first and larger, and
# under its bar carries a line each of their charges of Energy (the walker's stamina, in
# shields, the one refilling growing inside its shield), of Power (discs) and of Essence
# (stars). A companion's shows nothing but who they are and their Life (Roberto, November
# 2026). The rows stand on a soft shade laid in the corner, as the pause overlay's sides do,
# and carry no outline or box of their own.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ENERGY: String = "Energy"
const FACE: float = 44.0
const BAR: Vector2 = Vector2(144.0, 8.0)
const LEADER_FACE: float = 72.0
const LEADER_BAR: Vector2 = Vector2(224.0, 12.0)
const GAP: int = 10
const LINE_GAP: int = 4
const POOLS: Array[Vitals.Pool] = [Vitals.Pool.GUARD, Vitals.Pool.POWER, Vitals.Pool.ESSENCE]
const LOOKS: Dictionary[Vitals.Pool, Pips.Look] = {
	Vitals.Pool.GUARD: Pips.Look.SHIELD, Vitals.Pool.POWER: Pips.Look.DISC,
	Vitals.Pool.ESSENCE: Pips.Look.STAR,
}
const TINTS: Dictionary[Vitals.Pool, Color] = {
	Vitals.Pool.GUARD: Palette.GUARD, Vitals.Pool.POWER: Palette.POWER,
	Vitals.Pool.ESSENCE: Palette.ESSENCE,
}

# -------------------------------------------------------------------------------------------------

var member: Character = null
var stamina: Stamina = null
var life: ProgressBar = null
var charges: Dictionary[Vitals.Pool, Pips] = {}

# =================================================================================================
# METHODS
# =================================================================================================

# The row for one Character: a companion's, or the leader's when a walker's stamina is given.
static func of(one: Character, energy: Stamina = null) -> PartyRow:
	var made: PartyRow = PartyRow.new()
	var leading: bool = energy != null
	made.member = one
	made.stamina = energy
	made.name = String(one.id).to_pascal_case()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", GAP)
	var face: TextureRect = TextureRect.new()
	face.texture = one.portrait_image()
	face.custom_minimum_size = Vector2.ONE * (LEADER_FACE if leading else FACE)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	made.add_child(face)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override(&"separation", LINE_GAP)
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var called: Label = Widgets.text_in(made.tr(one.display_name),
			&"Strong" if leading else &"Label")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lines.add_child(called)
	made.life = ProgressBar.new()
	made.life.name = "Life"
	made.life.show_percentage = false
	made.life.custom_minimum_size = LEADER_BAR if leading else BAR
	made.life.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	made.life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(made.life)
	if leading:
		for pool: Vitals.Pool in POOLS:
			var line: Pips = Pips.new()
			line.name = Vitals.POOLS[pool] if pool != Vitals.Pool.GUARD \
					else ENERGY
			line.look = LOOKS[pool]
			line.tint = TINTS[pool]
			line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			lines.add_child(line)
			made.charges[pool] = line
		energy.changed.connect(made._on_stamina_changed)
	made.add_child(lines)
	made.refresh()
	return made

# Reads the Life the Character has left again, and for the leader their charges: Power and
# Essence off the Character, Energy off the walker.
func refresh() -> void:
	var whole: Vitals = member.vitals()
	life.max_value = maxi(whole.life, 1)
	life.value = member.pool_left(Vitals.Pool.LIFE)
	if charges.is_empty():
		return
	charges[Vitals.Pool.POWER].show_count(whole.power, member.pool_left(Vitals.Pool.POWER))
	charges[Vitals.Pool.ESSENCE].show_count(whole.essence,
			member.pool_left(Vitals.Pool.ESSENCE))
	if is_instance_valid(stamina):
		_on_stamina_changed(stamina.level)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The walker's stamina changed: its whole charges are filled, and the one refilling grows.
func _on_stamina_changed(level: float) -> void:
	var line: Pips = charges[Vitals.Pool.GUARD]
	if floori(level) != line.filled or stamina.charges != line.total:
		line.show_count(stamina.charges, floori(level))
	line.show_partial(level - floorf(level))
	pass
