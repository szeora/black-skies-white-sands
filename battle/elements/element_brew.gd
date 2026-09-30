class_name ElementBrew
extends RefCounted

# What one Action's doses come to on one target (GAME.md, Elements), worked out and not applied:
# the stacks each element gains or loses and every burst set off. The doses land in the order the
# target already carries its elements, left to right, then any new element in the order the
# Action lays them; an element the target resists lays half its stacks. The preview, the planner
# and the runner all act on the same brew.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var changes: Dictionary[StringName, int] = {}
var bursts: Array[ElementBurst] = []

# =================================================================================================
# METHODS
# =================================================================================================

# The brew of some doses laid by a burster on a target carrying `standing` (the target's stacks,
# less any the Action spends first), each dose `extra` stacks the stronger.
static func of(target: Entity, standing: Dictionary[StringName, int], doses: Array[ElementDose],
		burster: Entity, extra: int = 0) -> ElementBrew:
	var made: ElementBrew = ElementBrew.new()
	var laid: Dictionary[StringName, int] = {}
	for dose: ElementDose in doses:
		if dose.element == null or dose.stacks + extra <= 0:
			continue
		var amount: int = dose.stacks + extra
		if target.resists(dose.element.key):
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
			continue
		made.changes[key] = -there
		var burst: ElementBurst = ElementBurst.new()
		burst.key = key
		burst.stacks = total
		burst.chained = made.bursts.size()
		burst.amount = Element.of(key).burst_amount(burster, total, burst.chained)
		made.bursts.append(burst)
	return made
