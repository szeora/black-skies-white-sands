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
		if total <= Element.STACK_CAP:
			made.changes[key] = laid[key]
		else:
			made.changes[key] = -there
			made._burst(key, total)
	return made

# The brew of bursting some of the elements a target carries, now, whatever their counts: each
# takes its stacks off and bursts them, in the order given, measured as of() measures them.
static func bursting(mark: Entity, keys: Array[StringName], by: Entity,
		driving: int = -1) -> ElementBrew:
	var made: ElementBrew = ElementBrew.new()
	made.target = mark
	made.burster = by
	made.driver = driving
	for key: StringName in keys:
		var there: int = mark.stack(key)
		if there > 0:
			made.changes[key] = -there
			made._burst(key, there)
	return made

# Writes this brew into an outcome: every element's stacks, and every burst's blow or mend, its
# Condition, and what setting a burst off gives the burster's passives.
func record(made: Outcome) -> void:
	var burst_at: Dictionary[StringName, ElementBurst] = {}
	for burst: ElementBurst in bursts:
		burst_at[burst.key] = burst
	for key: StringName in changes:
		var change: ElementChange = ElementChange.of(target, key, changes[key])
		if burst_at.has(key):
			change.burst = burst_at[key].stacks
		made.doses.append(change)
	for burst: ElementBurst in bursts:
		var kind: Element = Element.of(burst.key)
		var named: String = tr("%s burst") % tr(kind.display_name)
		if kind.heals:
			made.flows.append(PoolChange.restore(burster, Vitals.Pool.LIFE, burst.amount, named))
		else:
			var blow: Hit = Hit.upon(target, burster, target.weathered(
					float(burst.amount) * target.burst_taken()), kind.attribute)
			blow.reflex = true
			blow.remarks.append(named)
			if burst.chained > 0:
				blow.remarks.append(tr("chain %d") % (burst.chained + 1))
			made.strike(blow)
		if kind.condition != null:
			made.effects.append(ConditionChange.at_level(burster if kind.boon() else target,
					kind.condition, burst.stacks))
		if burster.burst_essence() > 0:
			made.flows.append(PoolChange.restore(burster, Vitals.Pool.ESSENCE,
					burster.burst_essence(), named))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# One burst of an element at a count of stacks, the burster's passives adding to that count.
func _burst(key: StringName, stacks: int) -> void:
	var burst: ElementBurst = ElementBurst.new()
	burst.key = key
	burst.stacks = stacks + (burster.burst_extra() if burster != null else 0)
	burst.chained = bursts.size()
	burst.amount = Element.of(key).burst_amount(burster, burst.stacks, burst.chained, driver)
	bursts.append(burst)
	pass
