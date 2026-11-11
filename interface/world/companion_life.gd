class_name CompanionLife
extends HBoxContainer

# One companion's Life on the world's HUD, and who they are: their portrait, their name, and a
# bar of the Life they have left. Nothing else of theirs is shown out in the world (Roberto,
# November 2026): their Energy, Power and Essence are theirs to spend, read on the pause overlay.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FACE: float = 44.0
const BAR: Vector2 = Vector2(144.0, 8.0)
const GAP: int = 10

# -------------------------------------------------------------------------------------------------

var member: Character = null
var life: ProgressBar = null

# =================================================================================================
# METHODS
# =================================================================================================

# The row for one Character.
static func of(one: Character) -> CompanionLife:
	var made: CompanionLife = CompanionLife.new()
	made.member = one
	made.name = String(one.id).to_pascal_case()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_theme_constant_override(&"separation", GAP)
	var face: TextureRect = TextureRect.new()
	face.texture = one.portrait_image()
	face.custom_minimum_size = Vector2.ONE * FACE
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	made.add_child(face)
	var lines: VBoxContainer = VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var called: Label = Widgets.text_in(made.tr(one.display_name), &"WorldNote")
	called.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	lines.add_child(called)
	made.life = ProgressBar.new()
	made.life.name = "Life"
	made.life.show_percentage = false
	made.life.custom_minimum_size = BAR
	made.life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.add_child(made.life)
	made.add_child(lines)
	made.refresh()
	return made

# Reads the Life the Character has left again.
func refresh() -> void:
	life.max_value = maxi(member.vitals().life, 1)
	life.value = member.pool_left(Vitals.Pool.LIFE)
	pass
