class_name KeyItem
extends Article

# A quest's own item: it opens story, dialogue or the way on, and does nothing in a fight
# (GAME.md, Inventory).

# =================================================================================================
# ELEMENTS
# =================================================================================================

@export var key: StringName = &""

# =================================================================================================
# HOOKS
# =================================================================================================

# The display category an item list groups this under.
func category() -> String:
	return "Key"
