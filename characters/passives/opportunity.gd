class_name Opportunity
extends Passive

# =================================================================================================
# METHODS
# =================================================================================================

# Whether any ally of the mover stands at the spot they are leaving, or beside it.
func watching(bearer: Entity, from: BattleArea, battle: Battle) -> bool:
	for one: Entity in battle.units():
		if one.hostile(bearer) or one.area == null:
			continue
		elif one.area == from or one.area.adjacent(from):
			return true
	return false

# =================================================================================================
# HOOKS
# =================================================================================================

# A free strike at whoever walks out of reach under their own power, from beside the area they
# leave; from inside it, Engagement already gives every unit that strike (Positioning).
func on_move_seen(bearer: Entity, step: Step, battle: Battle) -> Outcome:
	if step.forced or step.unit == bearer or not bearer.alive() or not bearer.hostile(step.unit):
		return null
	elif not step.unit.alive() or step.from == null or step.from == bearer.area:
		return null
	var lance: OffensiveAction = bearer.primary() as OffensiveAction
	if lance == null or not watching(bearer, step.from, battle):
		return null
	elif not battle.formation.reaches(bearer, bearer.reach_of(lance), step.from):
		return null
	var made: Outcome = Outcome.natural()
	made.blows.append(lance.blow_on(bearer, step.unit))
	return made
