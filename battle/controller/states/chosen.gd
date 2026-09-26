class_name ControlChosen
extends State

# The acting ally's turn with nothing picked yet: the command menu is up and waiting.

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_order: State = null
@export var after_drop: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Clears the lights, since nothing is aimed yet.
func enter() -> void:
	(machine as PlayerController).refresh_targets()
	pass

# Falls back once the acting unit is gone.
func process(_delta: float) -> State:
	var post: PlayerController = machine as PlayerController
	if post.unit == null or not post.unit.alive():
		return after_drop
	return next_state

# The player may always pick a deed from here.
func interruptible() -> bool:
	return true
