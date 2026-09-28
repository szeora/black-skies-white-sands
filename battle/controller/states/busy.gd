class_name ControlBusy
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_settle: State = null
@export var after_fall: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Relights the field while the deed plays.
func enter() -> void:
	(machine as PlayerController).refresh_targets()
	pass

# Waits out the runner and any Defiance answering the deed, then hands the commands back for
# as long as the unit stands, whatever it has left to spend: only End Turn ends a turn.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	if battle.runner.busy() or battle.committing():
		return next_state
	var post: PlayerController = machine as PlayerController
	return after_settle if post.unit != null and post.unit.alive() else after_fall

# Nothing may cut in while a deed is playing.
func interruptible() -> bool:
	return false
