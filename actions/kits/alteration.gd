class_name Alteration
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var condition: Condition = null
@export var resist: Skills.Kind = Skills.Kind.ENDURANCE
@export var mind: Attributes.Kind = Attributes.Kind.INTELLECT

# =================================================================================================
# HOOKS
# =================================================================================================

# Alteration threatens no damage, but counts for something to the AI.
func power() -> int:
	return 1

# Every reachable foe not already wearing the condition.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or condition == null:
		return found
	for one: Entity in battle.units():
		if actor.hostile(one) and not one.hidden() and not one.wears(condition) \
				and battle.formation.reaches(actor, reach, one.area):
			found.append(Order.on(actor, self, one))
	return found

# Lays the condition on the target unless they resist it.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	var mark: Entity = order.target
	if mark == null or condition == null or not actor.hostile(mark) or mark.wears(condition):
		return Outcome.refused(order)
	elif not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif not battle.formation.reaches(actor, reach, mark.area):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var gate: CheckGate = CheckGate.unless(SkillCheck.test(mark, resist,
			SkillCheck.difficulty_of(actor, mind)))
	gate.then.effects.append(ConditionChange.upon(mark, condition))
	made.gates.append(gate)
	return made
