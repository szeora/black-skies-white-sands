class_name Article
extends Resource

# =================================================================================================
# ELEMENTS
# =================================================================================================

enum Slot { NONE, ARMAMENT, ARMOR, AMULET }
enum Weight { LIGHT, MEDIUM, HEAVY }

# -------------------------------------------------------------------------------------------------

@export var display_name: String = ""
@export_multiline var blurb: String = ""
@export var value: int = 0
@export var throwable: bool = false
@export var grants: Array[Action] = []

# =================================================================================================
# METHODS
# =================================================================================================

# Whether many of these share one inventory entry, which only unequippable things do.
func stacks() -> bool:
	return slot() == Slot.NONE

# =================================================================================================
# HOOKS
# =================================================================================================

# Which equipment slot this article fills; NONE means it is not worn.
func slot() -> Slot:
	return Slot.NONE

# The display category an item list groups this under.
func category() -> String:
	return "Article"
