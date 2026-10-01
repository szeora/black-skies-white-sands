class_name ControlAiming
extends State

# A deed is held and the player is choosing whom it lands on: the target keys and left and right
# walk the aim, down lets the deed go (a right click too, PlayerController._input()), and taking
# it up again commits it (the battle menu hears that key, BattleHud). A click commits only through
# a plate or a card.

# =================================================================================================
# ELEMENTS
# =================================================================================================

const BACK: Array[StringName] = [&"target_left", &"move_left"]
const ON: Array[StringName] = [&"target_right", &"move_right"]

# -------------------------------------------------------------------------------------------------

@export var after_order: State = null
@export var after_drop: State = null

# =================================================================================================
# HOOKS
# =================================================================================================

# Lights the deed's legal targets.
func enter() -> void:
	(machine as PlayerController).refresh_targets()
	pass

# Lets the deed go on the way out, and says so, once.
func exit() -> void:
	var post: PlayerController = machine as PlayerController
	post.drop()
	post.picked.emit(null)
	post.refresh_targets()
	pass

# Falls back if the unit or the deed is gone.
func process(_delta: float) -> State:
	var post: PlayerController = machine as PlayerController
	if post.unit == null or not post.unit.alive() or post.deed == null:
		return after_drop
	return next_state

# Walks the aim, or lets the deed go. Whatever it takes is marked handled, so nothing behind it
# acts on the same press.
func handle(event: InputEvent) -> State:
	var post: PlayerController = machine as PlayerController
	var step: int = _step(event)
	if Settings.fresh_press(event, &"move_down"):
		post.get_viewport().set_input_as_handled()
		return after_drop
	elif step != 0:
		post.cycle(step)
		post.get_viewport().set_input_as_handled()
	return next_state

# =================================================================================================
# OPERATIONS
# =================================================================================================

# Which way a press walks the aim: -1 back, 1 on, 0 for anything else; a stick once a push.
func _step(event: InputEvent) -> int:
	for back: StringName in BACK:
		if Settings.fresh_press(event, back):
			return -1
	for on: StringName in ON:
		if Settings.fresh_press(event, on):
			return 1
	return 0
