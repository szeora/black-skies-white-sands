class_name Impetus
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

const REACH: int = 4
const SHARES: Array[float] = [0.5, 0.75, 1.0, 1.25]

# =================================================================================================
# METHODS
# =================================================================================================

# The shortest run of areas from the actor to a target area, or nothing if it is too far.
func charge(actor: Entity, there: BattleArea) -> Array[BattleArea]:
	var trail: Dictionary[BattleArea, BattleArea] = {actor.area: null}
	var edge: Array[BattleArea] = [actor.area]
	while not edge.is_empty():
		var here: BattleArea = edge.pop_front()
		for next: BattleArea in here.near():
			if trail.has(next):
				continue
			trail[next] = here
			edge.append(next)
	var path: Array[BattleArea] = []
	var step: BattleArea = there
	while step != null and step != actor.area:
		path.push_front(step)
		step = trail.get(step, null)
	return path if path.size() <= REACH and trail.has(there) else []

# The weakest hostile standing in an area, which is who a charge runs through.
func quarry(actor: Entity, there: BattleArea, battle: Battle) -> Entity:
	var found: Entity = null
	for one: Entity in battle.formation.within(there):
		if actor.hostile(one) and not one.hidden() and (found == null or one.life < found.life):
			found = one
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# A charge threatens little on its own; the weapon behind it carries the harm.
func power() -> int:
	return 1

# Every area reachable by a charge that runs through at least one foe.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or actor.area == null:
		return found
	for there: BattleArea in battle.formation.areas():
		var path: Array[BattleArea] = charge(actor, there)
		if path.is_empty():
			continue
		for step: BattleArea in path:
			if quarry(actor, step, battle) != null:
				found.append(Order.at(actor, self, there))
				break
	return found

# Runs the actor's weapon through everyone on the path, hitting harder the further it goes.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != null or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	var path: Array[BattleArea] = charge(actor, order.area)
	if path.is_empty():
		return Outcome.refused(order)
	var lance: OffensiveAction = actor.primary() as OffensiveAction
	if lance == null:
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	for index: int in range(path.size()):
		var mark: Entity = quarry(actor, path[index], battle)
		if mark == null:
			continue
		var full: Hit = lance.blow_on(actor, mark)
		var hit: Hit = Hit.upon(mark, actor, roundi(float(full.raw) * SHARES[index]), full.guard)
		hit.deed = lance
		hit.chance = full.chance
		made.blows.append(hit)
	return made if not made.barren() else Outcome.refused(order)
