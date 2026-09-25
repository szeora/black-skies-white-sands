class_name Convergence
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var will: Skills.Kind = Skills.Kind.VOLITION
@export var wit: Skills.Kind = Skills.Kind.LOGIC

# =================================================================================================
# HOOKS
# =================================================================================================

# Interrupts a hostile spell being cast, so long as both casters still stand.
func answers(reactor: Entity, pending: Outcome, _battle: Battle) -> bool:
	if reactor == null or pending == null or not pending.valid or pending.order == null:
		return false
	var caster: Entity = pending.order.actor
	if caster == null or pending.order.action == null or not pending.order.action.spell:
		return false
	return reactor.alive() and caster.alive() and reactor.hostile(caster)

# Puts the whole spell behind a contest of wills: it happens only if the caster wins.
func respond(reactor: Entity, pending: Outcome, battle: Battle) -> Outcome:
	if not answers(reactor, pending, battle):
		return pending
	var made: Outcome = Outcome.granted(pending.order, pending.cost)
	var duel: SkillCheck = SkillCheck.contest(pending.order.actor, will, reactor, wit)
	var gate: CheckGate = CheckGate.winning([duel] as Array[SkillCheck])
	gate.then.steps.append_array(pending.steps)
	gate.then.blows.append_array(pending.blows)
	gate.then.flows.append_array(pending.flows)
	gate.then.effects.append_array(pending.effects)
	gate.then.weathers.append_array(pending.weathers)
	gate.then.gates.append_array(pending.gates)
	gate.then.gains.append_array(pending.gains)
	gate.then.echoes.append_array(pending.echoes)
	made.gates.append(gate)
	return made
