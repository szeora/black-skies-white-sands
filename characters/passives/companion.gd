class_name Companion
extends Passive

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var marked: Condition = null
@export var bite: int = 2

# =================================================================================================
# METHODS
# =================================================================================================

# Who the companion goes for: a marked foe first, then the nearest, then the weakest.
func quarry(bearer: Entity, battle: Battle) -> Entity:
	var found: Entity = null
	for one: Entity in battle.units():
		if not bearer.hostile(one) or one.hidden():
			continue
		elif marked != null and one.wears(marked):
			if found == null or not found.wears(marked) or one.life < found.life:
				found = one
			continue
		elif found != null and marked != null and found.wears(marked):
			continue
		elif found == null or _hops(bearer, one) < _hops(bearer, found):
			found = one
		elif _hops(bearer, one) == _hops(bearer, found) and one.life < found.life:
			found = one
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# The companion's bite each turn, scaled by the bearer's Psyche.
func on_turn_start(bearer: Entity, battle: Battle) -> Outcome:
	var mark: Entity = quarry(bearer, battle)
	if mark == null:
		return null
	var made: Outcome = Outcome.natural()
	made.blows.append(Hit.upon(mark, bearer, bite * bearer.score(Attributes.Kind.PSYCHE),
			mark.guard()))
	return made

# =================================================================================================
# OPERATIONS
# =================================================================================================

# How many areas away a target stands, walked breadth-first.
func _hops(bearer: Entity, mark: Entity) -> int:
	if bearer.area == null or mark.area == null:
		return 99
	var seen: Dictionary[BattleArea, int] = {bearer.area: 0}
	var edge: Array[BattleArea] = [bearer.area]
	while not edge.is_empty():
		var here: BattleArea = edge.pop_front()
		if here == mark.area:
			return seen[here]
		for next: BattleArea in here.near():
			if not seen.has(next):
				seen[next] = seen[here] + 1
				edge.append(next)
	return 99
