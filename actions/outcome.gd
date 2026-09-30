class_name Outcome
extends RefCounted

# What one order would do, computed and never applied here: the blows, the pools moved, the
# element stacks laid or spent, the Conditions put on or taken off and the items gained or used,
# with the Power and Essence it costs. The preview, the planner and the runner all read the same
# one, so what is shown is what happens.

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

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Everyone this outcome would put down, counted once each.
func kills() -> Array[Entity]:
	var doomed: Array[Entity] = []
	var owed: Dictionary[Entity, int] = {}
	for blow: Hit in blows:
		owed[blow.target] = owed.get(blow.target, 0) + blow.amount
	for flow: PoolChange in flows:
		if flow.pool == Vitals.Pool.LIFE and flow.amount < 0:
			owed[flow.unit] = owed.get(flow.unit, 0) - flow.amount
	for unit: Entity in owed:
		if unit != null and unit.life <= owed[unit]:
			doomed.append(unit)
	return doomed

# Whether the outcome does nothing at all.
func barren() -> bool:
	return blows.is_empty() and flows.is_empty() and effects.is_empty() and doses.is_empty() \
			and gains.is_empty()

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
		if blow.missed:
			found.append(tr("%s%s  misses") % [indent, blow.target.title()])
			continue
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
	return found
