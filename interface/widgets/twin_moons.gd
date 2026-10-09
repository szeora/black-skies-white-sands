class_name TwinMoons
extends Container

# The twin moons with whoever is chosen standing between them, the way a figure stands between
# the two of the night's chart (SkyChart): the sky's two crescents, lit limbs facing, a share of
# the height of what they hold (`share`) and one either side of its middle. It marks whoever acts
# in a fight's turn order. Its ink is the theme's (`TwinMoons.fill`, SkinMaker), so it turns over
# with its ground. Asked to (`glow`), the two glow: a soft light round each that swells and
# sinks, slowly, which is what the game shows while it loads (steady while the interface is held
# still).

# =================================================================================================
# ELEMENTS
# =================================================================================================

const ARC_STEPS: int = 24
const GLOW_REACH: float = 0.5
const GLOW_STEPS: int = 6
const GLOW_LEAST: float = 0.35
const GLOW_BEAT: float = 1.75

# -------------------------------------------------------------------------------------------------

@export var gap: float = 6.0
@export var share: float = 0.5
@export var glow: float = 0.0

var _beat: float = 0.0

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

# Lets the glow swell and sink while the moons are shown glowing.
func _process(delta: float) -> void:
	if glow <= 0.0 or Widgets.still or not is_visible_in_tree():
		return
	_beat = fmod(_beat + delta / GLOW_BEAT, 1.0)
	queue_redraw()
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

# Draws the two crescents, one at either edge, lit limbs facing what stands between them, each
# over its glow when they glow.
func _draw() -> void:
	var fill: Color = get_theme_color(&"fill", &"TwinMoons")
	var around: float = round_of(size.y * share)
	var wide: float = wide_of(size.y * share)
	for way: float in [-1.0, 1.0]:
		var middle: Vector2 = Vector2(wide - around if way < 0.0 else size.x - wide + around,
				size.y * 0.5)
		var outline: PackedVector2Array = Widgets.crescent_points(middle, around, way, ARC_STEPS)
		if glow > 0.0:
			_draw_glow(outline, fill, around)
		draw_colored_polygon(outline, fill)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Draws the light round a crescent: its lit limb, from tip to tip, stroked wider and wider in a
# thin ink, each wider stroke stopping a little shorter of the tips, which adds up to the glow's
# strength at the limb and fades out to nothing round it and toward its tips, the whole swelling
# and sinking on a slow beat. (The whole outline stroked wide grows spikes at its tips.)
func _draw_glow(outline: PackedVector2Array, fill: Color, around: float) -> void:
	var swell: float = 1.0 if Widgets.still else lerpf(GLOW_LEAST, 1.0,
			0.5 - 0.5 * cos(_beat * TAU))
	var thin: Color = Color(fill, 1.0 - pow(1.0 - clampf(glow * swell, 0.0, 0.95),
			1.0 / float(GLOW_STEPS)))
	for step: int in range(GLOW_STEPS, 0, -1):
		draw_polyline(outline.slice(step - 1, ARC_STEPS + 2 - step), thin,
				around * GLOW_REACH * 2.0 * float(step) / float(GLOW_STEPS), true)
	pass

# The room what it holds asks for: the largest of its children.
func _held_size() -> Vector2:
	var held: Vector2 = Vector2.ZERO
	for child: Node in get_children():
		var part: Control = child as Control
		if part != null and part.visible:
			held = held.max(part.get_combined_minimum_size())
	return held
