class_name Divergence
extends OffensiveAction

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var rays: int = 2
@export var focus: Attributes.Kind = Attributes.Kind.INTELLECT

# =================================================================================================
# METHODS
# =================================================================================================

# The hostile, visible units in that area, ordered so the front rank is struck first.
func aims(actor: Entity, there: BattleArea, battle: Battle) -> Array[Entity]:
	var found: Array[Entity] = []
	if there == null or not battle.formation.reaches(actor, reach, there):
		return found
	for one: Entity in battle.formation.within(there):
		if one.alive() and actor.hostile(one) and not one.hidden():
			found.append(one)
	found.sort_custom(func(a: Entity, b: Entity) -> bool: return a.rank < b.rank)
	return found

# One ray's blow: the spell's harm plus the caster's focus, against guard and hazard ward.
func ray_on(actor: Entity, mark: Entity) -> Hit:
	var soak: int = mark.guard()
	if mark.area.hazard != null:
		soak += mark.area.hazard.ward
	var hit: int = harm + actor.score(focus) + mark.vulnerable()
	var made: Hit = Hit.upon(mark, actor, hit, soak)
	made.deed = self
	made.chance = 1.0 if actor.sure_crit(self) else crit + mark.exposed()
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# The harm of every ray together, for the AI to weigh.
func power() -> int:
	return harm * rays

# One option per element, since the rays can be imbued.
func choices(_actor: Entity) -> Array[StringName]:
	return Element.KEYS.duplicate()

# Every reachable area with a hostile in it.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	for there: BattleArea in battle.formation.areas():
		if not aims(actor, there, battle).is_empty():
			found.append(Order.at(actor, self, there))
	return found

# Fires its rays down the rank, one dodge per target, then imbues them with the chosen element.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)
	var element: Element = Element.of(order.option)
	if order.target != null or (not order.option.is_empty() and element == null):
		return Outcome.refused(order)
	var marks: Array[Entity] = aims(actor, order.area, battle)
	if marks.is_empty():
		return Outcome.refused(order)

	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	var dodged: Array[Entity] = []
	var struck: Array[Entity] = []
	for index: int in range(rays):
		var mark: Entity = marks[mini(index, marks.size() - 1)]
		var ray: Hit = ray_on(actor, mark)
		var foresaw: Condition = mark.dodger(self)
		if foresaw != null and not dodged.has(mark):
			dodged.append(mark)
			ray.miss()
			made.effects.append(ConditionChange.off(mark, foresaw))
		elif not struck.has(mark):
			struck.append(mark)
		made.blows.append(ray)
	for one: Entity in struck:
		for rule: Rule in actor.rules():
			var extra: CheckGate = rule.rider(actor, one, self)
			if extra != null:
				made.gates.append(extra)
	for worn: Condition in actor.fleeting():
		made.effects.append(ConditionChange.off(actor, worn))
	if element != null:
		element.add_element(actor, made, battle)
	return made
