class_name Palm
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var condition: Condition = null
@export var resist: Skills.Kind = Skills.Kind.ENDURANCE
@export var mind: Attributes.Kind = Attributes.Kind.PSYCHE
@export var toll: int = 1

# =================================================================================================
# METHODS
# =================================================================================================

# Everyone hostile standing in that area.
func caught(actor: Entity, there: BattleArea, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	for one: Entity in battle.formation.within(there):
		if actor.hostile(one):
			found.append(one)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# The push threatens no damage on its own.
func power() -> int:
	return 1

# Every adjacent area with a foe in it.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or actor.area == null:
		return found
	for there: BattleArea in actor.area.near():
		if not caught(actor, there, battle).is_empty():
			found.append(Order.at(actor, self, there))
	return found

# Shoves everyone there back to their own rear, and holds those who fail to resist.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if order.target != null or actor.area == null or not actor.area.adjacent(order.area):
		return Outcome.refused(order)
	elif not order.free and not affordable(actor):
		return Outcome.refused(order)
	var struck: Array[Entity] = caught(actor, order.area, battle)
	if struck.is_empty():
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var hurdle: int = SkillCheck.difficulty_of(actor, mind)
	for one: Entity in struck:
		var home: BattleArea = battle.formation.home(one.team, BattleArea.Row.REAR)
		if home != null and home != one.area and battle.formation.has_room(home, one):
			made.steps.append(Step.shove(one, home))
		var gate: CheckGate = CheckGate.unless(SkillCheck.test(one, resist, hurdle))
		gate.then.effects.append(ConditionChange.upon(one, condition))
		gate.then.flows.append(PoolChange.restore(actor, Vitals.Pool.ESSENCE, toll))
		made.gates.append(gate)
	return made
