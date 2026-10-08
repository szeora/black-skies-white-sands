class_name TwinMoons
extends Container

# The twin moons with whoever is chosen standing between them, the way a figure stands between
# the two of the night's chart (SkyChart): the sky's two crescents, lit limbs facing, a share of
# the height of what they hold (`share`) and one either side of its middle. It marks whoever acts
# in a fight's turn order. Its ink is the theme's (`TwinMoons.fill`, SkinMaker), so it turns over
# with its ground.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ARC_STEPS: int = 24

# -------------------------------------------------------------------------------------------------

@export var gap: float = 6.0
@export var share: float = 0.5

# =================================================================================================
# METHODS
# =================================================================================================

# The radius of the disc a crescent so high is cut from: its limb runs over the top of the disc
# and under its foot before the horns turn in.
static func round_of(high: float) -> float:
	return high * 0.5

# How wide a crescent so high is, from its lit limb out to its tips.
static func wide_of(high: float) -> float:
	return round_of(high) * (1.0 + Widgets.crescent_tip().x)

# =================================================================================================
# HOOKS
# =================================================================================================

# Lets the pointer through to what stands between the moons.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass

# What it holds, with a crescent and a gap either side of it.
func _get_minimum_size() -> Vector2:
	var held: Vector2 = _held_size()
	return Vector2(held.x + (wide_of(held.y * share) + gap) * 2.0, held.y)

# Sets what it holds between the moons whenever it is laid out, and redraws them in the new ink
# when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var aside: float = wide_of(size.y * share) + gap
		for child: Node in get_children():
			var part: Control = child as Control
			if part != null and part.visible:
				fit_child_in_rect(part, Rect2(aside, 0.0, size.x - aside * 2.0, size.y))
		queue_redraw()
	elif what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws the two crescents, one at either edge, lit limbs facing what stands between them.
func _draw() -> void:
	var fill: Color = get_theme_color(&"fill", &"TwinMoons")
	var around: float = round_of(size.y * share)
	var wide: float = wide_of(size.y * share)
	draw_colored_polygon(Widgets.crescent_points(Vector2(wide - around, size.y * 0.5), around,
			-1.0, ARC_STEPS), fill)
	draw_colored_polygon(Widgets.crescent_points(Vector2(size.x - wide + around, size.y * 0.5),
			around, 1.0, ARC_STEPS), fill)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The room what it holds asks for: the largest of its children.
func _held_size() -> Vector2:
	var held: Vector2 = Vector2.ZERO
	for child: Node in get_children():
		var part: Control = child as Control
		if part != null and part.visible:
			held = held.max(part.get_combined_minimum_size())
	return held
