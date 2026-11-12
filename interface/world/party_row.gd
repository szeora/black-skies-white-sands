class_name PartyRow
extends HBoxContainer

# One of the party on the world's HUD, in the list down the top left: their portrait, their
# name and a bar of the Life they have left (LifeBar: what a blow took shows white, then
# drains). The leader's row stands first and larger, and
# under its bar carries their Energy (the walker's stamina) as a bar cut into its charges,
# together exactly as wide as the Life bar over it, the one refilling filling (ChargeBar;
# Roberto, November 2026). A
# companion's shows nothing but who they are and their Life. A row stands on nothing: its
# name is outlined and its bars sit on dark wells of their own, so it reads over sand and sky
# alike (the shade once laid in its corner is gone: Roberto, November 2026).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ENERGY: String = "Energy"
const FACE: float = 44.0
const BAR: Vector2 = Vector2(144.0, 10.0)
const LEADER_FACE: float = 72.0
const LEADER_BAR: Vector2 = Vector2(224.0, 14.0)
const ENERGY_HIGH: float = 10.0
const GAP: int = 10
const LINE_GAP: int = 4

# -------------------------------------------------------------------------------------------------

signal stirred()

# -------------------------------------------------------------------------------------------------

var member: Character = null
var stamina: Stamina = null
var life: LifeBar = null
var energy: ChargeBar = null

# =================================================================================================
# METHODS
# =================================================================================================

# The row for one Character: a companion's, or the leader's when a walker's stamina is given.
static func of(one: Character, charges: Stamina = null) -> PartyRow:
	var made: PartyRow = PartyRow.new()
	var leading: bool = charges != null
	made.member = one
	made.stamina = charges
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
			&"WorldLine" if leading else &"WorldNote")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lines.add_child(called)
	made.life = LifeBar.new()
	made.life.name = "Life"
	made.life.custom_minimum_size = LEADER_BAR if leading else BAR
	made.life.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	made.life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(made.life)
	if leading:
		made.energy = ChargeBar.new()
		made.energy.name = ENERGY
		made.energy.custom_minimum_size = Vector2(LEADER_BAR.x, ENERGY_HIGH)
		made.energy.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		made.energy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lines.add_child(made.energy)
		charges.changed.connect(made._on_stamina_changed)
	made.add_child(lines)
	made.refresh()
	return made

# Reads the Life the Character has left again, and for the leader their Energy off the
# walker; says so (`stirred`) when the Life is not what it was.
func refresh() -> void:
	var before: int = life.left
	life.show_life(member.life_left(), member.vitals().life)
	if life.left != before:
		stirred.emit()
	if energy != null and is_instance_valid(stamina):
		_on_stamina_changed(stamina.level)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The walker's stamina changed: its whole charges are filled, and the one refilling fills;
# says so (`stirred`) while any of it is spent.
func _on_stamina_changed(level: float) -> void:
	energy.show_level(stamina.charges, level)
	if level < float(stamina.charges):
		stirred.emit()
	pass
