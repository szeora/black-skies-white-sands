class_name TurnStrip
extends HBoxContainer

# The turn order across the top of a battle: whoever is acting, gold and larger, then everyone
# still to act this round, each a boxed portrait with its Life under it and what it carries in
# small marks below — one square a stack, grouped by element in the order they burst (GAME.md,
# Elements), then one a Condition.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const CHIP_TINT: Color = Palette.PANEL
const ALLY_EDGE: Color = Palette.PARTY
const FOE_EDGE: Color = Palette.FOE
const NOW_EDGE: Color = Palette.GOLD
const FACE_SIZE: float = 56.0
const NOW_SIZE: float = 72.0
const EDGE_WIDTH: int = 2
const NOW_WIDTH: int = 4
const CHIP_GAP: int = 3
const CHIP_BAR: float = 6.0
const CHIP_MARK: float = 10.0
const BAR_BACK: Color = Color(0.2, 0.16, 0.26)
const BAR_FILL: Color = Color(0.86, 0.28, 0.30)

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

# A small rounded fill in one colour, for a chip's Life bar and its marks.
static func skin(tint: Color) -> StyleBoxFlat:
	var made: StyleBoxFlat = StyleBoxFlat.new()
	made.bg_color = tint
	made.set_corner_radius_all(2)
	return made

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One entry of the turn order: a boxed square portrait with that unit's Life under it, gold and
# larger for whoever is acting, and what it carries in small marks below the box.
func _chip(unit: Entity, acting: bool) -> VBoxContainer:
	var entry: VBoxContainer = VBoxContainer.new()
	entry.add_theme_constant_override(&"separation", CHIP_GAP)
	entry.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chip: PanelContainer = PanelContainer.new()
	var edge: StyleBoxFlat = StyleBoxFlat.new()
	edge.bg_color = CHIP_TINT
	edge.set_border_width_all(NOW_WIDTH if acting else EDGE_WIDTH)
	edge.border_color = NOW_EDGE if acting else (ALLY_EDGE if unit.team == Entity.Team.ALLY
			else FOE_EDGE)
	edge.set_content_margin_all(4.0)
	edge.set_corner_radius_all(4)
	chip.add_theme_stylebox_override(&"panel", edge)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.tooltip_text = unit.title()
	var stack: VBoxContainer = VBoxContainer.new()
	stack.add_theme_constant_override(&"separation", CHIP_GAP)
	chip.add_child(stack)
	var wide: float = NOW_SIZE if acting else FACE_SIZE
	stack.add_child(_face(unit, wide))
	stack.add_child(_life(unit, wide))
	entry.add_child(chip)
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

# The Life bar under a chip's portrait.
func _life(unit: Entity, wide: float) -> ProgressBar:
	var bar: ProgressBar = ProgressBar.new()
	bar.name = "Health"
	bar.custom_minimum_size = Vector2(wide, CHIP_BAR)
	bar.max_value = maxi(unit.vitals().life, 1)
	bar.value = unit.life
	bar.show_percentage = false
	bar.add_theme_stylebox_override(&"background", TurnStrip.skin(BAR_BACK))
	bar.add_theme_stylebox_override(&"fill", TurnStrip.skin(BAR_FILL))
	return bar

# The marks under a chip: one small tinted square for every stack of every element, then one for
# every Condition. No minimum height, so a unit carrying nothing adds no row at all.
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
			row.add_child(_mark(kind.tint, "%s %d: %s" % [tr(kind.display_name),
					unit.stacks[key], tr(kind.blurb)]))
	for one: Condition in unit.worn():
		var level: int = unit.level_of(one)
		var named: String = tr(one.display_name) if level <= 0 \
				else "%s %d" % [tr(one.display_name), level]
		row.add_child(_mark(one.tint, "%s: %s" % [named, tr(one.blurb)]))
	return row

# One small tinted square under a chip, with its meaning on hover.
func _mark(tint: Color, meaning: String) -> PanelContainer:
	var mark: PanelContainer = PanelContainer.new()
	mark.custom_minimum_size = Vector2.ONE * CHIP_MARK
	mark.tooltip_text = meaning
	mark.add_theme_stylebox_override(&"panel", TurnStrip.skin(tint))
	return mark
