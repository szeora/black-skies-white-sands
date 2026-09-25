class_name OffensiveAction
extends Action

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var harm: int = 16
@export var kind: StringName = &"physical"
@export var crit: float = 0.05
@export var whole_area: bool = false
@export var pierce: bool = false

# -------------------------------------------------------------------------------------------------

@export var hazard: Hazard = null
@export var clears: bool = false
@export var condition: Condition = null

# =================================================================================================
# METHODS
# =================================================================================================

# Whether the actor may strike that target: hostile, reachable, visible, and not taunted away.
func can_hit(actor: Entity, mark: Entity, battle: Battle) -> bool:
	if mark == null or not mark.alive() or not actor.hostile(mark) or mark.hidden():
		return false
	elif actor.impaired(self):
		return false
	var span: Reach = actor.reach_of(self)
	if not battle.formation.reaches(actor, span, mark.area):
		return false
	elif span == Reach.SPELL or mark.taunting():
		return true
	for other: Entity in battle.units():
		if other.taunting() and actor.hostile(other) and not other.hidden() \
				and battle.formation.reaches(actor, span, other.area):
			return false
	return true

# Whether the actor may sweep that whole area.
func can_sweep(actor: Entity, there: BattleArea, battle: Battle) -> bool:
	return there != null and not actor.impaired(self) \
			and battle.formation.reaches(actor, actor.reach_of(self), there)

# The blow this would land on one target, with guard, hazard ward, affinity and criticals, and
# what where the two stand does to it (Formation.position_share()), scaled by a share on top for
# a lighter blow such as a follow-up.
func blow_on(actor: Entity, mark: Entity, share: float = 1.0) -> Hit:
	var soak: int = 0
	if not pierce:
		soak = mark.guard()
		if mark.area.hazard != null:
			soak += mark.area.hazard.ward
	var remarks: PackedStringArray = []
	if actor.battle != null and actor.area != null and mark.area != null:
		share *= actor.battle.formation.position_share(actor, mark, self)
		remarks = actor.battle.formation.position_remarks(actor, mark, self)
	for one: Condition in mark.worn():
		if one.hurt_scale != 1.0:
			remarks.append(one.display_name)
	var hit: int = 0
	if harm > 0:
		hit = roundi(float(harm + actor.bonus(self, mark) + mark.vulnerable())
				* actor.damage_scale(self) * mark.affinity(kind) * share * mark.frailty())
	var made: Hit = Hit.upon(mark, actor, hit, soak)
	made.deed = self
	made.remarks = remarks
	if harm > 0:
		made.chance = 1.0 if actor.sure_crit(self) else crit + mark.exposed()
		if mark.deflects(self) or mark.dodger(self) != null:
			made.miss()
	return made

# =================================================================================================
# HOOKS
# =================================================================================================

# How much harm this threatens, for the AI to weigh.
func power() -> int:
	return harm

# Every target or area this could be aimed at.
func targets(actor: Entity, battle: Battle) -> Array[Order]:
	var found: Array[Order] = []
	if not affordable(actor):
		return found
	if whole_area:
		for there: BattleArea in battle.formation.areas():
			if can_sweep(actor, there, battle):
				found.append(Order.at(actor, self, there))
		return found
	for other: Entity in battle.units():
		if can_hit(actor, other, battle):
			found.append(Order.on(actor, self, other))
	return found

# The full strike: a blow each, riders from the actor's rules, conditions, and any hazard laid.
func resolve(order: Order, battle: Battle) -> Outcome:
	var actor: Entity = order.actor
	if not order.free and not affordable(actor):
		return Outcome.refused(order)

	var struck: Array[Entity] = []
	if whole_area:
		if order.target != null or not can_sweep(actor, order.area, battle):
			return Outcome.refused(order)
		for one: Entity in battle.formation.within(order.area):
			if actor.hostile(one):
				struck.append(one)
	elif can_hit(actor, order.target, battle):
		struck.append(order.target)
	else:
		return Outcome.refused(order)

	var made: Outcome = Outcome.granted(order, 0 if order.free else price(actor))
	for one: Entity in struck:
		if harm > 0:
			made.blows.append(blow_on(actor, one))
			var foresaw: Condition = one.dodger(self)
			if foresaw != null:
				made.effects.append(ConditionChange.off(one, foresaw))
			else:
				for rule: Rule in actor.rules():
					var extra: CheckGate = rule.rider(actor, one, self)
					if extra != null:
						made.gates.append(extra)
		if condition != null:
			made.effects.append(ConditionChange.upon(one, condition))
	for one: Condition in actor.fleeting():
		made.effects.append(ConditionChange.off(actor, one))
	if hazard != null:
		var sky: HazardChange = HazardChange.over(order.area, hazard, hazard.rounds)
		sky.source = actor
		made.weathers.append(sky)
	elif clears and order.area.hazard != null:
		made.weathers.append(HazardChange.cleared(order.area))
	return made if not made.barren() else Outcome.refused(order)
