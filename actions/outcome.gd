class_name Outcome
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var order: Order = null
var cost: int = 0
var valid: bool = false
var entangled: bool = false
var holds: Action = null

var blows: Array[Hit] = []
var flows: Array[PoolChange] = []
var effects: Array[ConditionChange] = []
var doses: Array[ElementChange] = []
var gates: Array[CheckGate] = []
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
			and gates.is_empty() and gains.is_empty() and holds == null and not entangled

# The damage this is worth on average, weighting criticals and both sides of every gate.
func expected() -> float:
	var total: float = 0.0
	for blow: Hit in blows:
		total += blow.expected()
	for gate: CheckGate in gates:
		total += gate.then.expected() * gate.chance()
		total += gate.otherwise.expected() * (1.0 - gate.chance())
	return total

# The preview text, one line per thing that happens, indented under each gate.
func lines(indent: String = "") -> PackedStringArray:
	var found: PackedStringArray = []
	if entangled:
		found.append(tr("%s%s  is entangled: nothing happens") % [indent, order.actor.title()])
	if holds != null:
		found.append(tr("%s%s  holds %s for an enemy's move") % [indent, order.actor.title(),
				holds.display_name])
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
	for gate: CheckGate in gates:
		found.append(indent + gate.line())
		found.append_array(gate.then.lines(indent + "    "))
		var other: PackedStringArray = gate.otherwise.lines(indent + "    ")
		if not other.is_empty():
			found.append(indent + tr("  otherwise"))
			found.append_array(other)
	return found
