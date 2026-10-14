class_name ElementBrew
extends RefCounted

# What laying some doses on one target comes to (SOURCE.md, Elements), worked out and not applied:
# the stacks each element gains or loses and every burst set off. The doses land in the order the
# target already carries its elements, left to right, then any new element in the order they are
# laid; an element the target resists lays half its stacks. `record()` writes it into an Outcome:
# the stacks, and for every burst its blow on the target (or, for Light, its mend of the burster)
# and its Condition — on the burster when it is a boon, on the target when it is a harm. The
# planner and the runner all act on the same brew.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var target: Entity = null
var burster: Entity = null
var driver: int = -1
var burst_scale: float = 1.0
var extra_levels: int = 0
var redirect_to: Array[Entity] = []
var changes: Dictionary[StringName, int] = {}
var bursts: Array[ElementBurst] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The brew of some doses laid by a burster on a target carrying `standing` (the target's stacks,
# less any the Action spends first), each dose the stronger by what the burster's passives add;
# its bursts are measured by the attribute driving the Action that lays them (`driving`, an
# Attributes.Kind), or by each element's own for what no Action lays (-1).
static func of(mark: Entity, standing: Dictionary[StringName, int], doses: Array[ElementDose],
		by: Entity, driving: int = -1) -> ElementBrew:
	var made: ElementBrew = ElementBrew.new()
	made.target = mark
	made.burster = by
	made.driver = driving
	var extra: int = by.potency() if by != null else 0
	var laid: Dictionary[StringName, int] = {}
	for dose: ElementDose in doses:
		if dose.element == null or dose.stacks + extra <= 0:
			continue
		var amount: int = dose.stacks + extra
		if mark.resists(dose.element.key):
			amount = floori(float(amount) / 2.0)
		if amount > 0:
			laid[dose.element.key] = laid.get(dose.element.key, 0) + amount
	var order: Array[StringName] = []
	for key: StringName in standing:
		if laid.has(key):
			order.append(key)
	for key: StringName in laid:
		if not order.has(key):
			order.append(key)
	for key: StringName in order:
		var there: int = standing.get(key, 0)
		var total: int = there + laid[key]
		if total <= Element.STACK_CAP - (by.gift().burst_cap_cut if by != null else 0):
			made.changes[key] = laid[key]
		else:
			made.changes[key] = -there
			made._burst(key, total)
	return made

# The brew of bursting some of the elements a target carries, now, whatever their counts: each
# takes its stacks off and bursts them, in the order given, measured as of() measures them and
# grown by `scale` (Skyfall's Static).
static func bursting(mark: Entity, keys: Array[StringName], by: Entity,
		driving: int = -1, scale: float = 1.0) -> ElementBrew:
	return ElementBrew.bursting_on(mark, mark.stacks, keys, by, driving, scale)

# The same, on a target as it will stand once what lands before it has landed (`standing`).
static func bursting_on(mark: Entity, standing: Dictionary[StringName, int],
		keys: Array[StringName], by: Entity, driving: int = -1,
		scale: float = 1.0) -> ElementBrew:
	var made: ElementBrew = ElementBrew.new()
	made.target = mark
	made.burster = by
	made.driver = driving
	made.burst_scale = scale
	for key: StringName in keys:
		var there: int = standing.get(key, 0)
		if there > 0:
			made.changes[key] = -there
			made._burst(key, there)
	return made

# How a target will stand once this brew has landed: its stacks as they stood, with every change.
func after(standing: Dictionary[StringName, int]) -> Dictionary[StringName, int]:
	var made: Dictionary[StringName, int] = standing.duplicate()
	for key: StringName in changes:
		var left: int = made.get(key, 0) + changes[key]
		if left > 0:
			made[key] = left
		else:
			made.erase(key)
	return made

# Writes this brew into an outcome: every element's stacks (each remembering who laid it), and
# every burst's blow or mend, its Condition (the higher by `extra_levels`), and what setting a
# burst off gives the burster's passives. A brew told to land elsewhere (`redirect_to`, Corwynt)
# splits each burst's blow evenly over those units and puts its harm on each of them.
func record(made: Outcome) -> void:
	var burst_at: Dictionary[StringName, ElementBurst] = {}
	for burst: ElementBurst in bursts:
		burst_at[burst.key] = burst
	for key: StringName in changes:
		var change: ElementChange = ElementChange.of(target, key, changes[key])
		change.layer = burster
		if burst_at.has(key):
			change.burst = burst_at[key].stacks
		made.doses.append(change)
	for burst: ElementBurst in bursts:
		var kind: Element = Element.of(burst.key)
		var named: String = tr("%s burst") % tr(kind.display_name)
		var marks: Array[Entity] = [target]
		if not redirect_to.is_empty():
			marks = redirect_to
		if kind.heals:
			made.flows.append(PoolChange.restore(burster, Vitals.Pool.LIFE, burst.amount, named))
		else:
			for mark: Entity in marks:
				var blow: Hit = Hit.upon(mark, burster, mark.weathered(float(burst.amount)
						* mark.burst_taken() / float(marks.size())), kind.attribute)
				blow.reflex = true
				blow.remarks.append(named)
				if burst.chained > 0:
					blow.remarks.append(tr("chain %d") % (burst.chained + 1))
				made.strike(blow)
		if kind.condition != null:
			var height: int = burst.stacks + extra_levels
			if kind.boon():
				made.effects.append(ConditionChange.at_level(_boon_bearer(), kind.condition,
						height).by(burster))
			else:
				for mark: Entity in marks:
					made.effects.append(ConditionChange.at_level(mark, kind.condition, height)
							.by(burster))
		if burster.burst_essence() > 0:
			made.flows.append(PoolChange.restore(burster, Vitals.Pool.ESSENCE,
					burster.burst_essence(), named))
		_traits_of_burst(burst, kind, made)
	pass

# What a burst does besides for the burster's Traits: a Power back (Wellspring), half its blow on
# the next enemy in the line (Arc), and the last harmful stack taken off every ally (Wash).
func _traits_of_burst(burst: ElementBurst, kind: Element, made: Outcome) -> void:
	var gift: Passive = burster.gift()
	if gift.burst_power > 0:
		made.flows.append(PoolChange.restore(burster, Vitals.Pool.POWER, gift.burst_power,
				tr("Wellspring")))
	if gift.arc and not kind.heals and burster.battle != null:
		for next: Entity in burster.battle.formation.beside(target):
			if next.alive() and next.hostile(burster):
				var spark: Hit = Hit.upon(next, burster, next.weathered(float(burst.amount)
						* 0.5), kind.attribute)
				spark.reflex = true
				spark.remarks.append(tr("Arc"))
				made.strike(spark)
				break
	if gift.wash and burster.battle != null:
		for one: Entity in burster.battle.side(burster.team):
			if not one.stacks.is_empty():
				made.doses.append(ElementChange.of(one, one.last_stacked(), -1, tr("Wash")))
	pass

# Who a burst's boon goes to: the burster, or, when it may go to any ally (Shared Boon), the
# ally with the least share of their Life.
func _boon_bearer() -> Entity:
	if not burster.gift().shared_boon or burster.battle == null:
		return burster
	var weakest: Entity = burster
	for one: Entity in burster.battle.side(burster.team):
		if one.share_of_life() < weakest.share_of_life():
			weakest = one
	return weakest

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One burst of an element at a count of stacks, the burster's passives adding to that count.
func _burst(key: StringName, stacks: int) -> void:
	var burst: ElementBurst = ElementBurst.new()
	burst.key = key
	burst.stacks = stacks + (burster.burst_extra() if burster != null else 0)
	burst.chained = bursts.size()
	burst.amount = roundi(float(Element.of(key).burst_amount(burster, burst.stacks,
			burst.chained, driver)) * burst_scale)
	bursts.append(burst)
	pass
