class_name TurnStrip
extends HBoxContainer

# The turn order across the top of a battle: whoever is acting first, larger and turned over onto
# the sand, then everyone still to act this round. Each is a framed portrait with its Life under
# it and a stripe for its side (moonlight for the party, ink edged in moonlight for a Nightmare,
# as the two sides are white and black), and what it
# carries in small badges below: one a stack, grouped by element in the order they burst
# (GAME.md, Elements), then one a Condition.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const FACE_SIZE: float = 56.0
const NOW_SIZE: float = 80.0
const CHIP_GAP: int = 4
const LIFE_HIGH: float = 6.0
const SIDE_HIGH: float = 6.0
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
# sand and larger for whoever is acting, its side's stripe under the frame and what it carries in
# small badges below.
func _chip(unit: Entity, acting: bool) -> VBoxContainer:
	var entry: VBoxContainer = VBoxContainer.new()
	entry.add_theme_constant_override(&"separation", CHIP_GAP)
	entry.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip: PanelContainer = PanelContainer.new()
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
	entry.add_child(chip)
	entry.add_child(_side(unit))
	entry.add_child(_marks(unit, wide))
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

# The stripe of a unit's side under its frame: white for the party, black for a Nightmare.
func _side(unit: Entity) -> Panel:
	var stripe: Panel = Panel.new()
	stripe.name = "Side"
	stripe.theme_type_variation = &"SideAlly" if unit.team == Entity.Team.ALLY else &"SideFoe"
	stripe.custom_minimum_size = Vector2(0.0, SIDE_HIGH)
	stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return stripe

# The marks under a chip: one small badge for every stack of every element, then one for every
# Condition. No minimum height, so a unit carrying nothing adds no row at all.
func _marks(unit: Entity, wide: float) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Marks"
	row.custom_minimum_size = Vector2(wide, 0.0)
	row.add_theme_constant_override(&"separation", 2)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for key: StringName in unit.stacks:
		var kind: Element = Element.of(key)
		for index: int in range(unit.stacks[key]):
			row.add_child(Badge.of(kind.tint, MARK_SIDE, "", kind.icon, "%s %d: %s" % [
					tr(kind.display_name), unit.stacks[key], tr(kind.blurb)]))
	for one: Condition in unit.worn():
		var level: int = unit.level_of(one)
		var named: String = tr(one.display_name) if level <= 0 \
				else "%s %d" % [tr(one.display_name), level]
		row.add_child(Badge.of(one.tint, MARK_SIDE, "", one.icon, "%s: %s" % [named,
				tr(one.blurb)]))
	return row
