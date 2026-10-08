class_name TurnStrip
extends HBoxContainer

# The turn order across the top of a battle: whoever is acting first, larger, turned over onto
# the sand and standing between the twin moons (TwinMoons, as a figure stands between the two of
# the night's chart), then everyone still to act this round. Each is a framed portrait with its
# Life under it, and what it carries in small badges below, on two lines no wider than the
# portrait (MarkLine): one a stack, grouped by element in the order they burst (GAME.md,
# Elements), and under them one a Condition.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FACE_SIZE: float = 56.0
const NOW_SIZE: float = 80.0
const CHIP_GAP: int = 4
const MARK_GAP: int = 2
const LIFE_HIGH: float = 6.0
const MARK_SIDE: float = 10.0

# =================================================================================================
# METHODS
# =================================================================================================

# Rebuilds the strip: whoever is acting, then everyone still to act this round.
func show_order(acting: Entity, upcoming: Array[Entity]) -> void:
	Widgets.clear(self)
	if acting != null and acting.alive():
		add_child(_chip(acting, true))
	for unit: Entity in upcoming:
		add_child(_chip(unit, false))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One entry of the turn order: a framed square portrait with that unit's Life under it, on the
# sand, larger and between the twin moons for whoever is acting, and what it carries in small
# badges below.
func _chip(unit: Entity, acting: bool) -> VBoxContainer:
	var entry: VBoxContainer = VBoxContainer.new()
	entry.add_theme_constant_override(&"separation", MARK_GAP)
	entry.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "Chip"
	chip.theme_type_variation = &"Frame"
	Widgets.set_sand(chip, acting)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.tooltip_text = unit.title()
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", CHIP_GAP)
	chip.add_child(stack)
	var wide: float = NOW_SIZE if acting else FACE_SIZE
	stack.add_child(_face(unit, wide))
	stack.add_child(_life(unit, wide))
	if acting:
		var moons: TwinMoons = TwinMoons.new()
		moons.name = "Moons"
		moons.add_child(chip)
		entry.add_child(moons)
	else:
		entry.add_child(chip)
	var stacks: MarkLine = _mark_line("Stacks", wide)
	entry.add_child(stacks)
	EntityView.mark_stacks(stacks, unit, MARK_SIDE)
	var worn: MarkLine = _mark_line("Chips", wide)
	entry.add_child(worn)
	EntityView.dot_conditions(worn, unit, MARK_SIDE)
	return entry

# The square portrait at the head of a chip, cropped to fill rather than letterboxed into the box.
func _face(unit: Entity, wide: float) -> TextureRect:
	var face: TextureRect = TextureRect.new()
	face.name = "Face"
	face.texture = unit.portrait_image()
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	face.custom_minimum_size = Vector2.ONE * wide
	face.clip_contents = true
	return face

# The Life bar under a chip's portrait, red for a Nightmare.
func _life(unit: Entity, wide: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "Health"
	bar.custom_minimum_size = Vector2(wide, LIFE_HIGH)
	bar.max_value = maxi(unit.vitals().life, 1)
	bar.value = unit.life
	bar.show_percentage = false
	bar.theme_type_variation = &"GaugeFoe" if unit.team == Entity.Team.FOE else &""
	return bar

# One of the two lines of marks under a chip, as wide as the portrait and no wider, about its
# middle. It has no height of its own, so a unit carrying nothing adds no row at all.
func _mark_line(called: String, wide: float) -> MarkLine:
	var line: MarkLine = MarkLine.new()
	line.name = called
	line.room = wide
	line.centred = true
	line.custom_minimum_size = Vector2(wide, 0.0)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.visible = false
	return line
