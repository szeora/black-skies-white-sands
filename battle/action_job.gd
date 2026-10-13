class_name ActionJob
extends RefCounted

# One outcome on the runner's stack, and the marks of how it is acted out, all counted on the
# job's own clock so nothing but the clock ever decides when it lands: when the action's animation
# starts (after a run-in for a melee one), when a ranged one looses what it throws, when the
# outcome is applied, when a melee actor turns for home, and when the job is over.

# =================================================================================================
# ELEMENTS
# =================================================================================================

var outcome: Outcome = null
var given: bool = false
var done: bool = false

var clock: float = 0.0
var wind: float = 0.0
var moved: bool = false

var strike_at: float = 0.0
var loose_at: float = INF
var land_at: float = 0.0
var back_at: float = INF
var flight: float = 0.0
var away: float = 0.0
var home: Vector3 = Vector3.INF

var swung: bool = false
var loosed: bool = false
var landed: bool = false
var returned: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# One job wrapping an outcome, for the runner's stack.
static func of(what: Outcome) -> ActionJob:
	var made: ActionJob = ActionJob.new()
	made.outcome = what
	return made

# -------------------------------------------------------------------------------------------------

# Whether this job has played out.
func is_done() -> bool:
	return done

# Whoever acts this job's action out, or null for a reaction nobody acts.
func actor() -> Entity:
	return outcome.order.actor if outcome.order != null else null

# Whether the actor left where they stood to strike, and has somewhere to go back to.
func ran() -> bool:
	return home.is_finite()

# Ends the job at once.
func halt() -> void:
	done = true
	pass
