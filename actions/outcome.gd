class_name Outcome
extends RefCounted

# What one order would do, computed and never applied here: the blows, the pools moved, the
# element stacks laid or spent, the Conditions put on or taken off, the items gained or used and
# the states a feature keeps changed, with the Power and Essence it costs. The preview, the
# planner and the runner all read the same one, so what is shown is what happens.
#
# A blow is written in with `strike()`, never appended: that is where it meets its target's
# Guard, in the order the blows land, so the third blow of an action knows the two before it
# spent a barrier each.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var order: Order = null
var cost: int = 0
var essence: int = 0
var valid: bool = false

var blows: Array[Hit] = []
var flows: Array[PoolChange] = []
var effects: Array[ConditionChange] = []
var doses: Array[ElementChange] = []
var gains: Array[Reward] = []
var changes: Array[StateChange] = []

# =================================================================================================
# METHODS
# =================================================================================================

# An outcome that will not happen, carrying the order that asked for it.
static func refused(what: Order) -> Outcome:
	var made: Outcome = Outcome.new()
	made.order = what
	return made

# An empty outcome that is valid, for a branch, a rider or a turn's upkeep to fill.
static func natural() -> Outcome:
	var made: Outcome = Outcome.new()
	made.valid = true
	return made

# An outcome that will happen, at a cost.
static func granted(what: Order, spend: int) -> Outcome:
	var made: Outcome = Outcome.new()
	made.order = what
	made.cost = spend
	made.valid = true
	return made

# -------------------------------------------------------------------------------------------------

# Writes a blow into this outcome, after those already in it. An enemy's blow on someone a
# guardian stands before (Entity.guardian_of()) lands on the guardian instead, once; a guard the
# target holds ready (Condition.parry_share) takes it at a share, once; then a barrier its target
# still has standing by then, the earlier blows here having spent one each, takes its share of
# the blow (Entity.barrier_share()), unless the blow goes past Guard.
func strike(blow: Hit) -> void:
	var mark: Entity = blow.target
	var foe: bool = mark != null and blow.source != null and blow.source.hostile(mark) \
			and not blow.reflex
	if foe and blow.instead_of == null:
		var guardian: Entity = mark.guardian_of()
		if guardian != null and not _covered_by(guardian):
			blow.instead_of = mark
			blow.target = guardian
			mark = guardian
	if foe and mark.parry_share() > 0.0 and not _parried_on(mark) and not blow.parried:
		blow.parry(mark.parry_share(), mark.parry_answer())
	if mark != null and not blow.pierces and not blow.barred and mark.guard > _barred_on(mark):
		blow.bar(mark.barrier_share(blow.sweep, blow.source))
	blows.append(blow)
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Whether a guardian has already taken a blow in someone's place in this outcome.
func _covered_by(guardian: Entity) -> bool:
	for blow: Hit in blows:
		if blow.instead_of != null and blow.target == guardian:
			return true
	return false

# Whether a blow already written here was parried by one unit.
func _parried_on(mark: Entity) -> bool:
	for blow: Hit in blows:
		if blow.parried and blow.target == mark:
			return true
	return false

# How many of the blows already written here spend a barrier of one unit's.
func _barred_on(mark: Entity) -> int:
	var count: int = 0
	for blow: Hit in blows:
		if blow.barred and blow.target == mark:
			count += 1
	return count

# Everyone this outcome would put down, counted once each: its blows landing in order, on a
# mount first where there is one (Mounted), the first that would put down one who endures a fall
# leaving them at 1 Life instead (Lucid), as the runner lands them, then the Life it drains.
func kills() -> Array[Entity]:
	var doomed: Array[Entity] = []
	var left: Dictionary[Entity, int] = {}
	var spared: Dictionary[Entity, bool] = {}
	var drained: Dictionary[Entity, int] = {}
	for blow: Hit in blows:
		var unit: Entity = blow.target
		if unit == null:
			continue
		if not left.has(unit):
			left[unit] = unit.life + unit.buffer()
			spared[unit] = unit.would_endure()
		if left[unit] <= 0:
			continue
		if blow.amount >= left[unit] and spared[unit]:
			left[unit] = 1
			spared[unit] = false
		else:
			left[unit] -= blow.amount
	for flow: PoolChange in flows:
		if flow.pool == Vitals.Pool.LIFE and flow.amount < 0 and flow.unit != null:
			drained[flow.unit] = drained.get(flow.unit, 0) - flow.amount
			if not left.has(flow.unit):
				left[flow.unit] = flow.unit.life + flow.unit.buffer()
	for unit: Entity in left:
		var own: int = mini(left[unit], unit.life) - drained.get(unit, 0)
		if own <= 0:
			doomed.append(unit)
	return doomed

# Everyone this would land on, each once: whoever its blows, pools, stacks and Conditions touch,
# leaving its own actor out when it lands on others too and was not aimed at them.
func touched() -> Array[Entity]:
	var found: Array[Entity] = []
	for blow: Hit in blows:
		if not found.has(blow.target):
			found.append(blow.target)
	for dose: ElementChange in doses:
		if not found.has(dose.unit):
			found.append(dose.unit)
	for charm: ConditionChange in effects:
		if not found.has(charm.unit):
			found.append(charm.unit)
	for flow: PoolChange in flows:
		if not found.has(flow.unit):
			found.append(flow.unit)
	for change: StateChange in changes:
		var whom: Entity = change.target if change.target != null else change.unit
		if not found.has(whom):
			found.append(whom)
	var actor: Entity = order.actor if order != null else null
	if actor != null and found.size() > 1 and order.target != actor:
		found.erase(actor)
	if found.is_empty() and order != null and order.target != null:
		found.append(order.target)
	return found

# Whether the outcome does nothing at all.
func barren() -> bool:
	return blows.is_empty() and flows.is_empty() and effects.is_empty() and doses.is_empty() \
			and gains.is_empty() and changes.is_empty()

# The damage this is worth on average, weighting criticals.
func expected() -> float:
	var total: float = 0.0
	for blow: Hit in blows:
		total += blow.expected()
	return total

# The preview text, one line per thing that happens.
func lines(indent: String = "") -> PackedStringArray:
	var found: PackedStringArray = []
	for blow: Hit in blows:
		var crit: String = ""
		if blow.chance > 0.0:
			crit = tr("  (%d crit, %d%%)") % [blow.crit_amount(), roundi(blow.chance * 100.0)]
		var why: String = "  (%s)" % ", ".join(blow.remarks) if not blow.remarks.is_empty() \
				else ""
		found.append(tr("%s%s  %d damage%s%s%s") % [indent, blow.target.title(), blow.amount, crit,
				why, tr("  KO") if blow.lethal() else ""])
	for flow: PoolChange in flows:
		found.append(indent + flow.line())
	for dose: ElementChange in doses:
		found.append(indent + dose.line())
	for charm: ConditionChange in effects:
		found.append(indent + charm.line())
	for gain: Reward in gains:
		found.append(indent + gain.line())
	for change: StateChange in changes:
		found.append(indent + change.line())
	return found
