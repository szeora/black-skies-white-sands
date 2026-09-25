class_name ControlBusy
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_settle: State = null
@export var after_spend: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Relights the field while the action plays.
func enter() -> void:
	(machine as PlayerController).refresh_targets()
	pass

# Waits out the runner, then returns the turn or ends it if the unit is spent.
func process(_delta: float) -> State:
	if (actor as Battle).runner.busy():
		return next_state
	var post: PlayerController = machine as PlayerController
	if post.unit != null and post.unit.alive() and post.unit.energy > 0:
		return after_settle
	return after_spend

# Nothing may cut in while an action is playing.
func interruptible() -> bool:
	return false
