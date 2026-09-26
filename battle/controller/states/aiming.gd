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
	post.aimed = null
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

# Cancel drops the deed; left and right walk the aim; select commits it. A mouse click commits
# only through a plate or a card, never on empty ground.
func handle(event: InputEvent) -> State:
	var post: PlayerController = machine as PlayerController
	if event.is_action_pressed(&"cancel"):
		return after_drop
	elif event.is_action_pressed(&"move_left") or event.is_action_pressed(&"ui_left"):
		post.cycle(-1)
		return next_state
	elif event.is_action_pressed(&"move_right") or event.is_action_pressed(&"ui_right"):
		post.cycle(1)
		return next_state
	elif event is InputEventMouseButton or not event.is_action_pressed(&"select"):
		return next_state
	var made: Outcome = post.order_here()
	if made == null:
		return next_state
	(actor as Battle).commit(made)
	return after_order
