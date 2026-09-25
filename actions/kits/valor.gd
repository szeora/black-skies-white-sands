class_name Valor
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var cover: int = 5

# =================================================================================================
# METHODS
# =================================================================================================

# The ally about to be hit that the reactor could step in front of, or null.
func shielded(reactor: Entity, pending: Outcome, _battle: Battle) -> Entity:
	if pending == null or pending.order == null or pending.order.target == null:
		return null
	var mark: Entity = pending.order.target
	if mark == reactor or reactor.hostile(mark) or not mark.alive():
		return null
	elif not reactor.hostile(pending.order.actor):
		return null
	elif reactor.area != mark.area and not reactor.area.adjacent(mark.area):
		return null
	for blow: Hit in pending.blows:
		if blow.target == mark and not blow.missed and blow.amount > 0:
			return mark
	return null

# =================================================================================================
# HOOKS
# =================================================================================================

# Never offered on a turn; this only ever answers someone else's blow.
func targets(_actor: Entity, _battle: Battle) -> Array[Order]:
	return []

# Interrupts when there is an ally in reach about to take a real hit.
func answers(reactor: Entity, pending: Outcome, battle: Battle) -> bool:
	return shielded(reactor, pending, battle) != null

# Takes the blows meant for the ally, behind the reactor's own guard and this action's cover.
func respond(reactor: Entity, pending: Outcome, battle: Battle) -> Outcome:
	var mark: Entity = shielded(reactor, pending, battle)
	if mark == null:
		return pending
	var made: Outcome = Outcome.granted(pending.order, pending.cost)
	made.steps = pending.steps.duplicate()
	made.flows = pending.flows.duplicate()
	made.effects = pending.effects.duplicate()
	made.weathers = pending.weathers.duplicate()
	made.gates = pending.gates.duplicate()
	made.gains = pending.gains.duplicate()
	made.echoes = pending.echoes.duplicate()
	for blow: Hit in pending.blows:
		if blow.target != mark:
			made.blows.append(blow)
			continue
		var taken: Hit = Hit.upon(reactor, blow.source, blow.raw, reactor.guard() + cover)
		taken.deed = blow.deed
		taken.chance = blow.chance
		made.blows.append(taken)
	for one: Rule in reactor.rules():
		var sworn: Outcome = one.on_protect(reactor, mark, battle)
		if sworn == null:
			continue
		made.flows.append_array(sworn.flows)
		made.effects.append_array(sworn.effects)
	return made
