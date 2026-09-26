class_name Condition
extends Rule

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Keep { ALWAYS, UNHURT }

# -------------------------------------------------------------------------------------------------

@export var tint: Color = Color(1.0, 1.0, 1.0)
@export var turns: int = 1
@export var bane: bool = true
@export var keep: Keep = Keep.ALWAYS
@export var skips: bool = false

# =================================================================================================
# METHODS
# =================================================================================================

# Whether this never expires on its own.
func lasting() -> bool:
	return turns <= 0
