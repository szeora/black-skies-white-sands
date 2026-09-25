class_name Roar
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var resist: Skills.Kind = Skills.Kind.INSTINCT
@export var might: Attributes.Kind = Attributes.Kind.STRENGTH

# =================================================================================================
# METHODS
# =================================================================================================

# Where each foe would be driven, counting those already sent somewhere so nowhere overfills.
func drives(actor: Entity, battle: Battle) -> Dictionary[Entity, BattleArea]:
	var found: Dictionary[Entity, BattleArea] = {}
	var taken: Dictionary[BattleArea, int] = {}
	if actor.area == null:
		return found
	for one: Entity in battle.units():
		if not actor.hostile(one):
			continue
		var there: BattleArea = battle.formation.away(one, actor.area, taken)
		if there == null:
			continue
		found[one] = there
		taken[there] = taken.get(there, 0) + 1
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Aimed at the actor, and only while there is somewhere to drive a foe.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if affordable(actor) and not drives(actor, battle).is_empty():
		found.append(Order.on(actor, self, actor))
	return found

# Drives back every foe whose nerve fails them.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != actor or (not order.free and not affordable(actor)):
		return Outcome.refused(order)
	var driven: Dictionary[Entity, BattleArea] = drives(actor, battle)
	if driven.is_empty():
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var hurdle: int = SkillCheck.difficulty_of(actor, might)
	for one: Entity in driven:
		var gate: CheckGate = CheckGate.unless(SkillCheck.test(one, resist, hurdle))
		gate.then.steps.append(Step.shove(one, driven[one]))
		made.gates.append(gate)
	return made
