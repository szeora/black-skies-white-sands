class_name ElementReactions
extends Resource

# The one authored table of how elements meet (GAME.md, Elements): a row per pairing, so a new
# pairing is a row and never code. brew() is pure: it reads a unit's stacks and says what a dose
# would leave behind, which is what the preview, the planner and the runner all act on.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const TABLE: String = "res://battle/elements/reactions.tres"

# -------------------------------------------------------------------------------------------------

@export var rows: Array[ElementReaction] = []

# -------------------------------------------------------------------------------------------------

static var _table: ElementReactions = null

# =================================================================================================
# METHODS
# =================================================================================================

# The authored table, loaded once.
static func table() -> ElementReactions:
	if _table == null:
		_table = load(TABLE) as ElementReactions
	return _table

# What a dose of an element does to a unit carrying `standing`: first doubled by anything that
# doubles it, then cancelled one for one against its opposite, then bursting against whatever it
# bursts with (the burst scaled by both stacks and taking the standing ones), and what is left
# of it added.
func brew(standing: Dictionary[StringName, int], applied: StringName, amount: int) -> ElementBrew:
	var made: ElementBrew = ElementBrew.new()
	var left: int = amount
	for row: ElementReaction in rows:
		if row.kind == ElementReaction.Kind.DOUBLE and row.one == applied \
				and standing.get(row.two, 0) > 0:
			left *= row.factor
			made.notes.append(row.display_name)
	for row: ElementReaction in rows:
		var other: StringName = row.partner(applied)
		if row.kind != ElementReaction.Kind.NULLIFY or other.is_empty():
			continue
		var cancel: int = mini(left, standing.get(other, 0))
		if cancel <= 0:
			continue
		made.changes[other] = made.changes.get(other, 0) - cancel
		left -= cancel
		made.notes.append(row.display_name)
	for row: ElementReaction in rows:
		var other: StringName = row.partner(applied)
		if row.kind != ElementReaction.Kind.BURST or other.is_empty():
			continue
		var there: int = standing.get(other, 0) + made.changes.get(other, 0)
		if there <= 0 or left <= 0:
			continue
		made.burst += row.factor * (there + left)
		made.changes[other] = made.changes.get(other, 0) - there
		made.notes.append(row.display_name)
	if left > 0:
		made.changes[applied] = made.changes.get(applied, 0) + left
	return made
