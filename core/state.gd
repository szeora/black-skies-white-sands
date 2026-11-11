class_name State
extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

var machine: StateMachine = null
var actor: Node = null
var next_state: State = null

# =================================================================================================
# METHODS
# =================================================================================================

# Hands the state its machine and the node it drives, before init().
func bind(owner_machine: StateMachine, owner_actor: Node) -> void:
	machine = owner_machine
	actor = owner_actor
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# One-time setup once every sibling state exists; override to reach across them.
func init() -> void:
	pass

# Runs as the machine switches in; override for what starts here.
func enter() -> void:
	pass

# Runs as the machine switches away; override to put things back.
func exit() -> void:
	pass

# Runs each frame; return a state to switch to it, or next_state to stay.
func process(_delta: float) -> State:
	return next_state

# Runs each physics tick, before the actor moves; return a state to switch to it, or next_state.
func physics(_delta: float) -> State:
	return next_state

# Runs on input; return a state to switch to it, or next_state to stay.
func handle(_event: InputEvent) -> State:
	return next_state

# Whether change_state() may cut this state short; override to refuse.
func interruptible() -> bool:
	return true
