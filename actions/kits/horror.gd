class_name Horror
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var resist: Skills.Kind = Skills.Kind.VOLITION
@export var mind: Attributes.Kind = Attributes.Kind.INTELLECT
@export var dread: int = 8
@export var qualm: int = 4

# =================================================================================================
# HOOKS
# =================================================================================================

# The dread it threatens, for the AI to weigh.
func power() -> int:
	return dread

# Aimed at the actor, and offered only while a foe stands anywhere on the field.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	for one: Entity in battle.units():
		if actor.hostile(one):
			found.append(Order.on(actor, self, actor))
			break
	return found

# Tests every foe's nerve: dread and a drain on a failure, a qualm on a success.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != actor or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var hurdle: int = SkillCheck.difficulty_of(actor, mind)
	for one: Entity in battle.units():
		if not actor.hostile(one):
			continue
		var gate: CheckGate = CheckGate.unless(SkillCheck.test(one, resist, hurdle))
		gate.then.blows.append(Hit.upon(one, actor, dread, one.guard()))
		gate.then.flows.append(PoolChange.drain(one, Vitals.Pool.ESSENCE, qualm))
		gate.otherwise.blows.append(Hit.upon(one, actor, qualm, one.guard()))
		made.gates.append(gate)
	return made if not made.gates.is_empty() else Outcome.refused(order)
