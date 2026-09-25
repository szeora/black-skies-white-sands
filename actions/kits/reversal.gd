class_name Reversal
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var condition: Condition = null
@export var skill: Skills.Kind = Skills.Kind.VOLITION
@export var against: Skills.Kind = Skills.Kind.LOGIC
@export var toll: int = 3

# =================================================================================================
# HOOKS
# =================================================================================================

# Reversal threatens no damage, but counts for something to the AI.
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

# A contest of minds: the condition on a win, essence drained from both on a loss.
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
	var gate: CheckGate = CheckGate.winning([SkillCheck.contest(actor, skill, mark,
			against)] as Array[SkillCheck])
	gate.then.effects.append(ConditionChange.upon(mark, condition))
	gate.otherwise.flows.append(PoolChange.drain(actor, Vitals.Pool.ESSENCE, toll))
	gate.otherwise.flows.append(PoolChange.drain(mark, Vitals.Pool.ESSENCE, toll))
	made.gates.append(gate)
	return made
