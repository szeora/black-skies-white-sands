class_name Outcome
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

var order: Order = null
var cost: int = 0
var valid: bool = false

var steps: Array[Step] = []
var blows: Array[Hit] = []
var flows: Array[PoolChange] = []
var effects: Array[ConditionChange] = []
var weathers: Array[HazardChange] = []
var gates: Array[CheckGate] = []
var gains: Array[Reward] = []
var echoes: Array[DelayedAction] = []

# =================================================================================================
# METHODS
# =================================================================================================

# An outcome that will not happen, carrying the order that asked for it.
static func refused(what: Order) -> Outcome:
	var made: Outcome = Outcome.new()
	made.order = what
	return made

# An empty outcome that is valid, for a branch or a rider to fill.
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
	for blow: Hit in blows:
		if blow.lethal() and not doomed.has(blow.target):
			doomed.append(blow.target)
	for flow: PoolChange in flows:
		if flow.lethal() and not doomed.has(flow.unit):
			doomed.append(flow.unit)
	return doomed

# Whether the outcome does nothing at all.
func barren() -> bool:
	return steps.is_empty() and blows.is_empty() and flows.is_empty() and effects.is_empty() \
			and weathers.is_empty() and gates.is_empty() and gains.is_empty() and echoes.is_empty()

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
	for step: Step in steps:
		found.append("%s%s  %s %s" % [indent, step.unit.title(),
				"driven to" if step.forced else "to", step.to.display_name])
	for blow: Hit in blows:
		var tail: String = "  KILLS" if blow.lethal() else ""
		var crit: String = ""
		if blow.chance > 0.0:
			crit = "  (%d crit, %d%%)" % [blow.crit_amount(), roundi(blow.chance * 100.0)]
		if blow.missed:
			found.append("%s%s  misses" % [indent, blow.target.title()])
			continue
		var why: String = "  (%s)" % ", ".join(blow.remarks) if not blow.remarks.is_empty() \
				else ""
		found.append("%s%s  %d damage%s%s%s" % [indent, blow.target.title(), blow.amount, crit,
				why, tail])
	for flow: PoolChange in flows:
		found.append(indent + flow.line())
	for charm: ConditionChange in effects:
		found.append(indent + charm.line())
	for sky: HazardChange in weathers:
		var left: String = "cleared"
		if sky.hazard != null:
			var told: String = sky.hazard.describe()
			left = "%s, %d rounds%s" % [sky.hazard.display_name, sky.rounds,
					" — %s" % told if not told.is_empty() else ""]
		found.append("%s%s  %s" % [indent, sky.area.display_name, left])
	for gain: Reward in gains:
		found.append(indent + gain.line())
	for echo: DelayedAction in echoes:
		found.append(indent + echo.line())
	for gate: CheckGate in gates:
		found.append(indent + gate.line())
		found.append_array(gate.then.lines(indent + "    "))
		var other: PackedStringArray = gate.otherwise.lines(indent + "    ")
		if not other.is_empty():
			found.append(indent + "  otherwise")
			found.append_array(other)
	return found

# Where the actor ends up after their own steps, which is where they started if they do not move.
func landing() -> BattleArea:
	if order == null:
		return null
	var at: BattleArea = order.actor.area
	for step: Step in steps:
		if step.unit == order.actor:
			at = step.to
	return at
