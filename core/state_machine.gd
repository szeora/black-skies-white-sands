class_name StateMachine
extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

signal changed(state: State)

# -------------------------------------------------------------------------------------------------

@export var initial_state: State = null

# -------------------------------------------------------------------------------------------------

var states: Array[State] = []
var roster: Dictionary[StringName, State] = {}
var current_state: State = null
var previous_state: State = null

# =================================================================================================
# METHODS
# =================================================================================================

# Gathers the child states, binds them to an actor and enters the initial one.
func setup(owner_actor: Node) -> void:
	states.clear()
	roster.clear()
	for child: Node in get_children():
		var stance: State = child as State
		if stance == null:
			continue
		roster[stance.name] = stance
		states.append(stance)
	if states.is_empty():
		return
	for stance: State in states:
		stance.bind(self, owner_actor)
	for stance: State in states:
		stance.init()
	current_state = initial_state if initial_state != null else states.front()
	current_state.next_state = null
	current_state.enter()
	changed.emit(current_state)
	pass

# -------------------------------------------------------------------------------------------------

# Steps the current state one frame and switches if it asked to.
func process(delta: float) -> void:
	if current_state == null:
		return
	_apply(current_state.process(delta))
	pass

# Steps the current state one physics tick and switches if it asked to.
func physics(delta: float) -> void:
	if current_state == null:
		return
	_apply(current_state.physics(delta))
	pass

# Passes input to the current state and switches if it asked to.
func handle(event: InputEvent) -> void:
	if current_state == null:
		return
	_apply(current_state.handle(event))
	pass

# =================================================================================================
# OPERATIONS
# =================================================================================================

# The child state of that name, or null.
func find(key: StringName) -> State:
	return roster.get(key, null)

# Switches state from outside, refused by an uninterruptible state unless forced.
func change_state(new_state: State, forced: bool = false) -> void:
	if not forced and current_state != null and not current_state.interruptible():
		return
	_apply(new_state)
	pass

# -------------------------------------------------------------------------------------------------

# Does the switch: exit the old, remember it, enter the new, announce it.
func _apply(new_state: State) -> void:
	if new_state == null or new_state == current_state:
		return
	if current_state != null:
		current_state.exit()
	previous_state = current_state
	current_state = new_state
	current_state.next_state = null
	current_state.enter()
	changed.emit(current_state)
	pass
