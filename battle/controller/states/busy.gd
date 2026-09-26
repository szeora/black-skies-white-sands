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

# Relights the field while the deed plays.
func enter() -> void:
	(machine as PlayerController).refresh_targets()
	pass

# Waits out the runner and any Defiance answering the deed, then hands the turn back while
# anything can still be done, or lets it go once a Defiance is held.
func process(_delta: float) -> State:
	var battle: Battle = actor as Battle
	if battle.runner.busy() or battle.committing():
		return next_state
	var post: PlayerController = machine as PlayerController
	if post.unit != null and post.unit.alive() and post.unit.held == null \
			and battle.can_act(post.unit):
		return after_settle
	return after_spend

# Nothing may cut in while a deed is playing.
func interruptible() -> bool:
	return false
