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

# Cancel drops the deed; the directions walk the aim, left and up to the previous target, right
# and down to the next; select commits it. A mouse click commits only through a plate
# or a card, never on empty ground. Whatever it takes is marked handled, so nothing behind it
# acts on the same press.
func handle(event: InputEvent) -> State:
	var post: PlayerController = machine as PlayerController
	var step: int = _step(event)
	if event.is_action_pressed(&"cancel"):
		post.get_viewport().set_input_as_handled()
		return after_drop
	elif step != 0:
		post.cycle(step)
		post.get_viewport().set_input_as_handled()
		return next_state
	elif event is InputEventMouseButton or not event.is_action_pressed(&"select"):
		return next_state
	var made: Outcome = post.order_here()
	if made == null:
		return next_state
	post.get_viewport().set_input_as_handled()
	post.give(made)
	return after_order

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Which way a press walks the aim: -1 back, 1 on, 0 for anything that is not a direction.
func _step(event: InputEvent) -> int:
	for back: StringName in [&"move_left", &"ui_left", &"move_up", &"ui_up"]:
		if event.is_action_pressed(back):
			return -1
	for on: StringName in [&"move_right", &"ui_right", &"move_down", &"ui_down"]:
		if event.is_action_pressed(on):
			return 1
	return 0
