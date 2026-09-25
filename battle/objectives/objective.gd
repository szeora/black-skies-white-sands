class_name Objective
extends Node

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Kind { WIN, LOSE }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export var kind: Kind = Kind.WIN

var battle: Battle = null

# =================================================================================================
# METHODS
# =================================================================================================

# Hands the objective the battle it watches.
func setup(field: Battle) -> void:
	battle = field
	pass

# =================================================================================================
# HOOKS
# =================================================================================================

# Whether this goal is satisfied; override or it never is.
func met() -> bool:
	return false

# How it reads on the result screen; override to add a count.
func progress() -> String:
	return display_name
