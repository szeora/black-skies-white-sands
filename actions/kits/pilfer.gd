class_name Pilfer
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var skill: Skills.Kind = Skills.Kind.FINESSE
@export var against: Skills.Kind = Skills.Kind.PERCEPTION

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the target is a visible foe in the same area with something in their purse.
func can_rob(actor: Entity, mark: Entity) -> bool:
	if mark == null or not mark.alive() or not actor.hostile(mark) or mark.hidden():
		return false
	return actor.area != null and mark.area == actor.area and mark.purse > 0

# The conditions hiding the actor, which a botched theft would strip.
func cover(actor: Entity) -> Array[Condition]:
	var found: Array[Condition] = []
	for one: Condition in actor.worn():
		if one.hidden:
			found.append(one)
	return found

# =================================================================================================
# HOOKS
# =================================================================================================

# Every foe worth robbing standing in the actor's own area.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor) or actor.area == null:
		return found
	for other: Entity in battle.formation.within(actor.area):
		if can_rob(actor, other):
			found.append(Order.on(actor, self, other))
	return found

# Takes the purse, and risks the actor's cover on a contest they may lose.
func resolve(order: Order, _battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	elif not can_rob(actor, order.target):
		return Outcome.refused(order)
	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	made.gains.append(Reward.of_sora(order.target.purse, order.target))
	var hiding: Array[Condition] = cover(actor)
	if hiding.is_empty():
		return made
	var contests: Array[SkillCheck] = []
	contests.append(SkillCheck.contest(actor, skill, order.target, against))
	var gate: CheckGate = CheckGate.winning(contests)
	for one: Condition in hiding:
		gate.otherwise.effects.append(ConditionChange.off(actor, one))
	made.gates.append(gate)
	return made
