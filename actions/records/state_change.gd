class_name StateChange
extends RefCounted

# A change to a combatant that is neither a pool nor a Condition: a character changing shape,
# setting their beast on an enemy, a creature called back or a fallen ally raised, someone
# hurried on to act at once or sent to the end of the next round, a glamour spent. Like every
# record it is only written down by an action's outcome, and lands through the one function the
# runner and the planner's play-out share.

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { SHIFT, SIC, CALL, HASTEN, DELAY, GLAMOUR, REWIND, AVERT, SHELL, DECOY }

# -------------------------------------------------------------------------------------------------

var kind: Kind = Kind.SHIFT
var unit: Entity = null
var target: Entity = null
var amount: int = 0
var flag: bool = false
var intent: Intent = null
var share: float = 1.0

# =================================================================================================
# METHODS
# =================================================================================================

# A unit changing shape, into its beast's or back into its own.
static func shift(who: Entity) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.SHIFT
	made.unit = who
	return made

# An owner setting their beast on an enemy, its bites laying Blood when told to.
static func sic(hunter: Entity, prey: Entity, bleeds: bool) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.SIC
	made.unit = hunter
	made.target = prey
	made.flag = bleeds
	return made

# An owner calling their creature to the line, or back from a fall, at so much Life.
static func call_back(summoner: Entity, creature: Entity, life: int) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.CALL
	made.unit = summoner
	made.target = creature
	made.amount = life
	return made

# An owner hurrying their creature on: it takes so many turns at once, out of its own.
static func hasten(summoner: Entity, creature: Entity, turns: int) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.HASTEN
	made.unit = summoner
	made.target = creature
	made.amount = turns
	return made

# Someone sent to act last in the next round.
static func delay(by: Entity, whom: Entity) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.DELAY
	made.unit = by
	made.target = whom
	return made

# A unit's glamour spent, an Action aimed at it having gone astray.
static func spend_glamour(whom: Entity) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.GLAMOUR
	made.unit = whom
	made.target = whom
	return made

# A creature folded round its owner at so much Life, over theirs (Exoskeleton).
static func shell(owner: Entity, life: int) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.SHELL
	made.unit = owner
	made.target = owner
	made.amount = life
	return made

# A decoy set beside its owner (Image); the battle sets it, a play-out cannot.
static func decoy(owner: Entity) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.DECOY
	made.unit = owner
	made.target = owner
	return made

# Someone brought back to how they stood when the round opened (Rewind).
static func rewind(by: Entity, whom: Entity) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.REWIND
	made.unit = by
	made.target = whom
	return made

# An enemy's declared Action struck out or halved (Avert): the intent, the share it lands at (none
# for one struck out), and the poise it wears from its user (Verdict).
static func avert(by: Entity, whom: Entity, declared: Intent, left: float,
		wear: int) -> StateChange:
	var made: StateChange = StateChange.new()
	made.kind = Kind.AVERT
	made.unit = by
	made.target = whom
	made.intent = declared
	made.share = left
	made.amount = wear
	return made

# -------------------------------------------------------------------------------------------------

# Lands this on the field. A creature hurried on or a decoy set changes nothing here: the runner
# hands those to the turn order and the battle, and the planner's play-out has neither.
func land() -> void:
	match kind:
		Kind.SHIFT:
			unit.set_shifted(not unit.shifted)
		Kind.SIC:
			unit.set_prey(target, flag)
		Kind.CALL:
			target.revive(amount)
		Kind.DELAY:
			target.acts_last = true
		Kind.GLAMOUR:
			target.glamour_spent = true
		Kind.REWIND:
			target.rewind_round()
		Kind.AVERT:
			intent.avert(unit, share)
		Kind.SHELL:
			target.shell_life = maxi(target.shell_life, amount)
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
		Kind.DELAY:
			return tr("%s acts last next round") % target.title()
		Kind.GLAMOUR:
			return tr("%s's glamour is spent") % target.title()
		Kind.REWIND:
			return tr("%s goes back to the start of the round") % target.title()
		Kind.AVERT:
			return tr("%s's Action is struck out") % target.title() if share <= 0.0 \
					else tr("%s's Action is halved") % target.title()
		Kind.SHELL:
			return tr("%s's creature folds round them, %d Life") % [target.title(), amount]
		Kind.DECOY:
			return tr("%s sets a decoy") % target.title()
	return tr("%s acts at once") % target.title()
