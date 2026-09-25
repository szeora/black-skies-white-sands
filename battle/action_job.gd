class_name ActionJob
extends RefCounted

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Beat { EFFECT, MOURN, DONE }

# -------------------------------------------------------------------------------------------------

var outcome: Outcome = null
var beat: Beat = Beat.EFFECT

var clock: float = 0.0
var wind: float = 0.0
var moved: bool = false
var mourn: bool = false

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
	return beat == Beat.DONE

# Ends the job at once, whatever beat it was on.
func halt() -> void:
	beat = Beat.DONE
	pass
