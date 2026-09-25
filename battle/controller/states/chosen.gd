class_name ControlChosen
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_order: State = null
@export var after_drop: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Lights whatever the mouse is over.
func enter() -> void:
	(machine as PlayerController).refresh_targets()
	pass

# Clears the preview on the way out.
func exit() -> void:
	(machine as PlayerController).preview(null)
	pass

# Previews the best action for whatever is under the mouse, the smart-click default.
func process(_delta: float) -> State:
	var post: PlayerController = machine as PlayerController
	if post.unit == null or not post.unit.alive():
		return after_drop
	post.preview(post.order_here())
	return next_state

# Select commits the previewed action.
func handle(event: InputEvent) -> State:
	if not event.is_action_pressed(&"select"):
		return next_state
	var made: Outcome = (machine as PlayerController).order_here()
	if made == null:
		return next_state
	(actor as Battle).runner.push(made)
	return after_order

# The player may always pick a deed from here.
func interruptible() -> bool:
	return true
