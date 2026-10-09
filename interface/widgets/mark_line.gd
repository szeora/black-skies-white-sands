class_name MarkLine
extends Container

# One line of the small marks a unit carries (its element stacks, or its Conditions), kept inside
# the room it is given, so whatever holds it — a party card, an enemy's plate, a step of the turn
# order — keeps its size however much the unit carries. It lays its children out in a row and
# never asks for more width than `room`; whoever fills it sets the marks at a size that fits
# (EntityView), and any that still do not fit it hides, saying how many with a "+N" at the
# line's end and their meanings on its own tooltip.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TALLY_STYLE: StringName = &"Tally"
const TALLY_SMALLEST: int = 10

# -------------------------------------------------------------------------------------------------

@export var room: float = 0.0
@export var gap: int = 2
@export var centred: bool = false

var spilled: int = 0

var _tally_from: float = 0.0

# =================================================================================================
# METHODS
# =================================================================================================

# How wide the line would be with every mark shown.
func natural_wide() -> float:
	var marks: Array[Control] = _marks()
	var wide: float = float(maxi(marks.size() - 1, 0) * gap)
	for mark: Control in marks:
		wide += mark.get_combined_minimum_size().x
	return wide

# Whether every mark fits the room the line may ask for.
func fits() -> bool:
	return room <= 0.0 or natural_wide() <= room

# =================================================================================================
# HOOKS
# =================================================================================================

# As high as its tallest mark, and no wider than its room: nothing, when it has none of its own.
func _get_minimum_size() -> Vector2:
	var high: float = 0.0
	for mark: Control in _marks():
		high = maxf(high, mark.get_combined_minimum_size().y)
	return Vector2(minf(natural_wide(), room) if room > 0.0 else 0.0, high)

# Lays the marks out again whenever the line or what it holds changes, and redraws its tally in
# the new ink when the ground under it turns over.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay()
	elif what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	pass

# Draws how many marks the line had no room for, after the last one shown.
func _draw() -> void:
	if spilled <= 0:
		return
	var face: Font = get_theme_font(&"font", TALLY_STYLE)
	var points: int = _tally_points()
	var baseline: float = (size.y + face.get_ascent(points) - face.get_descent(points)) * 0.5
	draw_string(face, Vector2(_tally_from, baseline), _tally_words(spilled),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, points, get_theme_color(&"font_color", TALLY_STYLE))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Every mark on the line, shown or hidden.
func _marks() -> Array[Control]:
	var found: Array[Control] = []
	for child: Node in get_children():
		var mark: Control = child as Control
		if mark != null and not mark.is_queued_for_deletion():
			found.append(mark)
	return found

# Places as many marks as the line's width holds, from its start or about its middle, hides the
# rest and keeps their meanings for its own tooltip.
func _lay() -> void:
	var marks: Array[Control] = _marks()
	var shown: int = _count_fitting(marks)
	var used: float = float(maxi(shown - 1, 0) * gap)
	for index: int in range(shown):
		used += marks[index].get_combined_minimum_size().x
	spilled = marks.size() - shown
	if spilled > 0:
		used += float(gap) + _tally_wide(spilled)
	var along: float = maxf((size.x - used) * 0.5, 0.0) if centred else 0.0
	var unseen: PackedStringArray = []
	for index: int in range(marks.size()):
		var mark: Control = marks[index]
		var wants: Vector2 = mark.get_combined_minimum_size()
		if mark.visible != (index < shown):
			mark.visible = index < shown
		if index >= shown:
			if not mark.tooltip_text.is_empty():
				unseen.append(mark.tooltip_text)
			continue
		fit_child_in_rect(mark, Rect2(Vector2(along, (size.y - wants.y) * 0.5), wants))
		along += wants.x + float(gap)
	_tally_from = along
	tooltip_text = "\n".join(unseen)
	queue_redraw()
	pass

# How many marks, from the first, the line's width holds: all of them, or as many as leave room
# for the tally of the rest.
func _count_fitting(marks: Array[Control]) -> int:
	var whole: float = float(maxi(marks.size() - 1, 0) * gap)
	for mark: Control in marks:
		whole += mark.get_combined_minimum_size().x
	if whole <= size.x + 0.5:
		return marks.size()
	var shown: int = 0
	var along: float = 0.0
	for index: int in range(marks.size()):
		var next: float = along + marks[index].get_combined_minimum_size().x + float(gap)
		if next + _tally_wide(marks.size() - index - 1) > size.x + 0.5:
			break
		along = next
		shown += 1
	return shown

# The tally's words for a count of hidden marks.
func _tally_words(count: int) -> String:
	return "+%d" % count

# How wide the tally of a count of hidden marks is drawn.
func _tally_wide(count: int) -> float:
	if count <= 0:
		return 0.0
	return get_theme_font(&"font", TALLY_STYLE).get_string_size(_tally_words(count),
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, _tally_points()).x

# The size the tally is written at: the theme's, or smaller on a line of small marks.
func _tally_points() -> int:
	return clampi(roundi(size.y), TALLY_SMALLEST, get_theme_font_size(&"font_size", TALLY_STYLE))
