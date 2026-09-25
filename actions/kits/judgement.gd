class_name Judgement
extends Action

# =================================================================================================
# METHODS
# =================================================================================================

# The actor's weapon, which is what this eventually strikes with.
func lance(actor: Entity) -> OffensiveAction:
	return actor.primary() as OffensiveAction

# Whether the actor's weapon still reaches that area.
func within(actor: Entity, there: BattleArea, battle: Battle) -> bool:
	var blade: OffensiveAction = lance(actor)
	if blade == null or there == null:
		return false
	return battle.formation.reaches(actor, actor.reach_of(blade), there)

# The hostile, visible units standing in that area.
func doomed(actor: Entity, there: BattleArea, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	for one: Entity in battle.formation.within(there):
		if actor.hostile(one) and not one.hidden():
			found.append(one)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# The strike lands next turn, so this threatens nothing now.
func power() -> int:
	return 1

# Every area the actor's weapon reaches with a foe in it.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	for there: BattleArea in battle.formation.areas():
		if within(actor, there, battle) and not doomed(actor, there, battle).is_empty():
			found.append(Order.at(actor, self, there))
	return found

# Marks the area and queues the strike for next turn.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != null or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	elif not within(actor, order.area, battle):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.echoes.append(DelayedAction.of(actor, self, order.area))
	return made

# Next turn's strike: the weapon's blow plus the actor's essence, on everyone still standing there.
func echo(actor: Entity, call: DelayedAction, battle: Battle) -> Outcome:
	var blade: OffensiveAction = lance(actor)
	if blade == null or not within(actor, call.area, battle):
		return null
	var made: Outcome = Outcome.natural()
	for one: Entity in doomed(actor, call.area, battle):
		var full: Hit = blade.blow_on(actor, one)
		var hit: Hit = Hit.upon(one, actor, full.raw + actor.essence, full.guard)
		hit.deed = blade
		hit.chance = full.chance
		made.blows.append(hit)
	return made
