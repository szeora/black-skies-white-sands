class_name StateChange
extends RefCounted

# A change to what an archetype's way of playing keeps on a combatant, which is neither a pool
# nor a Condition (KITS.md: "a state is not a Condition"): a Druid changing shape, a Hunter
# setting their companion on an enemy, a Summoner's creature called back or hurried on. Like
# every record it is only written down by an action's outcome, and lands through the one function
# the runner and the planner's play-out share.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { SHIFT, SIC, CALL, HASTEN }

# -------------------------------------------------------------------------------------------------

var kind: Kind = Kind.SHIFT
var unit: Entity = null
var target: Entity = null
var amount: int = 0
var flag: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# A unit changing shape, into its beast's or back into its own.
static func shift(who: Entity) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.SHIFT
	made.unit = who
	return made

# A Hunter setting their companion on an enemy, its bites laying Blood when told to.
static func sic(hunter: Entity, prey: Entity, bleeds: bool) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.SIC
	made.unit = hunter
	made.target = prey
	made.flag = bleeds
	return made

# A Summoner calling their fallen creature back, at so much Life.
static func call_back(summoner: Entity, creature: Entity, life: int) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.CALL
	made.unit = summoner
	made.target = creature
	made.amount = life
	return made

# A Summoner hurrying their creature on: it takes so many turns at once, out of its own.
static func hasten(summoner: Entity, creature: Entity, turns: int) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.HASTEN
	made.unit = summoner
	made.target = creature
	made.amount = turns
	return made

# -------------------------------------------------------------------------------------------------

# Lands this on the field. A creature hurried on changes nothing here: the runner hands that to
# the turn order, and the planner's play-out has no turn order to change.
func land() -> void:
	match kind:
		Kind.SHIFT:
			unit.set_shifted(not unit.shifted)
		Kind.SIC:
			unit.set_prey(target, flag)
		Kind.CALL:
			target.revive(amount)
	pass

# The preview text: who does what.
func line() -> String:
	match kind:
		Kind.SHIFT:
			return tr("%s changes shape") % unit.title()
		Kind.SIC:
			return tr("%s sets their companion on %s") % [unit.title(), target.title()]
		Kind.CALL:
			return tr("%s returns at %d Life") % [target.title(), amount]
	return tr("%s acts at once") % target.title()
