class_name ControlAiming
extends State

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var after_order: State = null
@export var after_drop: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Lights the deed's legal targets.
func enter() -> void:
	(machine as PlayerController).refresh_targets()
	pass

# Drops the deed and the preview on the way out.
func exit() -> void:
	var post: PlayerController = machine as PlayerController
	post.preview(null)
	post.deed = null
	post.picked.emit(null)
	post.refresh_targets()
	pass

# Keeps the preview current, and falls back if the unit or the deed is gone.
func process(_delta: float) -> State:
	var post: PlayerController = machine as PlayerController
	if post.unit == null or not post.unit.alive() or post.deed == null:
		return after_drop
	post.preview(post.order_here())
	return next_state

# Cancel drops the deed; select commits it.
func handle(event: InputEvent) -> State:
	if event.is_action_pressed(&"cancel"):
		return after_drop
	elif not event.is_action_pressed(&"select"):
		return next_state
	var made: Outcome = (machine as PlayerController).order_here()
	if made == null:
		return next_state
	(actor as Battle).runner.push(made)
	return after_order
