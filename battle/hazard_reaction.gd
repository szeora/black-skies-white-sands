class_name HazardReaction
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var one: Hazard = null
@export var two: Hazard = null

# -------------------------------------------------------------------------------------------------

@export var into: Hazard = null
@export var rounds: int = 2
@export var burst: int = 0
@export_multiline var note: String = ""

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this row covers two hazards meeting, in either order.
func pairs(standing: Hazard, comer: Hazard) -> bool:
	if standing == null or comer == null or one == null or two == null:
		return false
	return (one == standing and two == comer) or (one == comer and two == standing)

# The hazard this pairing leaves behind, carrying its source and its note.
func make_change(sky: HazardChange) -> HazardChange:
	var made: HazardChange = HazardChange.over(sky.area, into, rounds)
	made.source = sky.source
	made.note = describe()
	return made

# The damage the pairing deals to everyone standing there, if it bursts.
func add_burst(made: Outcome, area: BattleArea, battle: Battle) -> void:
	if burst <= 0 or battle == null:
		return
	for unit: Entity in battle.formation.within(area):
		made.blows.append(Hit.upon(unit, null, burst))
	pass

# The authored note, or a sentence built from the two hazards and what they become.
func describe() -> String:
	if not note.is_empty():
		return note
	var left: String = one.display_name if one != null else "Nothing"
	var right: String = two.display_name if two != null else "nothing"
	if into == null:
		return "%s and %s unmake each other" % [left, right]
	return "%s and %s become %s" % [left, right, into.display_name]
